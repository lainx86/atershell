pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

ShellRoot {
    id: root

    readonly property bool fastMode: Quickshell.env("UNIT3_LOCK_FAST") === "1"
    readonly property string stateHome: Quickshell.env("XDG_STATE_HOME")
        || Quickshell.env("HOME") + "/.local/state"
    readonly property string currentUser: Quickshell.env("USER") || Quickshell.env("LOGNAME")
    property string lockInput: ""
    property bool lockError: false
    property bool lockPending: false
    property bool unlocking: false

    function authenticate(): void {
        if (lockPending || unlocking || lockInput === "" || currentUser === "")
            return
        lockError = false
        lockPending = true
        authProc.password = lockInput
        authProc.running = true
    }

    Process {
        id: authProc
        property string password: ""
        command: ["/bin/bash", "-c",
            "printf '%s\\n' \"$LOCKPWD\" | pamtester qs-lock \"$LOCKUSER\" authenticate >/dev/null 2>&1"]
        environment: ({ LOCKPWD: password, LOCKUSER: root.currentUser })
        onExited: (code, status) => {
            password = ""
            root.lockInput = ""
            root.unlocking = code === 0 && status === 0
            root.lockPending = false
            root.lockError = !root.unlocking
            if (root.unlocking)
                exitTimer.start()
        }
    }

    Timer {
        id: exitTimer
        interval: root.fastMode ? 1 : 200
        onTriggered: Qt.quit()
    }

    Variants {
        model: Quickshell.screens

        PanelWindow {
            id: panel
            required property var modelData
            screen: modelData
            anchors { top: true; bottom: true; left: true; right: true }
            exclusionMode: ExclusionMode.Ignore
            color: "#000000"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

            property url wallpaperUrl: ""

            Process {
                command: ["python3", "-c", `
import subprocess
import sys
from pathlib import Path

def wallpaper():
    try:
        query = subprocess.run(["awww", "query"], capture_output=True, text=True,
                               timeout=1, check=True)
        for line in query.stdout.splitlines():
            header, marker, image = line.partition("currently displaying:")
            if not marker or header.lstrip(": ").split(":", 1)[0] != sys.argv[1]:
                continue
            kind, _, value = image.strip().partition(":")
            return Path(value.lstrip()) if kind == "image" else None
    except (OSError, subprocess.SubprocessError):
        pass
    try:
        return Path(Path(sys.argv[2]).read_text().rstrip("\\n"))
    except OSError:
        return None

path = wallpaper()
if path and path.is_file():
    print(path.resolve().as_uri())
`, panel.modelData.name, root.stateHome + "/unit3/wallpaper.path"]
                running: true
                stdout: StdioCollector {
                    onStreamFinished: panel.wallpaperUrl = text.trim()
                }
            }

            Item {
                id: scene
                anchors.fill: parent
                property bool entered: false
                opacity: entered && !root.unlocking ? 1 : 0
                Component.onCompleted: entered = true
                Behavior on opacity {
                    enabled: !root.fastMode
                    NumberAnimation { duration: 200; easing.type: Easing.OutCubic }
                }

                Image {
                    id: backdrop
                    anchors.fill: parent
                    source: panel.wallpaperUrl
                    sourceSize.width: 640
                    sourceSize.height: 640
                    asynchronous: true
                    fillMode: Image.PreserveAspectCrop
                    visible: false
                }

                MultiEffect {
                    anchors.fill: backdrop
                    source: backdrop
                    blurEnabled: true
                    blur: 1
                    blurMax: 48
                    autoPaddingEnabled: false
                    visible: backdrop.status === Image.Ready
                }

                Rectangle { anchors.fill: parent; color: "#99000000" }

                Rectangle {
                    id: cardMask
                    anchors.fill: card
                    radius: card.radius
                    layer.enabled: true
                    visible: false
                }

                Rectangle {
                    id: card
                    anchors.centerIn: parent
                    width: Math.min(parent.width * 0.88, 1100)
                    height: Math.min(parent.height * 0.84, narrow ? 620 : 560)
                    color: "#090909"
                    radius: 26
                    layer.enabled: true
                    layer.smooth: true
                    layer.effect: MultiEffect {
                        maskEnabled: true
                        maskSource: cardMask
                    }
                    clip: true

                    readonly property bool narrow: width < 580

                    Item {
                        id: portrait
                        width: card.narrow ? card.width : Math.round(card.width * 0.53)
                        height: card.narrow ? Math.min(card.height * 0.36, Math.max(0, card.height - 200)) : card.height
                        clip: true

                        Image {
                            anchors.fill: parent
                            source: panel.wallpaperUrl
                            sourceSize.width: 1600
                            sourceSize.height: 1600
                            asynchronous: true
                            fillMode: Image.PreserveAspectCrop
                        }

                        Rectangle {
                            anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
                            height: parent.height * 0.55
                            gradient: Gradient {
                                GradientStop { position: 0; color: "transparent" }
                                GradientStop { position: 1; color: "#e6000000" }
                            }
                        }

                        Text {
                            anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: card.narrow ? 20 : 36 }
                            text: root.currentUser
                            textFormat: Text.PlainText
                            elide: Text.ElideRight
                            color: "#f5f5f5"
                            font.family: "serif"
                            font.pixelSize: card.narrow ? 30 : 52
                            visible: portrait.height >= height + 20
                        }
                    }

                    Item {
                        x: card.narrow ? 0 : portrait.width
                        y: card.narrow ? portrait.height : 0
                        width: card.width - x
                        height: card.height - y

                        Column {
                            anchors.centerIn: parent
                            width: Math.min(parent.width * 0.82, 360)
                            spacing: 10

                            TextField {
                                id: passwordField
                                width: parent.width
                                height: 46
                                leftPadding: 12
                                rightPadding: 12
                                placeholderText: "Kata sandi"
                                placeholderTextColor: "#a0a0a0"
                                color: "#f5f5f5"
                                selectionColor: "#454545"
                                echoMode: TextInput.Password
                                focus: true
                                readOnly: root.lockPending || root.unlocking
                                text: root.lockInput
                                onTextEdited: root.lockInput = text
                                onAccepted: root.authenticate()
                                Keys.onEscapePressed: () => {
                                    if (!passwordField.readOnly)
                                        root.lockInput = ""
                                }
                                background: Rectangle {
                                    radius: 8
                                    color: "#171717"
                                    border.color: root.lockError ? "#e08e8e"
                                        : passwordField.activeFocus ? "#969696" : "#383838"
                                }
                            }

                            Button {
                                id: unlockButton
                                width: parent.width
                                height: 44
                                enabled: !root.lockPending && !root.unlocking && root.lockInput !== ""
                                focusPolicy: Qt.NoFocus
                                Accessible.name: "Buka kunci"
                                onClicked: root.authenticate()
                                contentItem: Text {
                                    text: root.lockPending ? "..." : "\u2192"
                                    font.pixelSize: 22
                                    horizontalAlignment: Text.AlignHCenter
                                    verticalAlignment: Text.AlignVCenter
                                    color: unlockButton.enabled ? "#111111" : "#a0a0a0"
                                    font.bold: true
                                }
                                background: Rectangle {
                                    radius: 8
                                    color: !unlockButton.enabled ? "#292929"
                                        : unlockButton.down ? "#bcbcbc"
                                        : unlockButton.hovered ? "#ffffff" : "#e6e6e6"
                                }
                            }

                            Text {
                                width: parent.width
                                opacity: root.lockError ? 1 : 0
                                text: "Kata sandi salah."
                                color: "#e08e8e"
                                font.pixelSize: 13
                                elide: Text.ElideRight
                            }
                        }
                    }
                }
            }

            Timer {
                interval: 100
                running: !root.unlocking
                repeat: true
                triggeredOnStart: true
                onTriggered: if (!passwordField.activeFocus) passwordField.forceActiveFocus()
            }
        }
    }
}
