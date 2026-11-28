import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import QtQuick
import QtQml.Models

import "root:/modules/desktop/widgets"
import "root:/modules/widgets" as Widgets
import "root:/modules/bar/components" as BarParts
import "root:/services" as Services
import "root:/modules/ui" as UI

// The wallpaper's own layer: it sits above whatever is painting the background
// (awww or mpvpaper) and below every window, so the widgets are furniture, not
// an overlay. One per screen; each widget lives on exactly one of them.
PanelWindow {
    id: desk

    property var modelData
    screen: desk.modelData
    // This screen as Desktop records know it, and whether it is the main one.
    readonly property string hostKey: desk.screen ? Services.Displays.keyFor(desk.screen.name) : ""
    readonly property bool isPrimary: desk.hostKey === Services.Desktop.primaryScreen
    WlrLayershell.layer: WlrLayer.Bottom
    // The bare twin: widgets without a plate, at rest. It has no blur rule in
    // Hyprland and draws nothing of its own -- no wave, guides or editor.
    property bool bare: false
    WlrLayershell.namespace: desk.bare ? "ashen:bare" : "ashen:desktop"
    // Furniture claims no room: windows tile over the whole screen as before.
    exclusionMode: ExclusionMode.Ignore
    // Arranging is the only time the desktop wants the keyboard, and only to
    // hear Escape.
    WlrLayershell.keyboardFocus: Services.Desktop.editMode && !desk.bare
        ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
    color: "transparent"

    anchors { top: true; bottom: true; left: true; right: true }

    readonly property bool editing: Services.Desktop.editMode && !desk.bare

    // The hole one widget cuts in the layer's deafness, named by its record.
    component Hole: Region {
        property string wid: ""
        readonly property var r: Services.Desktop.inputRect(wid)
        intersection: Intersection.Combine
        x: r.x; y: r.y; width: r.w; height: r.h
    }

    // A window filling the screen is showing something; widgets underneath it
    // are not seen, and their canvases have no business painting.
    // By name: monitorFor() inside a Variants delegate loops on the model.
    readonly property var monitor: desk.screen
        ? Hyprland.monitors.values.find(m => m.name === desk.screen.name) || null : null
    readonly property int activeWs: desk.monitor && desk.monitor.activeWorkspace
        ? desk.monitor.activeWorkspace.id : -1
    readonly property bool covered: {
        if (desk.activeWs < 0) return false
        for (const t of Hyprland.toplevels.values) {
            const o = t.lastIpcObject
            if (!o || !o.workspace) continue
            // Real fullscreen (2), not maximised (1): a maximised window
            // can be translucent, and the widgets show through it.
            if (o.workspace.id === desk.activeWs && o.fullscreen >= 2) return true
        }
        return false
    }

    // Game mode takes them down the same way a fullscreen window does: their
    // canvases are the shell's only permanent painters.
    // The bare twin only exists while it holds a widget: with no holes its
    // mask is empty, and an empty mask took the pointer over the whole screen
    // -- above the main layer, so nothing could be dragged while arranging.
    visible: (!desk.bare || holes.model.length > 0)
             && (desk.editing || (!desk.covered && !Services.Game.on))
    // What the widgets ask before running anything on a clock.
    // Every Item has a `layer` group of its own, and inside a Component that
    // one wins over an outer id -- which is why this window is not called that.
    readonly property bool awake: desk.visible && !desk.covered

    // In rest the layer takes the pointer only over the widgets themselves;
    // arranging, or an open widget menu, takes the whole screen. Numbers, never
    // `item:` -- a region following an animated item commits once and then
    // goes quiet.
    readonly property bool menuOpen: Services.Desktop.menuFor !== "" && !desk.bare
    // The short menu of the empty desktop, opened with the right button.
    property bool deskMenuOpen: false
    property point deskMenuAt: Qt.point(0, 0)
    property point deskMenuNext: Qt.point(0, 0)
    // holes.model, not holes.count: the Instantiator never announces a count
    // that falls to 0, so the bare layer stayed mapped with an empty mask over
    // the whole screen while arranging -- above the main layer, eating drags.
    Instantiator {
        id: holes
        // Only the widgets that live on this screen cut holes in it.
        model: ["clock", "weather", "media", "system", "battery", "calendar", "sun",
                "timer", "usage", "notify", "updates", "disks", "machine", "visualizer", "lyrics"]
               .concat(Services.Desktop.idsOf("image"))
               .filter(id => Services.Desktop.screenOf(id) === desk.hostKey
                             && Services.Desktop.onBareLayer(id) === desk.bare)
        delegate: Hole {
            required property string modelData
            wid: modelData
        }
    }
    mask: Region {
        x: 0
        y: 0
        // The main layer takes the whole screen: a right click on the bare
        // desktop is the menu's. The bare twin stays deaf except over its widgets.
        width: !desk.bare || desk.editing || desk.menuOpen ? desk.width : 0
        height: !desk.bare || desk.editing || desk.menuOpen ? desk.height : 0
        regions: {
            let out = []
            for (let i = 0; i < holes.count; i++) out.push(holes.objectAt(i))
            return out
        }
    }

    // The bar's wave, drawn here so it stays behind windows and widgets: it
    // grows from the docked edge through the bar (seen between its plates)
    // and Sizes.cavaReach further into the screen.
    Item {
        id: wave
        readonly property string edge: Services.Sizes.barPosition
        readonly property bool vertical: edge === "left" || edge === "right"
        readonly property int depth: Services.Sizes.barH + Services.Sizes.cavaReach
        x: edge === "right" ? parent.width - depth : 0
        y: edge === "bottom" ? parent.height - depth : 0
        width: vertical ? depth : parent.width
        height: vertical ? parent.height : depth
        visible: desk.screen !== null && !desk.bare
                 && Services.Screens.barScreens.some(s => s.name === desk.screen.name)
        opacity: Services.Sizes.hidden ? 0 : 1
        Behavior on opacity {
            UI.Anim { speed: 240; curve: Services.Sizes.easeInOut }
        }
        BarParts.CavaBackground {}
    }

    Item {
        id: field
        anchors.fill: parent
        // Everything at once, so a wallpaper change takes the whole desktop
        // out and brings it back rather than blinking widget by widget.
        opacity: Services.Desktop.hushed ? 0 : 1
        Behavior on opacity {
            UI.Anim { speed: Services.Sizes.msPanel }
        }
        focus: desk.editing
        Keys.onEscapePressed: Services.Desktop.editMode = false

        Guides { anchors.fill: parent; visible: !desk.bare }

        // Right button on the empty desktop: the short menu, where the pointer is.
        // Open already, it moves to the new spot instead of needing a close first.
        MouseArea {
            anchors.fill: parent
            enabled: !desk.bare && !desk.editing && !desk.menuOpen
            acceptedButtons: Qt.RightButton
            onClicked: mouse => {
                if (desk.deskMenuOpen) {
                    // Closes where it was, then opens at the new spot: both
                    // movements are seen, instead of the box jumping.
                    desk.deskMenuNext = Qt.point(mouse.x, mouse.y)
                    desk.deskMenuOpen = false
                    deskMenuMove.restart()
                } else {
                    deskMenuMove.stop()
                    desk.deskMenuAt = Qt.point(mouse.x, mouse.y)
                    desk.deskMenuOpen = true
                }
            }
        }
        Timer {
            id: deskMenuMove
            interval: deskMenu.holdMs
            onTriggered: { desk.deskMenuAt = desk.deskMenuNext; desk.deskMenuOpen = true }
        }

        // A click anywhere off an open menu closes it. The desktop menu answers only
        // the left button: its right button is the one that moves it.
        MouseArea {
            anchors.fill: parent
            enabled: desk.menuOpen || desk.deskMenuOpen || deskMenuMove.running
            acceptedButtons: desk.menuOpen ? Qt.LeftButton | Qt.RightButton : Qt.LeftButton
            onClicked: { Services.Desktop.menuFor = ""; desk.deskMenuOpen = false; deskMenuMove.stop() }
        }

        // A slot each rather than a Repeater: they are four different things,
        // not four rows of one. The slot fills the field so a widget's own row
        // of shapes still lands inside its ancestors' bounds.
        WidgetSlot { wid: "clock";   hostKey: desk.hostKey; bare: desk.bare; live: desk.awake; source: Component { ClockWidget {} } }
        WidgetSlot { wid: "weather"; hostKey: desk.hostKey; bare: desk.bare; live: desk.awake; source: Component { WeatherWidget {} } }
        WidgetSlot { wid: "media";   hostKey: desk.hostKey; bare: desk.bare; live: desk.awake; source: Component { MediaWidget {} } }
        WidgetSlot { wid: "system";  hostKey: desk.hostKey; bare: desk.bare; live: desk.awake; source: Component { SysWidget {} } }
        WidgetSlot { wid: "battery";  hostKey: desk.hostKey; bare: desk.bare; live: desk.awake; source: Component { BatteryWidget {} } }
        WidgetSlot { wid: "calendar"; hostKey: desk.hostKey; bare: desk.bare; live: desk.awake; source: Component { CalendarWidget {} } }
        WidgetSlot { wid: "sun";      hostKey: desk.hostKey; bare: desk.bare; live: desk.awake; source: Component { SunWidget {} } }
        WidgetSlot { wid: "timer";    hostKey: desk.hostKey; bare: desk.bare; live: desk.awake; source: Component { TimerWidget {} } }
        WidgetSlot { wid: "usage";    hostKey: desk.hostKey; bare: desk.bare; live: desk.awake; source: Component { UsageWidget {} } }
        WidgetSlot { wid: "notify";   hostKey: desk.hostKey; bare: desk.bare; live: desk.awake; source: Component { NotifyWidget {} } }
        WidgetSlot { wid: "updates";  hostKey: desk.hostKey; bare: desk.bare; live: desk.awake; source: Component { UpdatesWidget {} } }
        WidgetSlot { wid: "disks";    hostKey: desk.hostKey; bare: desk.bare; live: desk.awake; source: Component { DisksWidget {} } }
        WidgetSlot { wid: "machine";  hostKey: desk.hostKey; bare: desk.bare; live: desk.awake; source: Component { MachineWidget {} } }
        WidgetSlot { wid: "visualizer"; hostKey: desk.hostKey; bare: desk.bare; live: desk.awake; source: Component { VisualizerWidget {} } }
        WidgetSlot { wid: "lyrics";   hostKey: desk.hostKey; bare: desk.bare; live: desk.awake; source: Component { LyricsWidget {} } }

        // The one you can have several of: a slot per record, not per entry in
        // the catalogue.
        Repeater {
            model: Services.Desktop.idsOf("image")

            WidgetSlot {
                required property string modelData
                wid: modelData
                hostKey: desk.hostKey
                bare: desk.bare
                live: desk.awake
                // The Component captures this delegate's scope, so the copy it
                // builds knows which record it is.
                source: Component { ImageWidget { wid: modelData } }
            }
        }

        DeskMenu {
            id: deskMenu
            z: 20
            anchors.fill: parent
            at: desk.deskMenuAt
            open: desk.deskMenuOpen && !desk.bare
            onClosed: desk.deskMenuOpen = false
        }

        // Adding widgets is done from the main screen only.
        EditBar {
            id: editBar
            visible: desk.isPrimary && !desk.bare && opacity > 0
            anchors.horizontalCenter: parent.horizontalCenter
            y: Services.Sizes.barPosition === "top" ? Services.Sizes.barH + 16 : 24
        }

        // Below the bar, never inside it: a row painted outside its ancestors'
        // bounds gets no clicks at all.
        WidgetTray {
            visible: desk.isPrimary && !desk.bare && opacity > 0
            anchors.horizontalCenter: parent.horizontalCenter
            y: editBar.y + editBar.height + 10
            // Capped rather than "as wide as the screen": thirteen tiles in one
            // row is a ribbon, and a palette reads as a block.
            maxWidth: Math.min(760, field.width - 80)
        }
    }
}
