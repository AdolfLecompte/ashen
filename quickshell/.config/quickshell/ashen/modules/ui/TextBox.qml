import QtQuick

import "root:/services" as Services
import "root:/modules/widgets" as Widgets

// The one text box. A plate that wears an accent ring while it has the keyboard, an
// optional glyph that lights with it, a placeholder that steps aside and fades once
// there is something typed, a clear cross that pops in with the first character and
// out with the last, and an optional count on the right. Hover leans the plate in;
// it never fills. Search fields, path and command fields, passwords and notes are
// all this, with a few properties set: none of them decides these things itself.
Control {
    id: root

    property string placeholder: ""
    property alias text: input.text
    // A glyph before the text (a magnifier, a lock); "" for none.
    property string glyph: ""
    // The cross that empties it.
    property bool clearable: false
    // "12 items", "3 results": shown quietly on the right, empty for none.
    property string trailing: ""
    // Drawn without its own plate, for a box that sits inside a toolbar.
    property bool bare: false
    // The typing arrives from elsewhere (the wallpaper picker's key handler): the
    // box only shows it, with a caret, and `cleared` is the owner's to act on.
    property bool readout: false
    // A lookup is out: the clear cross turns into a spinner.
    property bool busy: false
    // Matches whatever sits beside it: 8 by default, 12 next to the clipboard's tabs.
    property real cornerR: Services.Sizes.innerR
    property int fontSize: Services.Sizes.fsInput
    // Air before the first thing in the box.
    property int inset: 16
    property int echoMode: TextInput.Normal
    property color plateColor: Services.Colors.fillInset
    // Said in the ring: the colour of an error, kept on until it is put right.
    property bool invalid: false
    // Escape empties what is typed and, empty, says `escaped`. A box that is
    // being EDITED (a path, a command) says `escaped` at once instead: Escape
    // there is "never mind", not "clear".
    property bool escapeClears: true

    readonly property Item focusItem: input
    readonly property bool focused: input.activeFocus
    readonly property bool lit: root.focused || root.readout
    readonly property bool hasText: input.text.length > 0

    signal cleared()
    signal accepted()
    signal escaped()
    signal editingFinished()
    signal stepped(int dy, int dx)

    grows: false
    cursorShape: root.readout ? Qt.ArrowCursor : Qt.IBeamCursor
    implicitWidth: 260
    implicitHeight: 40

    // clear(), not `text = ""`: an assignment would cut the owner's binding.
    function clear() {
        if (!root.readout) input.clear()
        root.cleared()
    }
    function selectAll() { input.selectAll() }
    onClicked: if (!root.readout) input.forceActiveFocus()

    Surface {
        id: plate
        anchors.fill: parent
        visible: !root.bare
        radius: root.cornerR
        color: root.plateColor
        ring: root.focused || root.invalid
        ringColor: root.invalid ? Services.Colors.error_ : Services.Colors.ghost
        scale: Services.Sizes.hoverScale(root.hovered && !root.focused, false)
        Behavior on scale { Widgets.Anim { speed: Services.Sizes.pillHoverMs } }
    }

    Row {
        id: row
        anchors.fill: parent
        anchors.leftMargin: root.inset
        anchors.rightMargin: 8
        spacing: 10

        Text {
            id: glyphText
            textFormat: Text.PlainText
            anchors.verticalCenter: parent.verticalCenter
            visible: root.glyph !== ""
            text: root.glyph
            font.family: "Material Symbols Rounded"
            font.pixelSize: 17
            // Never accentText (that is for a label ON the accent fill); lit means
            // brighter than at rest, always.
            color: root.lit ? (root.bare ? Services.Colors.snow : Services.Colors.ghost)
                            : Services.Colors.mist
            Behavior on color { Widgets.ColorAnim { speed: Services.Sizes.msMicro } }
        }

        Item {
            id: field
            anchors.verticalCenter: parent.verticalCenter
            height: parent.height
            width: parent.width - (glyphText.visible ? glyphText.width + parent.spacing : 0)
                   - (trail.visible ? trail.width + parent.spacing : 0)
                   - (clearBtn.visible ? clearBtn.width + parent.spacing : 0)

            // Steps aside to the right and fades once there is something typed.
            Label {
                anchors.verticalCenter: parent.verticalCenter
                x: root.hasText ? 8 : 0
                opacity: root.hasText ? 0 : 1
                text: root.placeholder
                color: Services.Colors.ash
                font.pixelSize: root.fontSize
                elide: Text.ElideRight
                width: parent.width
                Behavior on x { Widgets.Anim { speed: Services.Sizes.msMicro } }
                Behavior on opacity { Widgets.Anim { speed: Services.Sizes.msMicro } }
            }

            TextInput {
                id: input
                anchors.fill: parent
                verticalAlignment: TextInput.AlignVCenter
                clip: true
                readOnly: root.readout
                activeFocusOnPress: !root.readout
                focus: true
                echoMode: root.echoMode
                color: Services.Colors.snow
                selectionColor: Services.Colors.ghost
                selectedTextColor: Services.Colors.accentText
                font.pixelSize: root.fontSize
                font.family: Services.Sizes.font
                Keys.onPressed: e => { if (Services.Readline.handle(e, input)) e.accepted = true }
                Keys.onUpPressed: root.stepped(-1, 0)
                Keys.onDownPressed: root.stepped(1, 0)
                Keys.onLeftPressed: e => { if (input.cursorPosition === 0) root.stepped(0, -1); else e.accepted = false }
                Keys.onRightPressed: e => { if (input.cursorPosition === input.length) root.stepped(0, 1); else e.accepted = false }
                Keys.onReturnPressed: root.accepted()
                Keys.onEscapePressed: { if (root.escapeClears && root.hasText) root.clear(); else root.escaped() }
                onEditingFinished: root.editingFinished()
            }

            // The readout has no real caret: this one says the box is listening.
            Rectangle {
                visible: root.readout && root.hasText
                anchors.verticalCenter: parent.verticalCenter
                x: Math.min(input.contentWidth, field.width) + 2
                width: 1.5
                height: 15
                radius: 1
                color: Services.Colors.ghost
                SequentialAnimation on opacity {
                    running: parent.visible && Services.Sizes.motion
                    loops: Animation.Infinite
                    NumberAnimation { to: 0.15; duration: 520 }
                    NumberAnimation { to: 1.0;  duration: 520 }
                }
            }
        }

        Label {
            id: trail
            anchors.verticalCenter: parent.verticalCenter
            visible: root.trailing !== ""
            text: root.trailing
            color: Services.Colors.ash
            font.pixelSize: 10
        }

        // Pops in with the first character, out with the last. While a lookup is
        // out the cross is a spinner instead, and does nothing.
        Item {
            id: clearBtn
            anchors.verticalCenter: parent.verticalCenter
            width: 24
            height: 24
            visible: root.clearable && opacity > 0.01
            opacity: root.hasText ? 1 : 0
            scale: root.hasText ? 1 : 0.6
            Behavior on opacity { Widgets.Anim { speed: Services.Sizes.msMicro } }
            Behavior on scale { Widgets.Anim { speed: Services.Sizes.msMicro } }
            Widgets.IconButton {
                anchors.fill: parent
                size: 24
                visible: !root.busy
                glyph: ""
                onActivated: { root.clear(); if (!root.readout) input.forceActiveFocus() }
            }
            Text {
                id: spinner
                textFormat: Text.PlainText
                anchors.centerIn: parent
                visible: root.busy
                text: ""
                color: Services.Colors.ash
                font.pixelSize: 16
                font.family: "Material Symbols Rounded"
                RotationAnimator on rotation {
                    running: root.busy && clearBtn.visible
                    from: 0; to: 360
                    duration: 900
                    loops: Animation.Infinite
                    onRunningChanged: if (!running) spinner.rotation = 0
                }
            }
        }
    }
}
