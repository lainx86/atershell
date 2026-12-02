import QtQuick
import QtTest
import "../config/atershell/bar/island"

Item {
    id: scene
    width: 780
    height: 590

    readonly property var fixtures: [
        "UDqXyQq.jpeg",
        "video-games-nier-automata-2b-nier-automata-wallpaper-3816fda860c05c98705c019e3812740a.jpg",
        "vincent-bisschop-hollow-knight-fantasy-art-video-games-wallpaper-dc425103943cadc74f86ffc53d8f7622.jpg",
        "wallpaperflare.com_wallpaper.jpg"
    ].map(name => {
        const url = Qt.resolvedUrl("../assets/wallpapers/" + name).toString()
        return { name: name, path: url.replace(/^file:\/\//, ""), url: url }
    })

    WallpaperGallery {
        id: gallery
        anchors.fill: parent
    }

    SignalSpy { id: applySpy; target: gallery; signalName: "applyRequested" }
    SignalSpy { id: closeSpy; target: gallery; signalName: "dismissed" }

    TestCase {
        name: "WallpaperGallery"
        when: windowShown

        function init() {
            gallery.initialIndex = 0
            gallery.wallpapers = []
            gallery.wallpapers = scene.fixtures
            gallery.applying = false
            scene.width = 780
            applySpy.clear()
            closeSpy.clear()
            tryCompare(gallery, "canApply", true)
            gallery.forceActiveFocus()
        }

        function test_opensOnCurrentWallpaper() {
            gallery.initialIndex = 2
            gallery.wallpapers = []
            gallery.wallpapers = scene.fixtures
            compare(gallery.selectedFile, scene.fixtures[2].path)
            compare(applySpy.count, 0)
        }

        function test_carouselSlidesAroundSelected() {
            const first = findChild(gallery, "wallpaper-card-0")
            const second = findChild(gallery, "wallpaper-card-1")
            verify(first !== null && second !== null)
            const centerX = first.x
            compare(first.scale, 1)
            verify(second.x > first.x)
            compare(second.scale, 0.54)

            keyClick(Qt.Key_Right)
            tryCompare(second, "x", centerX)
            tryCompare(second, "scale", 1)
            tryCompare(first, "scale", 0.54)
            verify(first.x < second.x)
            compare(applySpy.count, 0)
        }

        function test_keyboardPreviewsBeforeApplying() {
            const original = gallery.selectedFile
            keyClick(Qt.Key_Right)
            tryVerify(() => gallery.selectedFile !== original)
            compare(applySpy.count, 0)

            tryCompare(gallery, "canApply", true)
            keyClick(Qt.Key_Return)
            compare(applySpy.count, 1)
            compare(applySpy.signalArguments[0][0], gallery.selectedFile)
            compare(applySpy.signalArguments[0][1], "both")
        }

        function test_enterAtNarrowWidth() {
            scene.width = 390
            keyClick(Qt.Key_Return)
            compare(applySpy.count, 1)
            compare(applySpy.signalArguments[0][1], "both")
        }

        function test_emptyFolderClosesWithoutApplying() {
            gallery.wallpapers = []
            tryCompare(gallery, "selectedFile", "")
            keyClick(Qt.Key_Return)
            compare(applySpy.count, 0)
            keyClick(Qt.Key_Escape)
            compare(closeSpy.count, 1)
        }
    }
}
