import QtQuick

import "root:/services" as Services
import "root:/modules/widgets" as Widgets

// On/off switch. Reports the tap and leaves the flip to the caller, so the state
// always lives in the service that owns it.
Control {
    id: root

    property bool checked: false
    signal toggled()

    grows: false
    implicitWidth: 52
    implicitHeight: 28
    onClicked: root.toggled()

    Surface {
        id: track
        anchors.fill: parent
        radius: Services.Sizes.cardR
        color: root.checked ? Services.Colors.ghost : Services.Colors.fillRest
        gradient: Services.Prefs.useGradients && root.checked ? Services.Colors.accentGradient : null
        Behavior on color { Widgets.ColorAnim { speed: Services.Sizes.msMicro } }
    }
    Rectangle {
        width: 20; height: 20; radius: Services.Sizes.pillR
        // Reads whichever background it is standing on: the accent when the switch is
        // on, the panel behind the track when it is off. A fixed tone disappeared
        // into the accent on a light palette.
        color: root.checked ? Services.Colors.accentBody : Services.Colors.surfaceBody
        Behavior on color { Widgets.ColorAnim { speed: Services.Sizes.msMicro } }
        anchors.verticalCenter: parent.verticalCenter
        x: root.checked ? parent.width - width - 4 : 4
        Behavior on x { Widgets.Anim {} }
    }
}
