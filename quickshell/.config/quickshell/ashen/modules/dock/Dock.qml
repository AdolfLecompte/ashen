import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import QtQuick

import "root:/services" as Services
import "root:/modules/widgets" as Widgets
import "root:/modules/bar/components" as BarParts
import "root:/modules/ui" as UI

// Applications on an edge: the ones pinned, and the ones open. It measures
// nothing -- an icon's position is the one thing a dock has to keep still.
Scope {
    id: root

    // Which edge it ACTUALLY stands on. Settings never offers the bar's own
    // edge, but the bar can be moved onto the dock afterwards, and then two
    // surfaces claim one edge -- a fight neither wins. The dock is the one that
    // can move, so it steps across rather than stacking under the bar.
    readonly property string edge: Services.Prefs.dockEdge === Services.Sizes.barPosition
        ? root.across(Services.Sizes.barPosition)
        : Services.Prefs.dockEdge
    // Something taken off the dock by a right-click: said, or nothing happened.
    function saidOff() {
        Services.Notifications.addSystemToast(Services.Voice.pick("dock.unpinned"), "\ue6aa", false, "dock")
    }
    function across(e) {
        return e === "top" ? "bottom" : e === "bottom" ? "top"
             : e === "left" ? "right" : "left"
    }

    Variants {
        // Not Quickshell.screens: a mirrored output is in that list and would
        // get a dock nobody can see.
        model: Services.Screens.barScreens

        PanelWindow {
            id: dock
            property var modelData
            screen: modelData

            readonly property string edge: root.edge
            readonly property bool vertical: dock.edge === "left" || dock.edge === "right"
            // Floating keeps air round its plate; hang and docked sit flush,
            // so the room taken is the plate itself. Docked's window also holds
            // the concave curves just past the plate.
            readonly property bool flush: Services.Prefs.dockStyle !== "float"
            readonly property bool docked: Services.Prefs.dockStyle === "docked"
            readonly property int plateThick: Services.Sizes.dockIcon + Services.Sizes.dockPad
            readonly property int zoneThick: dock.flush ? dock.plateThick
                                                        : Services.Sizes.dockIcon + Services.Sizes.dockPad * 2
            readonly property int thick: dock.zoneThick + (dock.docked ? Services.Sizes.dockedR : 0)

            // Out of the way, or not. The zone is the whole difference: at 0 the
            // windows own the edge and the dock floats over them when asked.
            // Smart: hidden only while windows share this monitor's workspace.
            // Looked up by name: monitorFor() inside the Variants touches the list
            // its own model is built from, which loops.
            readonly property var monitor: dock.screen
                ? Hyprland.monitors.values.find(m => m.name === dock.screen.name) || null : null
            readonly property int activeWs: dock.monitor && dock.monitor.activeWorkspace
                ? dock.monitor.activeWorkspace.id : -1
            readonly property bool occupied: Hyprland.toplevels.values.some(
                t => t.workspace && t.workspace.id === dock.activeWs)
            readonly property bool peeking: Services.Prefs.dockAutohide
                && (!Services.Prefs.dockSmart || dock.occupied)
            // Is the pointer on the dock? The thread at the edge never moves, so
            // it can wake a dock that has slid off screen; the plate keeps it out.
            readonly property bool pointerOn: lane.hovered || onDock.hovered
            // A minimum stay, copied from Bar.qml's `stayOut`: giving the room
            // back reflows the windows, and a reflow under the pointer can cost
            // the surface its hover for an instant, which reads as a shiver.
            Timer { id: stayOut; interval: 420 }
            // Grace after leaving: overshooting the icons by a few pixels hid it
            // at once, and only the thread could bring it back.
            Timer { id: linger; interval: 600 }
            // Room is given back only once the slide has finished, or the
            // windows grow into a dock still on its way out.
            Timer { id: zoneHold; interval: Services.Sizes.msEmphasis }
            onPointerOnChanged: pointerOn ? stayOut.restart() : linger.restart()

            readonly property bool out: !dock.peeking || dock.pointerOn || stayOut.running || linger.running || Services.Tour.dockOut
            onOutChanged: if (!out) zoneHold.restart()
            // Never unmapped while enabled, like the bar: mapping a surface under
            // the pointer lost its hover and the dock failed to come out.
            visible: Services.Prefs.dockEnabled

            anchors {
                top: dock.edge !== "bottom"
                bottom: dock.edge !== "top"
                left: dock.edge !== "right"
                right: dock.edge !== "left"
            }
            implicitHeight: dock.vertical ? 0 : dock.thick
            implicitWidth: dock.vertical ? dock.thick : 0

            color: "transparent"
            exclusionMode: ExclusionMode.Normal
            exclusiveZone: (dock.out || zoneHold.running) ? dock.zoneThick : 0
            WlrLayershell.layer: WlrLayer.Top
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
            // The thread at the edge always, plus the plate while out -- never the
            // edge-wide band, which ate the clicks meant for the windows. Numbers,
            // not `item:`: the plate carries the slide Translate.
            mask: Region {
                x: thread.x; y: thread.y; width: thread.width; height: thread.height
                Region {
                    intersection: Intersection.Combine
                    x: plate.x; y: plate.y
                    width: dock.out ? plate.width : 0
                    height: dock.out ? plate.height : 0
                }
            }

            // The tour's spotlight, on the plate where it comes to rest. This
            // window is only as thick as the dock, so its origin on the screen
            // is the far edge minus its own size.
            Binding {
                target: Services.Tour
                property: "target"
                value: Qt.rect((dock.edge === "right" ? dock.screen.width - dock.width : 0) + plate.x,
                               (dock.edge === "bottom" ? dock.screen.height - dock.height : 0) + plate.y,
                               plate.width, plate.height)
                when: Services.Tour.dockOut && dock.screen && dock.screen.name === Services.Screens.activeName
                restoreMode: Binding.RestoreNone
            }

            Item {
                id: thread
                width: dock.vertical ? Services.Sizes.peekPx : dock.width
                height: dock.vertical ? dock.height : Services.Sizes.peekPx
                x: dock.edge === "right" ? dock.width - Services.Sizes.peekPx : 0
                y: dock.edge === "bottom" ? dock.height - Services.Sizes.peekPx : 0
                HoverHandler { id: lane }
            }

            Rectangle {
                id: plate
                // Across the edge: centred in its air when floating, against
                // the screen edge otherwise. Along it: the icons, or the whole
                // edge when docked.
                readonly property real crossPos: !dock.flush ? (dock.zoneThick - dock.plateThick) / 2
                    : (dock.edge === "top" || dock.edge === "left") ? 0 : dock.thick - dock.plateThick
                width: dock.vertical ? dock.plateThick
                     : dock.docked ? dock.width : row.width + Services.Sizes.dockPad * 2
                height: !dock.vertical ? dock.plateThick
                      : dock.docked ? dock.height : row.height + Services.Sizes.dockPad * 2
                x: dock.vertical ? plate.crossPos : (dock.width - width) / 2
                y: dock.vertical ? (dock.height - height) / 2 : plate.crossPos
                radius: dock.docked ? 0 : Services.Sizes.pillR
                // Hang: the corners on the screen edge stay square.
                readonly property bool hung: Services.Prefs.dockStyle === "hang"
                topLeftRadius: plate.hung && (dock.edge === "top" || dock.edge === "left") ? 0 : radius
                topRightRadius: plate.hung && (dock.edge === "top" || dock.edge === "right") ? 0 : radius
                bottomLeftRadius: plate.hung && (dock.edge === "bottom" || dock.edge === "left") ? 0 : radius
                bottomRightRadius: plate.hung && (dock.edge === "bottom" || dock.edge === "right") ? 0 : radius
                // Outlined, not merely see-through: glass with a 1 px line in
                // `fillRest` is no line at all over a wallpaper, and the dock
                // read as a smudge instead of a drawn shape.
                //
                // Solid is `surfacePill`, NOT `pillPlate`: that token is
                // `barSolid ? transparent : surfacePill`, and it means "the BAR
                // is one plate, so the capsules on it do not paint a second
                // one". The dock is its own surface on another edge; borrowing
                // it left the dock with no plate at all -- bare icons floating
                // over the wallpaper -- the moment the bar went solid.
                color: Services.Prefs.dockGlass ? Services.Colors.surfaceGlass
                                                : Services.Colors.surfacePill
                border.width: Services.Prefs.dockGlass ? Services.Sizes.outlineW : 0
                border.color: Services.Colors.fillOutline

                // Keeps the dock out while the pointer is on it, not only while
                // it is on the sliver underneath.
                HoverHandler { id: onDock }

                // The bar's own ornaments, riding the plate so they slide with it.
                BarParts.HangCorners {
                    visible: plate.hung
                    edge: dock.edge
                    start: 0
                    len: dock.vertical ? plate.height : plate.width
                    thick: dock.plateThick
                    r: Services.Sizes.dockedR
                    fill: plate.color
                    stroke: Services.Colors.fillOutline
                    strokeW: plate.border.width
                }
                BarParts.DockedCorners {
                    visible: dock.docked
                    edge: dock.edge
                    alongLen: dock.vertical ? plate.height : plate.width
                    thick: dock.plateThick
                    r: Services.Sizes.dockedR
                    fill: plate.color
                    stroke: Services.Colors.fillOutline
                    strokeW: plate.border.width
                }

                // Auto-hide is a slide, like the bar: the plate walks out through
                // the edge and the surface clips what is past it.
                readonly property int off: dock.out ? 0 : dock.thick
                transform: Translate {
                    x: !dock.vertical ? 0 : (dock.edge === "right" ? plate.off : -plate.off)
                    y: dock.vertical ? 0 : (dock.edge === "bottom" ? plate.off : -plate.off)
                    Behavior on x { UI.Anim { speed: Services.Sizes.msEmphasis } }
                    Behavior on y { UI.Anim { speed: Services.Sizes.msEmphasis } }
                }

                Grid {
                    id: row
                    anchors.centerIn: parent
                    // Exactly as many as stand in the row: spare columns are
                    // phantom spacing.
                    columns: dock.vertical ? 1 : row.entries.length
                    spacing: Services.Sizes.barGap
                    horizontalItemAlignment: Grid.AlignHCenter
                    verticalItemAlignment: Grid.AlignVCenter

                    // Pinned first, in the user's order; then whatever else has
                    // a window. A pinned application that is running shows once,
                    // with its dot lit -- never twice.
                    readonly property var items: {
                        const pins = Services.DockItems.dockPinList
                        let out = pins.slice()
                        for (const cls in Services.Windows.runningIds)
                            if (!pins.some(p => Services.Windows.sameApp(p, cls)))
                                out.push(cls)
                        return out
                    }

                    // The whole row in order: pills and shortcuts on the side of
                    // the apps each was given, shortcuts outermost, a short rule
                    // between groups.
                    readonly property var entries: {
                        const pills = Services.DockItems.pills.map(id => ({ kind: "pill", id: id }))
                        const links = Services.DockItems.links.map((l, i) => ({ kind: "link", l: l, i: i }))
                        const apps = row.items.map(id => ({ kind: "app", id: id }))
                        const before = [], after = []
                        if (Services.Prefs.dockLinksSide === "before") before.push(links)
                        if (Services.Prefs.dockPillsSide === "before") before.push(pills)
                        if (Services.Prefs.dockPillsSide !== "before") after.push(pills)
                        if (Services.Prefs.dockLinksSide !== "before") after.push(links)
                        const groups = before.concat([apps], after).filter(g => g.length > 0)
                        let out = []
                        groups.forEach((g, k) => {
                            if (k > 0) out.push({ kind: "rule" })
                            out = out.concat(g)
                        })
                        return out
                    }

                    Repeater {
                        model: row.entries
                        delegate: Loader {
                            required property var modelData
                            readonly property var e: modelData
                            sourceComponent: modelData.kind === "app" ? appTile
                                           : modelData.kind === "pill" ? pillTile
                                           : modelData.kind === "link" ? linkTile : ruleTile
                        }
                    }

                    Component {
                        id: appTile
                        DockIcon {
                            readonly property string id_: parent ? parent.e.id : ""
                            appId: id_
                            // Pinned entries are .desktop ids; the ones that
                            // joined because they are open are window classes.
                            entry: Services.Apps.byId(id_) || Services.Apps.byClass(id_)
                            running: Services.Windows.isRunning(id_)
                            windowClass: Services.Windows.classOf(id_)
                            focused: Services.Windows.isFocused(id_)
                        }
                    }
                    // A right-click takes a pill or shortcut off, the way it
                    // unpins an app.
                    Component {
                        id: pillTile
                        DockTile {
                            readonly property string id_: parent ? parent.e.id : ""
                            glyph: Services.DockItems.pillGlyph(id_)
                            text: Services.DockItems.pillText(id_, dock.vertical)
                            lit: Services.DockItems.pillLit(id_)
                            onClicked: Services.DockItems.pillClick(id_)
                            onWheeled: delta => Services.DockItems.pillWheel(id_, delta)
                            onRightClicked: {
                                Services.DockItems.togglePill(id_)
                                root.saidOff()
                            }
                        }
                    }
                    Component {
                        id: linkTile
                        DockTile {
                            readonly property var e_: parent ? parent.e : ({ l: {}, i: -1 })
                            glyph: Services.DockItems.linkGlyph(e_.l)
                            lit: Services.DockItems.linkLit(e_.l)
                            onClicked: Services.DockItems.linkClick(e_.l)
                            onRightClicked: {
                                Services.DockItems.removeLink(e_.i)
                                root.saidOff()
                            }
                        }
                    }
                    Component {
                        id: ruleTile
                        Rectangle {
                            width: dock.vertical ? Services.Sizes.dockIcon * 0.5 : 2
                            height: dock.vertical ? 2 : Services.Sizes.dockIcon * 0.5
                            radius: 1
                            color: Services.Colors.fillOutline
                        }
                    }
                }
            }
        }
    }
}
