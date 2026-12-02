import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import QtQuick
import "widgets"
import "components"
import "settings"

ShellRoot {
    id: root

    // ── AUDIO VISUALIZER ──
    AudioVisualizer { mediaPlaying: root.mpPlaying }

    // Spotify playback status for the audio visualizer.
    property bool   companionVisible: Settings.companionsEnabled
    property bool   mpPlaying:  false

    Process {
        id: playerctlStatus
        command: ["playerctl", "--player=spotify", "status"]
        stdout: SplitParser {
            onRead: data => root.mpPlaying = data.trim() === "Playing"
        }
        onExited: (exitCode) => {
            if (exitCode !== 0)
                root.mpPlaying = false
        }
    }
    Timer { interval:1000; running:true; repeat:true; onTriggered: playerctlStatus.running=true }

    property string currentUser: "user"
    Process {
        id: getUserProc; command:["sh","-c","echo $USER"]; running:true
        stdout: SplitParser { onRead: data => { var u=data.trim(); if(u!=="") root.currentUser=u } }
    }

    Process {
        command: ["sh", "-c", "\"$HOME/.config/waybar/scripts/companion_toggle.sh\" raw"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: root.companionVisible = this.text.trim() !== "off"
        }
    }

    IpcHandler {
        target: "companion"
        function setVisible(visible: bool): void { root.companionVisible = visible }
        function toggle(): void { root.companionVisible = !root.companionVisible }
    }

    // ── COMPANIONS ──
    Variants {
        model:root.companionVisible ? Quickshell.screens : []
        PanelWindow {
            required property var modelData;screen:modelData
            anchors.bottom:true;anchors.right:true;margins.right:Settings.companionsMarginRight
            exclusionMode:ExclusionMode.Ignore;color:"transparent"
            implicitWidth:Settings.companionsSpriteSize+58;implicitHeight:compItem.implicitHeight
            Companions{id:compItem;anchors.fill:parent}
        }
    }
}
