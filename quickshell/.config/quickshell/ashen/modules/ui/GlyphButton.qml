import QtQuick

import "root:/services" as Services
import "root:/modules/widgets" as Widgets

// The small square button with a glyph in it: close, dismiss, step, play, skip.
// Always a filled plate, never transparent-until-touched -- a control you have to
// hunt for reads as decoration. Hover does not touch the plate: the button grows
// (Control) and its glyph brightens. `active` is on / held / selected and takes the
// accent. IconButton and CtlChip are this with a few properties set.
Control {
    id: root

    property string glyph: ""
    // 24, 28 or 32. Nothing else -- if a layout needs another number, the layout is
    // wrong, not the button.
    property real size: 28
    property real glyphSize: root.size <= 24 ? 14 : (root.size <= 28 ? 16 : 18)
    property bool active: false
    // There but not usable: dimmed, and it does not react.
    property bool available: true
    // Its name, shown after a rest; empty for none.
    property string tip: ""
    // Laid out but not operated: the media morph parks an invisible copy in the
    // card's layout to reserve the slot, and that copy must not react to anything.
    property bool inert: false
    // On an outlined or solid bar a chip cannot fill: it becomes an edge, and "on"
    // is the glyph taking the accent.
    property bool edgeOnRings: false
    // 0: the shared corner of the shell. Else a share of the size (0.25 = the bar's chips).
    property real cornerRatio: 0

    signal activated()

    // Lit means ON, not "the pointer is here".
    readonly property bool lit: root.available && !root.inert && root.active
    readonly property bool rings: root.edgeOnRings && Services.Pills.rings

    live: root.available && !root.inert
    width: root.size
    height: root.size
    onClicked: root.activated()
    onPressedAt: mouse => ripple.burst(mouse.x, mouse.y)

    Surface {
        id: plate
        anchors.fill: parent
        radius: root.cornerRatio > 0 ? root.size * root.cornerRatio : Services.Sizes.innerR
        color: root.rings ? "transparent"
             : !root.available ? Services.Colors.fillDisabled
             : root.lit ? Services.Colors.ghost
             : Services.Colors.fillRest
        border.width: root.rings ? Services.Sizes.outlineW : 0
        border.color: !root.available ? Services.Colors.fillDisabled
                    : root.lit ? Services.Colors.ghost : Services.Colors.fillOutline
        gradient: (Services.Prefs.useGradients && !root.rings && root.lit)
                  ? Services.Colors.accentGradient : null
        Behavior on color { Widgets.ColorAnim { speed: Services.Sizes.msMicro } }
    }

    Text {
        textFormat: Text.PlainText
        anchors.centerIn: parent
        text: root.glyph
        // Lit, the glyph is whichever of black and white can be read on the accent:
        // matugen hands the shell whatever the wallpaper had in it, so "the accent
        // is light" is not something we get to assume.
        color: root.lit ? (root.rings ? Services.Colors.ghost : Services.Colors.accentText)
             : root.hovered ? Services.Colors.snow
             : (root.rings ? Services.Colors.mist : Services.Colors.ash)
        opacity: root.available ? 1.0 : 0.4
        font.family: "Material Symbols Rounded"
        font.pixelSize: root.glyphSize
        Behavior on color { Widgets.ColorAnim { speed: Services.Sizes.msMicro } }
    }

    // Built on the first press, not with every button on every page.
    Loader {
        id: ripple
        anchors.fill: parent
        active: false
        sourceComponent: Widgets.Ripple {
            radius: plate.radius
            tint: root.lit && !root.rings ? Services.Colors.accentText : Services.Colors.snow
        }
        function burst(x, y) { ripple.active = true; ripple.item.burst(x, y) }
    }

    // Only exists while the pointer is on the button.
    Loader {
        active: root.tip !== "" && root.hovered
        sourceComponent: Widgets.Tip { target: root; text: root.tip; show: true }
    }
}
