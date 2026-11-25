import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import Quickshell.Widgets
import QtQuick
import "root:/modules/widgets" as Widgets
import "root:/services" as Services
import "root:/modules/ui" as UI

// Alt-tab, with the windows themselves rather than a list of names. The
// pictures are the same toplevel-export captures the workspace preview uses,
// so a window sitting on another workspace still shows what is on it.
PanelWindow {
    id: root
    property string emptyLine: Services.Voice.pick("switcher.empty")

    anchors { top: true; left: true; right: true; bottom: true }
    screen: Services.Screens.active
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    // Everything but the bar's strip: a click on a pill has to reach it,
    // or changing panels costs two. See widgets/ShellMask.qml.
    mask: Widgets.ShellMask { winW: root.width; winH: root.height; keepRect: host.restRect }
    readonly property bool shown: Services.AppState.switcherVisible
    visible: shown || closeDelay.running
    Timer { id: closeDelay; interval: host.holdMs }

    WlrLayershell.keyboardFocus: shown ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

    // Frozen while it is up: windows opening or closing mid-press would move
    // the tile under the selection.
    property var wins: []
    function collect() {
        // A toplevel without a class or a workspace is not a window anyone can
        // switch to: the list carries more handles than `hyprctl clients` does.
        const scope = Services.Prefs.switcherScope
        const mon = Hyprland.focusedMonitor
        const ws = mon && mon.activeWorkspace ? mon.activeWorkspace.id : -1
        const all = Hyprland.toplevels.values.filter(t =>
            t.lastIpcObject && t.lastIpcObject["class"] && t.workspace
            && (scope !== "output" || (mon && t.lastIpcObject.monitor === mon.id))
            && (scope !== "workspace" || t.workspace.id === ws))
        // Stable order, and the one a user can predict: by workspace, then by
        // where the window sits on it.
        return all.slice().sort((a, b) => {
            const wa = a.workspace ? a.workspace.id : 0
            const wb = b.workspace ? b.workspace.id : 0
            if (wa !== wb) return wa - wb
            const pa = a.lastIpcObject.at || [0, 0]
            const pb = b.lastIpcObject.at || [0, 0]
            return pa[0] !== pb[0] ? pa[0] - pb[0] : pa[1] - pb[1]
        })
    }

    readonly property int sel: Services.AppState.switcherIndex

    // The panel is built lazily, so the keybind's first step is waiting in
    // AppState by the time this runs: start on the window you are ON, then
    // play back what was asked while there was nothing to ask.
    function arm() {
        root.wins = root.collect()
        Services.AppState.switcherCount = root.wins.length
        const active = Hyprland.activeToplevel
        let at = 0
        for (let i = 0; i < root.wins.length; i++)
            if (active && root.wins[i] === active) at = i
        Services.AppState.switcherIndex = at
        const pending = Services.AppState.switcherPending
        Services.AppState.switcherPending = 0
        if (pending !== 0) Services.AppState.stepSwitcher(pending)
    }

    // `shown` may already be true when the panel is finally built, and a
    // property born at its new value emits no change -- the same trap the
    // workspace preview documents.
    Component.onCompleted: if (shown) arm()
    onShownChanged: {
        if (shown) {
            arm()
        } else {
            Services.AppState.switcherCount = 0
            Services.AppState.switcherPending = 0
            closeDelay.restart()
        }
    }

    // Alt-tab without holding a key: it stays up until it is told to go.
    // Nothing closes it on its own -- Enter/Space or a click commit, Escape
    // and a click outside cancel.
    readonly property var scopes: ["all", "output", "workspace"]
    function setScope(s) {
        Services.Prefs.switcherScope = s
        root.arm()
    }
    function cycleScope(d) {
        const i = root.scopes.indexOf(Services.Prefs.switcherScope)
        root.setScope(root.scopes[((i < 0 ? 0 : i) + d + 3) % 3])
    }

    function step(d) {
        if (root.wins.length === 0) return
        const n = root.wins.length
        Services.AppState.switcherIndex = (Services.AppState.switcherIndex + d + n) % n
    }

    function focusAt(i) {
        const w = root.wins[i]
        if (!w || !w.lastIpcObject) return
        Quickshell.execDetached(["sh", "-c",
            "hyprctl dispatch 'hl.dsp.focus({ window = \"address:"
            + w.lastIpcObject.address + "\" })'"])
    }

    // The panel holds the keyboard while it is up, and Hyprland hands focus
    // back to whatever had it the moment that layer lets go -- which landed
    // ON TOP of the window we had just focused, so every switch bounced
    // straight back. So: let go first, focus after.
    property int pendingFocus: -1
    Timer {
        id: focusAfter
        // Past the close animation, not just past the click: the layer surface
        // stays mapped while the card shrinks, and Hyprland restores focus to
        // the previous window when it finally goes. Focusing before that and
        // the restore lands on top of us -- which is the bounce this had.
        interval: host.holdMs + 80
        onTriggered: {
            root.focusAt(root.pendingFocus)
            root.pendingFocus = -1
        }
    }

    function commit() {
        root.pendingFocus = root.sel
        root.close()
        focusAfter.restart()
    }
    function close() {
        Services.AppState.switcherVisible = false
    }

    Rectangle {
        anchors.fill: parent
        color: Services.Colors.scrim
        opacity: root.shown ? 1.0 : 0.0
        Behavior on opacity { UI.Anim { speed: Services.Sizes.msPronounced } }
        MouseArea { anchors.fill: parent; enabled: root.shown; onClicked: root.close() }
    }

    FocusScope {
        anchors.fill: parent
        focus: root.shown
        Keys.onEscapePressed: root.close()
        Keys.onTabPressed: root.step(1)
        Keys.onBacktabPressed: root.step(-1)
        Keys.onRightPressed: root.step(1)
        Keys.onLeftPressed: root.step(-1)
        Keys.onUpPressed: root.cycleScope(-1)
        Keys.onDownPressed: root.cycleScope(1)
        Keys.onReturnPressed: root.commit()
        Keys.onEnterPressed: root.commit()
        Keys.onSpacePressed: root.commit()
    }

    Widgets.PanelHost {
        staged: true
        id: host
        shown: root.shown
        // No pill: it is opened by a key, so it unfolds where it rests.
        pillKey: ""
        restSide: "center"
        cardRadius: Services.Sizes.panelR

        readonly property int gap: 18
        readonly property int pad: 18
        readonly property int count: Math.max(1, root.wins.length)
        // One row up to three, 2x2 for four, 3x2 up to six; past that the rows
        // widen instead of adding a fourth. Tiles as big as the screen allows, capped.
        readonly property int cols: count <= 3 ? count : count === 4 ? 2
                                  : count <= 6 ? 3 : Math.max(4, Math.ceil(count / 3))
        readonly property int rows: Math.ceil(count / cols)
        readonly property int labelH: 30
        readonly property int scopeH: 30
        readonly property int fitW: (root.width - 160 - pad * 2 - gap * (cols - 1)) / cols
        readonly property int fitH: ((root.height - 200 - scopeH - 12 - pad * 2 - gap * (rows - 1)) / rows
                                     - labelH) * 16 / 9
        readonly property int tileW: Math.max(160, Math.min(600, fitW, fitH))
        readonly property int shotH: Math.round(tileW * 9 / 16)
        readonly property int tileH: shotH + labelH

        openW: cols * tileW + (cols - 1) * gap + pad * 2
        openH: scopeH + 12 + rows * tileH + (rows - 1) * gap + pad * 2
        // Tiles standing on their own, like the power menu: no plate around
        // them and none under the chosen one. What marks it is that it grew.
        cardColor: "transparent"

        body: Component {
            Item {
                id: card

                // The tiles land one after another out of the card's single
                // content driver -- the power menu's arrival, four windows deep.
                function stage(i) {
                    const start = Math.min(0.5, i * 0.1)
                    return Math.max(0, Math.min(1, (host.contentAmt - start) / (1 - start)))
                }

                // All windows, this monitor's, or this workspace's (also ↑/↓).
                Row {
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: host.pad
                    spacing: 6
                    opacity: card.stage(0)
                    transform: Translate { y: (1 - card.stage(0)) * Services.Sizes.stageRise }
                    Repeater {
                        model: [
                            { id: "all", glyph: "\ue5c3" },
                            { id: "output", glyph: "\uef5b" },
                            { id: "workspace", glyph: "\ue6fa" }
                        ]
                        delegate: Rectangle {
                            id: scopeChip
                            required property var modelData
                            readonly property bool on: Services.Prefs.switcherScope === modelData.id
                            width: 40
                            height: host.scopeH
                            radius: Services.Sizes.pillR
                            color: on ? Services.Colors.ghost : Services.Colors.surfacePill
                            Behavior on color { UI.ColorAnim { speed: Services.Sizes.msMicro } }
                            Text {
                                textFormat: Text.PlainText
                                anchors.centerIn: parent
                                text: scopeChip.modelData.glyph
                                color: scopeChip.on ? Services.Colors.accentText
                                     : scopeHover.containsMouse ? Services.Colors.snow : Services.Colors.mist
                                font.pixelSize: 17
                                font.family: "Material Symbols Rounded"
                                scale: Services.Sizes.hoverScale(scopeHover.containsMouse, scopeHover.pressed)
                            }
                            MouseArea {
                                id: scopeHover
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.setScope(scopeChip.modelData.id)
                            }
                        }
                    }
                }

                Item {
                    x: host.pad
                    y: host.pad + host.scopeH + 12
                    width: parent.width - host.pad * 2

                    Repeater {
                        model: root.wins

                        delegate: Item {
                            id: tile
                            required property var modelData
                            required property int index
                            readonly property var io: modelData.lastIpcObject
                            readonly property bool picked: root.sel === tile.index

                            width: host.tileW
                            height: host.tileH
                            // Row by row, the last one centred under the rest.
                            readonly property int row: Math.floor(index / host.cols)
                            readonly property int inRow: Math.min(host.cols, root.wins.length - row * host.cols)
                            x: (parent.width - inRow * host.tileW - (inRow - 1) * host.gap) / 2
                               + (index - row * host.cols) * (host.tileW + host.gap)
                            y: row * (host.tileH + host.gap)

                            opacity: card.stage(index)
                            // The shell's one hover language, and the chosen
                            // window wears it whether the pointer or the key
                            // put it there.
                            // Grows by ~16 px, not the pill's 6%: 6% of a 600 px shot is 36.
                            scale: (0.92 + 0.08 * card.stage(index))
                                   * (hover.pressed ? Services.Sizes.pillPressScale
                                      : tile.picked ? Math.min(Services.Sizes.pillHoverScale, 1 + 16 / host.tileW) : 1)
                            Behavior on scale {
                                NumberAnimation {
                                    duration: Services.Sizes.pillHoverMs
                                    easing.type: Services.Sizes.easeOut
                                }
                            }

                            MouseArea {
                                id: hover
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onEntered: Services.AppState.switcherIndex = tile.index
                                onClicked: root.commit()
                            }

                            ClippingRectangle {
                                id: frame
                                width: parent.width
                                height: host.shotH
                                radius: 14
                                color: Services.Colors.abyss
                                // A hairline, not a plate: with four shots side
                                // by side, growing alone does not say which one
                                // the key is on.
                                border.width: 2
                                border.color: tile.picked ? Services.Colors.ghost : "transparent"
                                Behavior on border.color { UI.ColorAnim { speed: Services.Sizes.msMicro } }

                                ScreencopyView {
                                    id: shot
                                    anchors.fill: parent
                                    anchors.margins: 2
                                    // Only while the switcher is on screen. `wins` keeps
                                    // its windows after a close, and a capture left
                                    // standing on one that is later closed fails on
                                    // the compositor side -- which Quickshell turns
                                    // into a fatal Wayland error and the whole shell
                                    // goes down. Detached while hidden instead.
                                    captureSource: root.shown && tile.io && tile.io.mapped !== false && !tile.io.hidden
                                                   ? tile.modelData.wayland : null
                                    // One frame per window, not a stream. A window that
                                    // closes while its capture is live makes the
                                    // compositor fail the frame, and Quickshell 0.3.2
                                    // answers with a Wayland protocol error that
                                    // takes the whole shell down (reproduced: about
                                    // one close in three). A finished capture has
                                    // nothing outstanding, so closing under it is safe.
                                    live: false
                                    visible: hasContent
                                }

                                // Until a frame lands -- and for anything that
                                // never hands one over -- the app is still most
                                // of what a tile is for.
                                Text {
                                    textFormat: Text.PlainText
                                    anchors.centerIn: parent
                                    visible: !shot.hasContent
                                    text: Services.Windows.iconForClass(tile.io ? tile.io["class"] : "")
                                    color: Services.Colors.ghost
                                    font.family: "Material Symbols Rounded"
                                    font.pixelSize: 40
                                }
                            }

                            Text {
                                textFormat: Text.PlainText
                                anchors.top: frame.bottom
                                anchors.topMargin: 9
                                anchors.horizontalCenter: parent.horizontalCenter
                                width: parent.width - 8
                                horizontalAlignment: Text.AlignHCenter
                                text: (tile.io && tile.io.title) ? tile.io.title
                                                                 : (tile.io ? tile.io["class"] : "")
                                color: tile.picked ? Services.Colors.snow : Services.Colors.mist
                                font.pixelSize: 12
                                font.bold: tile.picked
                                font.family: Services.Sizes.font
                                elide: Text.ElideRight
                            }
                        }
                    }
                }

                // Nothing to switch to is a state, not an empty card.
                Text {
                    textFormat: Text.PlainText
                    anchors.centerIn: parent
                    visible: root.wins.length === 0
                    opacity: host.contentAmt
                    text: root.emptyLine.toUpperCase()
                    color: Services.Colors.ash
                    font.pixelSize: 11
                    font.bold: true
                    font.family: Services.Sizes.font
                }
            }
        }
    }
}
