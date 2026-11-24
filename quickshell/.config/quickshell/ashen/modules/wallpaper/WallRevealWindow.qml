import Quickshell
import Quickshell.Wayland
import QtQuick

import "root:/services" as Services

// One screen's window for the spread change. Above the wallpaper layer and below
// every window; it takes no pointer. Invisible until both pictures are decoded,
// so it never flashes black while they load.
PanelWindow {
    id: win

    property var modelData
    screen: win.modelData
    readonly property bool mine: Services.WallReveal.output === ""
                                 || (win.screen && Services.WallReveal.output === win.screen.name)

    visible: Services.WallReveal.active && win.mine
    // Said again each time it comes up: the pictures may be the same as last time.
    onVisibleChanged: if (visible && win.screen) Services.WallReveal.report(win.screen.name, reveal.ready)
    WlrLayershell.layer: WlrLayer.Bottom
    WlrLayershell.namespace: "ashen:reveal"
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    anchors { top: true; bottom: true; left: true; right: true }
    // Deaf: an empty region, never a missing one.
    mask: Region { width: 0; height: 0 }

    WallReveal {
        id: reveal
        anchors.fill: parent
        opacity: ready ? 1 : 0
        mode: Services.WallReveal.mode
        onReadyChanged: if (win.screen) Services.WallReveal.report(win.screen.name, ready)
        oldSource: Services.WallReveal.oldPath !== "" ? "file://" + Services.WallReveal.oldPath : ""
        newSource: Services.WallReveal.newPath !== "" ? "file://" + Services.WallReveal.newPath : ""
        progress: Services.WallReveal.progress
        seed: Services.WallReveal.seed
    }
}
