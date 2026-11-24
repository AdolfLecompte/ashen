import QtQuick

import "root:/services" as Services

// The one search box: wallpaper picker, clipboard, Settings. A plate with a
// magnifier that lights when it has the keyboard, a ring that fades in around
// it, a placeholder that steps aside once you type, a clear button that pops
// in, and an optional count on the right. Hover grows it; it never fills.
Item {
    id: root

    property string placeholder: ""
    property alias text: input.text
    // "12 items", "3 results": shown quietly on the right, empty for none.
    property string trailing: ""
    // Drawn without its own plate, for a box that sits inside a toolbar.
    property bool bare: false
    // The typing arrives from elsewhere (the wallpaper picker's key handler):
    // the box only shows it, with a caret, and `cleared` is the owner's to act on.
    property bool readout: false
    // A lookup is out: the clear cross turns into a spinner.
    property bool busy: false
    // Matches whatever sits beside it: 8 by default, 12 next to the clipboard's tabs.
    property real cornerR: Services.Sizes.innerR

    readonly property Item focusItem: input
    readonly property bool focused: input.activeFocus
    readonly property bool lit: root.focused || root.readout
    readonly property bool hasText: input.text.length > 0

    signal cleared()
    signal accepted()
    signal escaped()
    signal stepped(int dy, int dx)

    implicitWidth: 260
    implicitHeight: 40

    // clear(), not `text = ""`: an assignment would cut the owner's binding.
    function clear() {
        if (!root.readout) input.clear()
        root.cleared()
    }

    // Plate, then the ring that appears with focus.
    Rectangle {
        id: plate
        anchors.fill: parent
        visible: !root.bare
        radius: root.cornerR
        color: Services.Colors.fillInset
        scale: Services.Sizes.hoverScale(hover.containsMouse && !root.focused, false)
        Behavior on scale { NumberAnimation { duration: Services.Sizes.pillHoverMs; easing.type: Services.Sizes.easeOut } }

        Rectangle {
            anchors.fill: parent
            radius: parent.radius
            color: "transparent"
            border.width: 1.5
            border.color: Services.Colors.ghost
            opacity: root.focused ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: Services.Sizes.msMicro; easing.type: Services.Sizes.easeOut } }
        }
    }

    MouseArea {
        id: hover
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: root.readout ? Qt.ArrowCursor : Qt.IBeamCursor
        acceptedButtons: Qt.LeftButton
        onClicked: if (!root.readout) input.forceActiveFocus()
    }

    Row {
        id: row
        anchors.fill: parent
        anchors.leftMargin: root.bare ? 16 : 16
        anchors.rightMargin: 8
        spacing: 10

        Text {
            id: glyph
            textFormat: Text.PlainText
            anchors.verticalCenter: parent.verticalCenter
            text: "\ue8b6"
            font.family: "Material Symbols Rounded"
            font.pixelSize: 17
            // Never accentText (that is for a label ON the accent fill); lit means
            // brighter than at rest, always.
            color: root.lit ? (root.bare ? Services.Colors.snow : Services.Colors.ghost)
                            : Services.Colors.mist
            Behavior on color { ColorAnimation { duration: Services.Sizes.msMicro } }
        }

        Item {
            id: field
            anchors.verticalCenter: parent.verticalCenter
            height: parent.height
            width: parent.width - glyph.width - parent.spacing
                   - (trail.visible ? trail.width + parent.spacing : 0)
                   - (clearBtn.visible ? clearBtn.width + parent.spacing : 0)

            // Steps aside to the right and fades once there is something typed.
            Text {
                textFormat: Text.PlainText
                anchors.verticalCenter: parent.verticalCenter
                x: root.hasText ? 8 : 0
                opacity: root.hasText ? 0 : 1
                text: root.placeholder
                color: Services.Colors.ash
                font.pixelSize: 13
                font.family: Services.Sizes.font
                elide: Text.ElideRight
                width: parent.width
                Behavior on x { NumberAnimation { duration: Services.Sizes.msMicro; easing.type: Services.Sizes.easeOut } }
                Behavior on opacity { NumberAnimation { duration: Services.Sizes.msMicro } }
            }

            TextInput {
                id: input
                anchors.fill: parent
                verticalAlignment: TextInput.AlignVCenter
                clip: true
                readOnly: root.readout
                activeFocusOnPress: !root.readout
                color: Services.Colors.snow
                selectionColor: Services.Colors.ghost
                selectedTextColor: Services.Colors.accentText
                font.pixelSize: 13
                font.family: Services.Sizes.font
                Keys.onPressed: e => { if (Services.Readline.handle(e, input)) e.accepted = true }
                Keys.onUpPressed: root.stepped(-1, 0)
                Keys.onDownPressed: root.stepped(1, 0)
                Keys.onLeftPressed: e => { if (input.cursorPosition === 0) root.stepped(0, -1); else e.accepted = false }
                Keys.onRightPressed: e => { if (input.cursorPosition === input.length) root.stepped(0, 1); else e.accepted = false }
                Keys.onReturnPressed: root.accepted()
                Keys.onEscapePressed: { if (root.hasText) root.clear(); else root.escaped() }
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

        Text {
            id: trail
            textFormat: Text.PlainText
            anchors.verticalCenter: parent.verticalCenter
            visible: root.trailing !== ""
            text: root.trailing
            color: Services.Colors.ash
            font.pixelSize: 10
            font.family: Services.Sizes.font
        }

        // Pops in with the first character, out with the last. While a lookup
        // is out the cross is a spinner instead, and does nothing.
        Item {
            id: clearBtn
            anchors.verticalCenter: parent.verticalCenter
            width: 24
            height: 24
            visible: opacity > 0.01
            opacity: root.hasText ? 1 : 0
            scale: root.hasText ? 1 : 0.6
            Behavior on opacity { NumberAnimation { duration: Services.Sizes.msMicro } }
            Behavior on scale { NumberAnimation { duration: Services.Sizes.msMicro; easing.type: Services.Sizes.easeOut } }
            IconButton {
                anchors.fill: parent
                size: 24
                visible: !root.busy
                glyph: "\ue5cd"
                onActivated: { root.clear(); if (!root.readout) input.forceActiveFocus() }
            }
            Text {
                id: spinner
                textFormat: Text.PlainText
                anchors.centerIn: parent
                visible: root.busy
                text: "\ue9d0"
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
