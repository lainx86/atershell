import QtQuick
import QtQuick.Layouts

FocusScope {
    id: root

    property var wallpapers: []
    property string folderPath: ""
    property bool loading: false
    property string loadError: ""
    property bool applying: false
    property string applyError: ""
    property bool animateSlides: true
    property int currentIndex: 0
    property int initialIndex: 0

    readonly property var selected: wallpapers[root.currentIndex] ?? null
    readonly property var activeCard: root.currentIndex < cards.count ? cards.itemAt(root.currentIndex) : null
    readonly property string selectedFile: selected?.path ?? ""
    readonly property int previewStatus: activeCard?.imageStatus ?? Image.Null
    readonly property bool canApply: selectedFile !== "" && previewStatus === Image.Ready && !applying
    readonly property color foreground: "#f4f4f5"
    readonly property color muted: "#c0c0c4"

    signal applyRequested(string path, string target)
    signal dismissed()

    onWallpapersChanged: root.currentIndex = root.initialIndex

    function selectStep(delta: int): void {
        const count = root.wallpapers.length
        if (count < 2 || root.applying)
            return
        root.currentIndex = (root.currentIndex + delta + count) % count
    }

    function apply(target: string): void {
        if (root.canApply)
            root.applyRequested(root.selectedFile, target)
    }

    Keys.onLeftPressed: root.selectStep(-1)
    Keys.onUpPressed: root.selectStep(-1)
    Keys.onRightPressed: root.selectStep(1)
    Keys.onDownPressed: root.selectStep(1)
    Keys.onReturnPressed: root.apply("both")
    Keys.onEnterPressed: root.apply("both")
    Keys.onEscapePressed: root.dismissed()

    MouseArea {
        anchors.fill: parent
        onClicked: root.forceActiveFocus()
    }

    WheelHandler {
        target: null
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        onWheel: event => {
            if (event.angleDelta.y !== 0)
                root.selectStep(event.angleDelta.y > 0 ? -1 : 1)
        }
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 12

        Item {
            id: carousel
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true

            // The original Unit-3 positions, scaled to fit inside the notch.
            readonly property real frameWidth: Math.max(0, Math.min(width * 0.56, height * 1.7))

            Repeater {
                id: cards
                model: root.wallpapers

                delegate: Item {
                    id: card
                    required property int index
                    required property var modelData

                    readonly property int offset: {
                        const count = root.wallpapers.length
                        const delta = index - root.currentIndex
                        return delta > count / 2 ? delta - count
                            : delta < -count / 2 ? delta + count : delta
                    }
                    readonly property int distance: Math.abs(offset)
                    readonly property int imageStatus: picture.status

                    objectName: "wallpaper-card-" + index
                    width: carousel.frameWidth
                    height: carousel.height
                    x: (carousel.width - width) / 2
                        + Math.sign(offset) * width * (distance <= 1 ? 0.35 : 0.72)
                    scale: distance === 0 ? 1 : distance === 1 ? 0.54 : 0.35
                    opacity: distance <= 2 ? 1 : 0
                    visible: opacity > 0
                    z: 3 - distance
                    transformOrigin: Item.Bottom

                    Behavior on x {
                        enabled: root.animateSlides
                        NumberAnimation { duration: 320; easing.type: Easing.OutCubic }
                    }
                    Behavior on scale {
                        enabled: root.animateSlides
                        NumberAnimation { duration: 320; easing.type: Easing.OutCubic }
                    }
                    Behavior on opacity {
                        enabled: root.animateSlides
                        NumberAnimation { duration: 320; easing.type: Easing.OutCubic }
                    }

                    Image {
                        id: picture
                        anchors.fill: parent
                        source: card.visible ? card.modelData.url : ""
                        sourceSize: Qt.size(960, 600)
                        asynchronous: true
                        fillMode: Image.PreserveAspectFit
                        verticalAlignment: Image.AlignBottom
                    }

                    MouseArea {
                        anchors.fill: parent
                        enabled: card.distance <= 2
                        cursorShape: card.distance > 0 && !root.applying
                            ? Qt.PointingHandCursor : Qt.ArrowCursor
                        onClicked: {
                            if (card.distance > 0)
                                root.selectStep(card.offset)
                            root.forceActiveFocus()
                        }
                    }
                }
            }

            Column {
                anchors.centerIn: parent
                width: Math.max(0, parent.width - 20)
                visible: root.previewStatus !== Image.Ready
                z: 4
                spacing: 6

                Text {
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    text: root.loading || root.previewStatus === Image.Loading
                        ? "Loading..." : root.previewStatus === Image.Error
                            ? "Could not open this image" : root.loadError || "No wallpapers found"
                    font.family: "Inter"
                    font.pixelSize: 16
                    color: root.foreground
                }

                Text {
                    width: parent.width
                    visible: root.wallpapers.length === 0 && !root.loading
                    horizontalAlignment: Text.AlignHCenter
                    elide: Text.ElideMiddle
                    text: root.folderPath
                    font.family: "Inter"
                    font.pixelSize: 12
                    color: root.muted
                }
            }
        }
        Text {
            Layout.fillWidth: true
            visible: root.applyError !== "" && !root.applying
            text: root.applyError
            horizontalAlignment: Text.AlignHCenter
            color: "#f0ad9c"
            font.family: "Inter"
            font.pixelSize: 12
        }
    }
}
