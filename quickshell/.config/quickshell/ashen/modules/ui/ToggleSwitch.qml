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
        // it toward where it will go, which is the "it is about to move" cue.
        readonly property real d: root.checked ? 20 : 14
        readonly property real stretch: root.pressed ? 6 : 0
        // The two edges travel on their own: the one the knob is heading for
        // leaves first and the other follows, so it stretches toward the way it
        // is going, whichever way that is.
        readonly property real wantL: root.checked ? root.width - 3 - d - stretch : 6
        readonly property real wantR: root.checked ? root.width - 3 : 6 + d + stretch
        property real edgeL: wantL
        property real edgeR: wantR
        Behavior on edgeL { Anim { speed: root.checked ? Services.Sizes.msPronounced : Services.Sizes.msMicro } }
        Behavior on edgeR { Anim { speed: root.checked ? Services.Sizes.msMicro : Services.Sizes.msPronounced } }
        x: edgeL
        width: edgeR - edgeL
        height: d
        radius: height / 2
        anchors.verticalCenter: parent.verticalCenter
        // Reads whichever background it is standing on: the accent when the switch is
        // on, the muted tone when it is off. A fixed tone disappeared into the accent
        // on a light palette.
        color: root.checked ? (root.hovered ? Services.Colors.accentText : Services.Colors.accentBody)
                            : (root.hovered ? Services.Colors.snow : Services.Colors.mist)
        Behavior on height { Anim { speed: Services.Sizes.msStandard } }
        Behavior on color { ColorAnim { speed: Services.Sizes.msMicro } }
    }
}
