import QtQuick
import QtQuick.Layouts

import "root:/services" as Services
import "root:/modules/widgets" as Widgets
import "root:/modules/ui" as UI

// The 3x3 board Settings > Display arranges monitors on. Nine slots instead of
// a free canvas: the eight around the centre are exactly the eight ways a
// second screen can touch the first, and snapping to them means no gap can ever
// open up -- Hyprland allows gaps, but a gap is a strip the cursor cannot cross.
//
// Monitors that have no place yet, and mirrors, wait in the tray underneath:
// a mirrored output has no geometry of its own, so it has no business on a
// board that is only about position.
FocusScope {
    id: grid

    property string selected: ""
    signal picked(string key)

    // ── Keyboard ─────────────────────────────────────────────────────────
    // The board was a drag target and nothing else, which made arranging
    // monitors the one thing in Settings you could not do without a mouse.
    //
    // Arrows walk a ring around the nine cells. Enter picks up whatever is
    // under it -- the same thing a tap does. Shift+arrows carry the picked one
    // to the next cell, and because moveToCell SWAPS, carrying it onto an
    // occupied cell trades the two rather than refusing.
    //
    // Focus is taken on a click and by tabbing in, never claimed outright:
    // Settings is full of text fields, and a grid that grabs arrow keys the
    // moment it is on screen eats their cursor.
    property int cursor: 0
    activeFocusOnTab: true

    function step(d) {
        const n = Math.max(0, Math.min(8, grid.cursor + d))
        // Left from the left edge, or right from the right edge, is nothing.
        if (d === -1 && grid.cursor % 3 === 0) return
        if (d === 1 && grid.cursor % 3 === 2) return
        grid.cursor = n
    }
    function carry(d) {
        if (grid.selected === "") return
        const from = grid.cursor
        grid.step(d)
        if (grid.cursor === from) return
        Services.Displays.moveToCell(grid.selected, grid.cursor)
    }

    Keys.onLeftPressed: event => event.modifiers & Qt.ShiftModifier ? grid.carry(-1) : grid.step(-1)
    Keys.onRightPressed: event => event.modifiers & Qt.ShiftModifier ? grid.carry(1) : grid.step(1)
    Keys.onUpPressed: event => event.modifiers & Qt.ShiftModifier ? grid.carry(-3) : grid.step(-3)
    Keys.onDownPressed: event => event.modifiers & Qt.ShiftModifier ? grid.carry(3) : grid.step(3)
    Keys.onReturnPressed: grid.pickHere()
    Keys.onSpacePressed: grid.pickHere()

    function pickHere() {
        const k = grid.placed[grid.cursor]
        if (k !== undefined) { grid.selected = k; grid.picked(k) }
    }

    // 16:9, so a cell reads as a screen rather than a button.
    readonly property int cellW: 132
    readonly property int cellH: 76
    readonly property int gap: 8

    implicitWidth: cellW * 3 + gap * 2
    implicitHeight: board.height + tray.height + (tray.visible ? 16 : 0)

    // Everything Hyprland currently reports, split by where it belongs.
    // A cell holds one screen. If two ever claim the same one the second goes to
    // the tray rather than on top of the first: the board is a mapping from cell
    // to screen, so a silent overwrite made a monitor disappear from the panel
    // altogether -- not on the board, not in the tray, impossible to pick.
    readonly property var placed: {
        const out = {}
        for (const m of Services.Displays.monitors) {
            const k = Services.Displays.keyOf(m)
            const e = Services.Displays.entry(k)
            if (e.mirror === "" && e.cell >= 0 && e.cell <= 8 && out[e.cell] === undefined)
                out[e.cell] = k
        }
        return out
    }
    readonly property var loose: {
        const out = []
        for (const m of Services.Displays.monitors) {
            const k = Services.Displays.keyOf(m)
            const e = Services.Displays.entry(k)
            const onBoard = e.mirror === "" && e.cell >= 0 && e.cell <= 8
                && grid.placed[e.cell] === k
            if (!onBoard) out.push(k)
        }
        return out
    }

    function shortName(key) {
        const m = Services.Displays.byKey(key)
        return m ? m.name : key
    }
    function sizeLabel(key) {
        const m = Services.Displays.byKey(key)
        if (!m) return ""
        const e = Services.Displays.entry(key)
        const s = Services.Displays.logicalSize(m, e)
        return s.w + "×" + s.h
    }

    Grid {
        id: board
        columns: 3
        spacing: grid.gap
        anchors.horizontalCenter: parent.horizontalCenter

        Repeater {
            model: 9
            delegate: Rectangle {
                id: cell
                required property int index
                readonly property string key: grid.placed[index] !== undefined ? grid.placed[index] : ""
                readonly property bool empty: key === ""
                readonly property bool isCentre: index === 4

                width: grid.cellW
                height: grid.cellH
                radius: Services.Sizes.cardR
                // An empty slot is a recess in the card, not a control.
                color: Services.Colors.fillInset

                // Only the border moves while something is dragged over it. A
                // drop target is a state, not a hover, and the hover language is
                // reserved for the pointer resting on a thing you can press.
                border.width: 1
                // Three things this edge can say, and only one at a time: a drop
                // is landing, the keyboard is standing here, or this is the
                // middle. The ring only shows while the board has the focus --
                // a cursor on a thing that is not listening is a lie.
                readonly property bool atCursor: grid.activeFocus && grid.cursor === cell.index
                border.color: drop.containsDrag ? Services.Colors.ghost
                    : cell.atCursor ? Services.Colors.ghost
                    : (cell.isCentre ? Services.Colors.fillRest : Services.Colors.fillLine)
                Behavior on border.color { UI.ColorAnim { speed: Services.Sizes.msMicro } }

                DropArea {
                    id: drop
                    anchors.fill: parent
                    onDropped: function (drag) {
                        if (drag.source && drag.source.monKey)
                            Services.Displays.moveToCell(drag.source.monKey, cell.index)
                    }
                }

                // The centre says it is the middle even while it is empty, so
                // the board reads as a place before anything is on it.
                Text {
                    textFormat: Text.PlainText
                    anchors.centerIn: parent
                    visible: cell.empty
                    text: cell.isCentre ? "" : ""
                    font.family: "Material Symbols Rounded"
                    font.pixelSize: cell.isCentre ? 18 : 14
                    color: cell.isCentre ? Services.Colors.ash : Services.Colors.fillLine
                }

                MonitorCard {
                    visible: !cell.empty
                    monKey: cell.key
                    anchors.fill: parent
                    anchors.margins: 4
                    // A tap plants the cursor where you tapped and hands the
                    // board the focus, so the keyboard carries on from the
                    // monitor you just pointed at instead of from cell zero.
                    onTapped: {
                        grid.cursor = cell.index
                        grid.forceActiveFocus()
                        grid.picked(cell.key)
                    }
                }
            }
        }
    }

    // Not on the board: never arranged, or mirroring something else.
    ColumnLayout {
        id: tray
        anchors.top: board.bottom
        anchors.topMargin: 16
        anchors.horizontalCenter: parent.horizontalCenter
        width: board.width
        spacing: 6
        visible: grid.loose.length > 0

        Text {
            textFormat: Text.PlainText
            text: Services.I18n.t("settings.display.notPlaced")
            color: Services.Colors.mist
            font.pixelSize: Services.Sizes.fsMeta
            font.family: Services.Sizes.font
        }
        Flow {
            Layout.fillWidth: true
            spacing: grid.gap
            Repeater {
                model: grid.loose
                delegate: Item {
                    required property string modelData
                    width: grid.cellW
                    height: grid.cellH - 20
                    MonitorCard {
                        anchors.fill: parent
                        monKey: parent.modelData
                        onTapped: {
                            grid.forceActiveFocus()
                            grid.picked(parent.modelData)
                        }
                    }
                }
            }
        }
    }

    // One monitor, wherever it is standing. Draggable by the same internal-drag
    // route the bar layout editor uses: the id has to ride on the item, because
    // an internal drag carries the item and nothing else.
    component MonitorCard: Item {
        id: card
        property string monKey: ""
        signal tapped()

        readonly property var ent: Services.Displays.entry(card.monKey)
        readonly property bool mirrored: card.ent.mirror !== ""
        readonly property bool off: card.ent.disabled
        readonly property bool chosen: grid.selected === card.monKey
        readonly property bool warm: dragArea.containsMouse

        // Hover grows it and its letters brighten; the plate never lights up.
        scale: Services.Sizes.hoverScale(card.warm, dragArea.pressed)
        Behavior on scale { NumberAnimation { duration: Services.Sizes.pillHoverMs; easing.type: Services.Sizes.easeOut } }

        Rectangle {
            id: face
            width: card.width
            height: card.height
            radius: Services.Sizes.pillR
            // Selected wears the accent, which is what "this is the one" looks
            // like everywhere else in the shell. A mirror or a screen that is
            // off is not a place, and says so by going quiet.
            color: card.chosen ? Services.Colors.ghost : Services.Colors.fillRest
            gradient: Services.Prefs.useGradients && card.chosen ? Services.Colors.accentGradient : null
            opacity: card.mirrored || card.off ? 0.45 : 1.0
            Behavior on color { UI.ColorAnim {} }

            // What the drop target reads off the dragged item
            property string monKey: card.monKey

            Drag.active: dragArea.drag.active
            Drag.dragType: Drag.Internal
            Drag.hotSpot.x: width / 2
            Drag.hotSpot.y: height / 2
            Behavior on x { enabled: !dragArea.drag.active; UI.Anim { speed: Services.Sizes.msMicro } }
            Behavior on y { enabled: !dragArea.drag.active; UI.Anim { speed: Services.Sizes.msMicro } }

            ColumnLayout {
                anchors.centerIn: parent
                width: face.width - 8
                spacing: 1
                Text {
                    textFormat: Text.PlainText
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignHCenter
                    elide: Text.ElideRight
                    text: grid.shortName(card.monKey)
                    color: card.chosen ? Services.Colors.accentText
                         : card.warm ? Services.Colors.snow : Services.Colors.surfaceText
                    font.pixelSize: Services.Sizes.fsBody
                    font.bold: true
                    font.family: Services.Sizes.font
                    Behavior on color { UI.ColorAnim {} }
                }
                Text {
                    textFormat: Text.PlainText
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignHCenter
                    elide: Text.ElideRight
                    text: card.mirrored ? "mirror" : (card.off ? "off" : grid.sizeLabel(card.monKey))
                    color: card.chosen ? Services.Colors.accentBody : Services.Colors.surfaceBody
                    font.pixelSize: Services.Sizes.fsCaption
                    font.family: Services.Sizes.font
                    Behavior on color { UI.ColorAnim {} }
                }
            }

            MouseArea {
                id: dragArea
                anchors.fill: parent
                hoverEnabled: true
                drag.target: face
                drag.smoothed: false
                cursorShape: drag.active ? Qt.ClosedHandCursor : Qt.PointingHandCursor

                // A card sits INSIDE the cell that owns it, so a Drag.drop() on
                // a plain click lands on a DropArea straight away and re-places
                // the monitor nobody asked to move. Only a release that actually
                // travelled counts as a drop; everything else is a tap.
                property bool travelled: false
                onPressed: dragArea.travelled = false
                onPositionChanged: if (dragArea.drag.active) dragArea.travelled = true
                onReleased: {
                    if (dragArea.travelled) face.Drag.drop()
                    else card.tapped()
                    // Home again: reached when nothing caught it, and after a tap.
                    face.x = 0
                    face.y = 0
                }
            }
        }
    }
}
