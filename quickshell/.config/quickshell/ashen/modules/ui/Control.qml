import QtQuick

import "root:/services" as Services
import "root:/modules/widgets" as Widgets

// What everything you can point at has in common: it knows whether the pointer is
// on it and whether it is pressed, it grows a little under the pointer (the shell's
// one hover language) unless it is wide, and it says `clicked`. Buttons, toggles,
// chips and boxes start from this and add only what they draw. A FocusScope, so
// that focusing the control hands the focus to whatever inside it takes the keys.
FocusScope {
    id: root

    // Wide things do not grow: they brighten their content instead.
    property bool grows: true
    // Off: not pointable, and it does not react.
    property bool live: true
    property alias cursorShape: area.cursorShape

    readonly property bool hovered: area.containsMouse && root.live
    readonly property bool pressed: area.pressed && root.live

    signal clicked(var mouse)
    // The press itself, with where it landed: a ripple starts from it.
    signal pressedAt(var mouse)

    scale: root.grows && root.live ? Services.Sizes.hoverScale(root.hovered, root.pressed) : 1
    Behavior on scale { Widgets.Anim { speed: Services.Sizes.pillHoverMs } }

    // Below everything the control draws: its own parts take the press first.
    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        enabled: root.live
        acceptedButtons: Qt.LeftButton
        cursorShape: Qt.PointingHandCursor
        onPressed: mouse => root.pressedAt(mouse)
        onClicked: mouse => root.clicked(mouse)
    }
}
