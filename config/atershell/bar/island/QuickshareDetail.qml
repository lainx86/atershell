import QtQuick
import QtQuick.Layouts
import Quickshell

import "../../components"
import "../../services"
import "../../theme"

ColumnLayout {
    id: root

    signal back()
    signal pickerRequested()

    readonly property var folders: [
        QuickshareService.home + "/Downloads",
        QuickshareService.home + "/Pictures",
        QuickshareService.home + "/Documents",
        "/tmp"
    ]

    spacing: Theme.detailGap

    DetailHeading {
        title: Tr.t("Quickshare")
        detail: QuickshareService.message
        onBack: root.back()
    }

    ColumnLayout {
        Layout.fillWidth: true
        visible: !QuickshareService.running
        spacing: Theme.detailGap

        SegmentedControl {
            Layout.fillWidth: true
            options: [{ id: "send", label: Tr.t("Send") },
                      { id: "receive", label: Tr.t("Receive") }]
            current: QuickshareService.receiving ? "receive" : "send"
            onSelected: mode => QuickshareService.receiving = mode === "receive"
        }

        RowLayout {
            Layout.fillWidth: true

            Text {
                Layout.fillWidth: true
                elide: Text.ElideMiddle
                text: QuickshareService.receiving
                    ? QuickshareService.folder.replace(QuickshareService.home, "~")
                    : QuickshareService.file === "" ? Tr.t("No file selected")
                    : QuickshareService.file.split("/").pop()
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSizeRegular
                color: Theme.text
            }

            PillButton {
                text: QuickshareService.receiving ? Tr.t("Change folder") : Tr.t("Pick file")
                onClicked: {
                    if (QuickshareService.receiving) {
                        const i = root.folders.indexOf(QuickshareService.folder)
                        QuickshareService.folder = root.folders[(i + 1) % root.folders.length]
                    } else {
                        root.pickerRequested()
                    }
                }
            }

            PillButton {
                text: Tr.t("Clear")
                visible: !QuickshareService.receiving && QuickshareService.file !== ""
                onClicked: QuickshareService.file = ""
            }
        }

        SegmentedControl {
            Layout.fillWidth: true
            options: [{ id: "lan", label: Tr.t("LAN") },
                      { id: "tunnel", label: Tr.t("Internet tunnel") }]
            current: QuickshareService.tunnel ? "tunnel" : "lan"
            onSelected: mode => QuickshareService.tunnel = mode === "tunnel"
        }

        RowLayout {
            Layout.fillWidth: true

            Text {
                Layout.fillWidth: true
                text: Tr.t("Keep alive")
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSizeRegular
                color: Theme.text
            }

            ToggleSwitch {
                checked: QuickshareService.keepAlive
                onToggled: checked => QuickshareService.keepAlive = checked
            }
        }

        PillButton {
            Layout.alignment: Qt.AlignRight
            active: true
            enabled: QuickshareService.runtime !== "" &&
                (QuickshareService.receiving || QuickshareService.file !== "")
            text: QuickshareService.receiving ? Tr.t("Start receiving") : Tr.t("Generate QR")
            onClicked: QuickshareService.start()
        }
    }

    Image {
        Layout.alignment: Qt.AlignHCenter
        Layout.preferredWidth: 214
        Layout.preferredHeight: 214
        visible: QuickshareService.qr !== ""
        fillMode: Image.PreserveAspectFit
        smooth: false
        source: visible ? "file://" + QuickshareService.qr : ""
    }

    Text {
        Layout.fillWidth: true
        visible: QuickshareService.url !== ""
        text: QuickshareService.url
        horizontalAlignment: Text.AlignHCenter
        elide: Text.ElideMiddle
        font.family: Theme.fontMono
        font.pixelSize: Theme.fontSizeSmall
        color: Theme.text
    }

    RowLayout {
        Layout.alignment: Qt.AlignHCenter
        visible: QuickshareService.running

        PillButton {
            text: Tr.t("Copy link")
            enabled: QuickshareService.url !== ""
            onClicked: Quickshell.execDetached(["wl-copy", "--", QuickshareService.url])
        }

        PillButton {
            text: Tr.t("Stop")
            enabled: !QuickshareService.stopping
            onClicked: QuickshareService.stop()
        }
    }

    Item { Layout.fillHeight: true }
}
