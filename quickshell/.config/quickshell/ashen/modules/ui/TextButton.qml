import QtQuick

import "root:/services" as Services
import "root:/modules/widgets" as Widgets

// The button with a word in it: the end of a card, where something actually
// happens. Wide enough to read as that rather than a chip stuck to the corner.
// The BOX does not move: in a card full of rows, a button that swells shoves the
// row's rhythm around. The word grows and brightens instead.
Control {
    id: root

    property string label: ""
    property bool accent: false

    signal activated()

    readonly property bool warm: root.hovered

    grows: false
    implicitWidth: Math.max(112, word.implicitWidth + 40)
    implicitHeight: 34
    onClicked: root.activated()

    Surface {
        anchors.fill: parent
        color: root.accent ? Services.Colors.ghost : Services.Colors.fillRest
        gradient: Services.Prefs.useGradients && root.accent ? Services.Colors.accentGradient : null
        Behavior on color { Widgets.ColorAnim { speed: Services.Sizes.msMicro } }
    }

    Label {
        id: word
        anchors.centerIn: parent
        text: root.label
        color: root.accent ? Services.Colors.accentText
             : root.warm ? Services.Colors.snow : Services.Colors.surfaceText
        font.bold: true
        // A transform, so the row never remeasures and nothing beside it shifts.
        scale: Services.Sizes.hoverScale(root.warm, root.pressed)
        Behavior on scale { Widgets.Anim { speed: Services.Sizes.pillHoverMs } }
        Behavior on color { Widgets.ColorAnim { speed: Services.Sizes.msMicro } }
    }
}
