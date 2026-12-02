// Based on the impasto shell entry point by Andreu Massanet (see LICENSE).
// github.com/andreumassanet/impasto
//@ pragma Env QSG_DISTANCEFIELD_ANTIALIASING=gray
//@ pragma IconTheme WhiteSur-dark

import QtQuick
import Quickshell
import Quickshell.Io

import "./bar"
import "./capture"
import "./services"
import "./settings"

ShellRoot {
    id: root

    property string islandName: MonitorService.effectivePrimaryName
    readonly property string wantedIslandName:
        Quickshell.screens.some(screen => screen.name === HyprlandService.focusedMonitor)
            ? HyprlandService.focusedMonitor : MonitorService.effectivePrimaryName
    readonly property string liveScreenName:
        Quickshell.screens.some(screen => screen.name === root.islandName)
            ? root.islandName : MonitorService.effectivePrimaryName
    readonly property var island: bars.instances.find(bar => bar.live)?.island ?? null

    onWantedIslandNameChanged: root.claimIsland(root.wantedIslandName)

    function claimIsland(name: string): void {
        if (name !== "" && !(root.island?.expanded ?? false))
            root.islandName = name
    }

    Component.onCompleted: {
        void LauncherService.applications
        void StatsService.ready
    }

    Variants {
        model: Quickshell.screens

        BarReserve {
            required property var modelData
            screen: modelData
        }
    }

    Variants {
        id: bars
        model: Quickshell.screens

        Bar {
            required property var modelData
            screen: modelData
            live: modelData.name === root.liveScreenName
            onClaimed: root.claimIsland(modelData.name)
        }
    }

    Variants {
        model: Quickshell.screens

        CaptureOverlay {
            required property var modelData
            screen: modelData
        }
    }

    Connections {
        target: CaptureService
        function onRecordRequested(shape: string, geometry: string): void {
            RecorderService.startAt(shape, geometry)
        }
    }

    Connections {
        target: QuickshareService
        function onPickerFinished(): void { root.island?.open("quickshare") }
    }

    LazyLoader {
        id: settings
        component: SettingsWindow {
            onPanelRequested: panel => root.island?.open(panel)
        }
    }

    Connections {
        target: root.island
        function onExpandedChanged(): void { root.claimIsland(root.wantedIslandName) }
        function onSettingsRequested(): void {
            settings.active = true
            settings.item.open()
        }
    }

    Connections {
        target: ModuleService
        function onSettingsRequested(): void {
            settings.active = true
            if (!settings.item.shown)
                root.island?.close()
            settings.item.toggle()
        }
    }

    IpcHandler {
        target: "island"
        function toggle(panel: string): void {
            if (panel === "apps")
                root.claimIsland(root.wantedIslandName)
            root.island?.toggle(panel)
        }
        function close(): void { root.island?.close() }
    }
}
