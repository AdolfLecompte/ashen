import QtQuick

import "root:/services" as Services

// On/off switch. Reports the tap and leaves the flip to the caller, so the state
// always lives in the service that owns it.
// Off reads as a sunk, outlined slot with a small muted knob; on is the accent
// filled in, with a bigger knob. The knob brightens under the pointer and
// stretches while pressed, so the switch itself never has to grow.
Control {
    id: root

    property bool checked: false
    signal toggled()

    grows: false
    implicitWidth: 48
    implicitHeight: 26
    onClicked: root.toggled()

    Surface {
        id: track
        anchors.fill: parent
        radius: height / 2
        color: root.checked ? Services.Colors.ghost : Services.Colors.fillInset
        gradient: Services.Prefs.useGradients && root.checked ? Services.Colors.accentGradient : null
        // The outline is what keeps an OFF switch visible on a panel of its own
        // colour; once on, the fill says it and the outline goes.
        border.width: root.checked ? 0 : 1.5
        border.color: root.hovered ? Services.Colors.mist : Services.Colors.fillOutline
        Behavior on color { ColorAnim { speed: Services.Sizes.msMicro } }
        Behavior on border.color { ColorAnim { speed: Services.Sizes.msMicro } }
    }
    Rectangle {
        id: knob
        // The size is the state: small and quiet off, large on. A press stretches
        // it along the travel, which is the "it is about to move" cue.
        readonly property real d: root.checked ? 20 : 14
        height: d
        width: d + (root.pressed ? 6 : 0)
        radius: height / 2
        anchors.verticalCenter: parent.verticalCenter
        x: root.checked ? parent.width - width - 3 : 6
        // Reads whichever background it is standing on: the accent when the switch is
        // on, the muted tone when it is off. A fixed tone disappeared into the accent
        // on a light palette.
        color: root.checked ? (root.hovered ? Services.Colors.accentText : Services.Colors.accentBody)
                            : (root.hovered ? Services.Colors.snow : Services.Colors.mist)
        Behavior on x { Anim { speed: Services.Sizes.msStandard } }
        Behavior on width { Anim { speed: Services.Sizes.msInstant } }
        Behavior on height { Anim { speed: Services.Sizes.msStandard } }
        Behavior on color { ColorAnim { speed: Services.Sizes.msMicro } }
    }
}
