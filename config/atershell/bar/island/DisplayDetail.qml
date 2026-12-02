import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io

import "../../theme"

ColumnLayout {
    id: root

    signal back()

    readonly property string script:
        (Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config")
        + "/atershell/scripts/display-mode.sh"
    property string mode: ""
    property string outputs: ""
    property bool failed: false

    spacing: Theme.detailGap

    Timer {
        interval: 1500
        running: !applyMode.running
        repeat: true
        triggeredOnStart: true
        onTriggered: status.running = true
    }

    Process {
        id: status
        command: [root.script, "status"]
        stdout: StdioCollector {
            onStreamFinished: {
                const parts = text.trim().split("|")
                root.mode = parts[0]
                root.outputs = parts[1] ?? ""
            }
        }
    }

    Process {
        id: applyMode
        onExited: code => {
            root.failed = code !== 0
            status.running = true
        }
    }

    DetailHeading {
        title: Tr.t("Display")
        detail: applyMode.running ? Tr.t("Applying...")
            : root.failed ? Tr.t("Could not change display mode")
            : root.mode === "single" ? Tr.t("No external display")
            : root.outputs.split(",").join(", ")
        onBack: root.back()
    }

    DetailSection {
        title: Tr.t("Mode")
        visible: root.mode === "extend" || root.mode === "mirror"
        enabled: !applyMode.running

        Repeater {
            model: ["extend", "mirror"]

            DetailChoice {
                required property string modelData

                text: modelData === "extend" ? Tr.t("Extend") : Tr.t("Mirror")
                chosen: root.mode === modelData
                onPicked: {
                    if (chosen || applyMode.running)
                        return
                    root.failed = false
                    applyMode.exec([root.script, modelData])
                }
            }
        }
    }

    Item { Layout.fillHeight: true }
}
