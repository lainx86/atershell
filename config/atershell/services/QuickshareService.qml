pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

import "../theme"

Singleton {
    id: root

    readonly property string home: Quickshell.env("HOME")
    readonly property string runtime: Quickshell.env("XDG_RUNTIME_DIR") || ""
    readonly property string script:
        (Quickshell.env("XDG_CONFIG_HOME") || root.home + "/.config")
        + "/atershell/scripts/quickshare.py"
    readonly property bool running: transfer.running
    property bool receiving: false
    property bool tunnel: false
    property bool keepAlive: false
    property string file: ""
    property string folder: root.home + "/Downloads"
    property string message: ""
    property string url: ""
    property string qr: ""
    property string qrOutput: ""
    property bool stopping: false

    property string chooserOutput: ""
    signal pickerFinished()

    function pickFile(): void {
        if (root.running || root.chooserOutput !== "" || root.runtime === "")
            return
        root.chooserOutput = `${root.runtime}/unit3-qshare-file-${Date.now()}`
        launchPicker.restart()
    }

    Timer {
        id: launchPicker
        interval: Theme.durationMorph + 50
        onTriggered: picker.exec(["kitty", "--class", "qs-yazi-picker", "yazi",
                                  "--chooser-file=" + root.chooserOutput])
    }

    Process {
        id: picker
        onExited: code => {
            if (code === 0)
                chosenFile.path = root.chooserOutput
            else {
                root.message = Tr.t("Could not open the file picker")
                root.finishPicker()
            }
        }
    }

    FileView {
        id: chosenFile
        printErrors: false
        onLoaded: {
            const selected = text().replace(/\r?\n$/, "")
            if (selected !== "") {
                root.file = selected
                root.message = ""
            }
            root.finishPicker()
        }
        onLoadFailed: {
            if (root.chooserOutput !== "")
                root.finishPicker()
        }
    }

    function finishPicker(): void {
        const path = root.chooserOutput
        if (path === "")
            return
        root.chooserOutput = ""
        chosenFile.path = ""
        Quickshell.execDetached(["rm", "-f", "--", path])
        root.pickerFinished()
    }

    function start(): void {
        if (root.running || root.runtime === "" || (!root.receiving && root.file === ""))
            return
        root.stopping = false
        root.message = Tr.t("Starting transfer...")
        root.qrOutput = `${root.runtime}/unit3-qshare-qr-${Date.now()}.png`
        const args = ["python3", root.script, root.receiving ? "recv" : "send",
                      "--event-file", "-", "--qr-out", root.qrOutput]
        if (root.tunnel)
            args.push("--tunnel")
        if (root.keepAlive)
            args.push("--keep-alive")
        if (root.receiving)
            args.push("--output", root.folder)
        else
            args.push("--", root.file)
        transfer.exec(args)
    }

    function stop(): void {
        if (root.running && !root.stopping) {
            root.stopping = true
            root.message = Tr.t("Stopping transfer...")
            transfer.running = false
        }
    }

    Process {
        id: transfer

        stdout: SplitParser {
            onRead: line => {
                if (line.startsWith("URL "))
                    root.url = line.slice(4)
                else if (line.startsWith("QR "))
                    root.qr = line.slice(3)
                else if (line === "READY")
                    root.message = Tr.t("Ready to share")
                else if (line.startsWith("TICK "))
                    root.message = Tr.t("Transferred: %1").arg(line.slice(5))
            }
        }
        onExited: code => {
            root.message = root.stopping ? Tr.t("Transfer stopped")
                : code === 0 ? Tr.t("Transfer finished") : Tr.t("Could not start Quickshare")
            root.url = ""
            root.qr = ""
            Quickshell.execDetached(["rm", "-f", "--", root.qrOutput])
            root.qrOutput = ""
            root.stopping = false
        }
    }
}
