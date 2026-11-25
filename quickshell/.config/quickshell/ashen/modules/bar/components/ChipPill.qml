import Quickshell
import QtQuick

import "root:/modules/widgets" as Widgets
import "root:/services" as Services
import "root:/modules/ui" as UI

// A bar pill that is one SystemChip on its own plate: battery, volume, system,
// timer, usage, bluetooth, network. Every one of them used to spell out the
// plate, the fill language and the hover by hand; they now say only what they
// show. The chip inside is bare, so there is one plate and one fill.
Rectangle {
    id: root
    // The bar this pill stands on (Bar.qml hands it in).
    property var spec: Services.Sizes.first

    // Names the pill in Settings > Bar > Layout, and picks how it draws itself.
    property string pillKey: ""
    readonly property bool vertical: Services.Sizes.barVertical
    readonly property string content: Services.Pills.contentOf(root.pillKey)
    readonly property bool outlined: root.spec.outlined(root.pillKey)

    // What the chip shows. Handed straight through.
    property alias active: chip.active
    property alias open: chip.open
    property alias glyph: chip.glyph
    property alias label: chip.label
    property alias altGlyph: chip.altGlyph
    property alias altLabel: chip.altLabel
    property alias idleColor: chip.idleColor
    property alias idleSolid: chip.idleSolid
    property alias glyphTint: chip.glyphTint
    property alias maxLabelW: chip.maxLabelW
    signal activated()
    // For a pill that sizes itself around the chip.
    readonly property Item chipItem: chip

    // A name shows at once; a state word ("Searching", "Off") waits, so it does
    // not flash in before the name arrives and its unroll is seen. A pill sets
    // `statusWord` and shows `shownStatus`.
    property string statusWord: ""
    property string shownStatus: ""
    onStatusWordChanged: {
        if (root.statusWord === "") { statusDelay.stop(); root.shownStatus = "" }
        else statusDelay.restart()
    }
    Timer { id: statusDelay; interval: 1800; running: true; onTriggered: root.shownStatus = root.statusWord }

    // Icon-only is a SQUARE, the size of the notification pill beside it: a
    // glyph with a word's worth of padding on both sides reserved half a pill
    // of nothing, and a row of those reads as a row of gaps.
    width: (root.vertical || root.content === "icon") ? Services.Sizes.pillH : chip.width + 16
    height: root.vertical ? chip.height + 16 : Services.Sizes.pillH
    radius: Services.Sizes.pillR
    // One plate, drawn here. Same fill language as every other pill -- accent
    // while its panel is open, plate at rest.
    color: root.outlined ? Services.Colors.surfaceGlass
         : (chip.open && root.spec.fills && !Services.Pills.wearsFace) ? Services.Colors.ghost : root.spec.pillPlate
    gradient: (!root.outlined && Services.Prefs.useGradients && root.spec.fills && chip.open && !Services.Pills.wearsFace)
              ? Services.Colors.accentGradient : null
    border.width: root.outlined ? Services.Sizes.outlineW : 0
    border.color: chip.open ? Services.Colors.ghost : Services.Colors.fillOutline
    Behavior on color { UI.ColorAnim { speed: Services.Sizes.msEmphasis } }

    // The bar's one hover language, from Sizes. The chip does not scale: two
    // things growing at once doubles it.
    scale: Services.Sizes.hoverScale(chip.hovered, chip.pressed)
    Behavior on scale { UI.Anim { speed: Services.Sizes.pillHoverMs } }

    SystemChip {
        id: chip
        spec: root.spec
        anchors.centerIn: parent
        bare: true
        pillKey: root.pillKey
        onActivated: root.activated()
    }
}
