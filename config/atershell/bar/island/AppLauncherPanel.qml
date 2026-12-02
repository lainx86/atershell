import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io

Item {
    id: root

    signal closed
    property int maxRows: 6
    implicitHeight: searchHeight + resultsHeight
    property string searchQuery: ""
    property int focusIdx: 0
    property var apps: []
    property bool appsLoaded: false

    readonly property color foreground: "#f4f4f5"
    readonly property color muted: "#c0c0c4"
    readonly property int searchHeight: 60
    readonly property int rowHeight: 42
    readonly property bool searching: searchQuery.trim() !== ""
    readonly property int resultsHeight: !searching ? 0 : appList.count === 0 ? 40 : Math.min(maxRows, appList.count) * rowHeight + 13

    readonly property var filteredApps: {
        const query = root.searchQuery.trim().toLowerCase();
        if (query === "")
            return [];
        const exact = [];
        const prefix = [];
        const rest = [];
        for (const app of root.apps) {
            const name = app.name.toLowerCase();
            if (name === query)
                exact.push(app);
            else if (name.startsWith(query))
                prefix.push(app);
            else if (name.includes(query) || app.meta.toLowerCase().includes(query))
                rest.push(app);
        }
        return exact.concat(prefix, rest);
    }

    Process {
        id: desktopReader
        command: ["bash", (Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config") + "/atershell/scripts/launcher-apps.sh"]
        running: true

        stdout: StdioCollector {
            onStreamFinished: {
                const result = [];
                for (const line of text.trim().split("\n")) {
                    const [name, desktop, icon, exec] = line.split("|");
                    if (name && desktop && exec) {
                        result.push({
                            name: name,
                            meta: desktop,
                            icon: icon,
                            desktopId: exec.replace(/%[A-Za-z]/g, "").trim() || desktop
                        });
                    }
                }
                root.apps = result;
                root.appsLoaded = true;
            }
        }
    }

    Process {
        id: launchProc
    }

    function launchApp(command) {
        if (command) {
            launchProc.exec(["sh", "-c", "nohup " + command + " > /dev/null 2>&1 &"]);
            root.closed();
        }
    }

    Timer {
        id: focusTimer
        interval: 35
        repeat: true
        property int attempts: 0

        onTriggered: {
            if (!searchInput.activeFocus)
                searchInput.forceActiveFocus();
            if (searchInput.activeFocus || ++attempts === 8)
                stop();
        }
    }

    ColumnLayout {
        width: parent.width
        spacing: 0

        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: root.searchHeight
            Layout.leftMargin: 18
            Layout.rightMargin: 16
            spacing: 12

            Text {
                text: "󰍉"
                font.family: "JetBrainsMono Nerd Font"
                font.pixelSize: 21
                color: root.muted
            }

            TextInput {
                id: searchInput

                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                focus: true
                selectByMouse: true
                verticalAlignment: TextInput.AlignVCenter
                font.family: "Inter"
                font.pixelSize: 20
                color: root.foreground
                selectionColor: "#596875"
                selectedTextColor: root.foreground

                onTextEdited: {
                    root.searchQuery = text;
                    root.focusIdx = 0;
                    appList.positionViewAtBeginning();
                }

                Keys.onEscapePressed: root.closed()
                Keys.onUpPressed: root.moveSelection(-1)
                Keys.onDownPressed: root.moveSelection(1)
                Keys.onReturnPressed: root.openSelected()
                Keys.onEnterPressed: root.openSelected()

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: searchInput.text === ""
                    text: "Search applications"
                    font: searchInput.font
                    color: root.muted
                }
            }
        }

        Rectangle {
            Layout.fillWidth: true
            Layout.leftMargin: 14
            Layout.rightMargin: 14
            Layout.preferredHeight: 1
            visible: root.searching
            color: "#535459"
        }

        ListView {
            id: appList

            Layout.fillWidth: true
            Layout.preferredHeight: Math.max(0, root.resultsHeight - 13)
            Layout.margins: 6
            visible: root.searching && count > 0
            clip: true
            keyNavigationEnabled: false
            model: root.filteredApps

            delegate: Rectangle {
                id: app

                required property int index
                required property var modelData
                readonly property bool chosen: index === root.focusIdx

                width: appList.width
                height: root.rowHeight
                radius: 7
                color: chosen ? "#55565d" : appMouse.containsMouse ? "#404146" : "transparent"

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 12
                    anchors.rightMargin: 12
                    spacing: 10

                    Item {
                        Layout.preferredWidth: 26
                        Layout.preferredHeight: 26

                        Image {
                            id: appIcon
                            anchors.fill: parent
                            visible: status === Image.Ready
                            asynchronous: true
                            fillMode: Image.PreserveAspectFit
                            sourceSize.width: 32
                            sourceSize.height: 32
                            source: {
                                const icon = app.modelData.icon || "";
                                if (icon.startsWith("/"))
                                    return "file://" + icon;
                                return icon !== "" && Quickshell.hasThemeIcon(icon) ? Quickshell.iconPath(icon) : "";
                            }
                        }

                        Text {
                            anchors.centerIn: parent
                            visible: !appIcon.visible
                            text: "󰀻"
                            font.family: "JetBrainsMono Nerd Font"
                            font.pixelSize: 17
                            color: root.muted
                        }
                    }

                    Text {
                        Layout.fillWidth: true
                        text: app.modelData.name
                        font.family: "Inter"
                        font.pixelSize: 14
                        elide: Text.ElideRight
                        color: root.foreground
                    }

                    Text {
                        visible: app.chosen
                        text: "↵"
                        font.family: "Inter"
                        font.pixelSize: 14
                        color: root.muted
                    }
                }

                MouseArea {
                    id: appMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.launchApp(app.modelData.desktopId)
                }
            }
        }

        Text {
            Layout.fillWidth: true
            Layout.preferredHeight: 39
            Layout.leftMargin: 18
            visible: root.searching && appList.count === 0
            verticalAlignment: Text.AlignVCenter
            text: root.appsLoaded ? "No applications found" : "Loading applications…"
            font.family: "Inter"
            font.pixelSize: 13
            color: root.muted
        }
    }
    function moveSelection(delta) {
        if (!appList.count)
            return;
        focusIdx = Math.max(0, Math.min(appList.count - 1, focusIdx + delta));
        appList.positionViewAtIndex(focusIdx, ListView.Contain);
    }

    function openSelected() {
        const app = filteredApps[focusIdx];
        if (app)
            launchApp(app.desktopId);
    }

    Component.onCompleted: {
        searchInput.forceActiveFocus();
        focusTimer.start();
    }
}
