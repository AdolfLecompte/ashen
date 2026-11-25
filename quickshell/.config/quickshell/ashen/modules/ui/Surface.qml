import QtQuick

import "root:/services" as Services
import "root:/modules/widgets" as Widgets

// A plate: rounded, filled from the ladder in Colors, and able to wear an accent
// ring that fades in with `ring` (focus, selection). The one place a plate's
// corner and its ring are decided.
Rectangle {
    id: root

    property bool ring: false
    property color ringColor: Services.Colors.ghost

    radius: Services.Sizes.innerR
    color: Services.Colors.fillLine

    Rectangle {
        anchors.fill: parent
        radius: root.radius
        color: "transparent"
        border.width: 1.5
        border.color: root.ringColor
        opacity: root.ring ? 1 : 0
        Behavior on opacity { Widgets.Anim { speed: Services.Sizes.msMicro } }
    }
}
