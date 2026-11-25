import QtQuick

import "root:/services" as Services
import "root:/modules/ui" as UI

// The entrance and exit of a bar pill that only claims a slot while something
// is happening (recording, microphone, camera). Used as its `transform`:
//
//     transform: PillPresence { id: presence; pillId: "recording"; active: root.active
//                               origin.x: root.width / 2; origin.y: root.height / 2 }
//
// Parked pills stand in the bar hidden, so one arriving never rebuilds the
// section; the slot opens at once and the neighbours slide with the bar's own
// `move` transition. The pill itself grows out of its centre on a UNIFORM
// scale: a glyph squeezed along one axis only, which is what growing along the
// bar did, looks broken for as long as the entrance lasts.
Scale {
    id: root

    property string pillId: ""
    // Something is happening right now.
    property bool active: false

    // Keeps its slot when nothing is happening: true for a pill the user put on
    // the bar, false for one that is parked off it (or that only exists while
    // there is something to show, like the tray).
    property bool standing: Services.BarLayout.barSectionOf(root.pillId) !== ""
    readonly property bool parked: !root.standing
    readonly property bool shown: root.standing || root.active

    // 0 = away, 1 = present. Drives opacity as well as the scale.
    property real amt: root.shown ? 1 : 0
    Behavior on amt { UI.Anim { speed: Services.Sizes.msPronounced } }

    // Keeps its slot while it folds away.
    readonly property bool wanted: root.shown || root.amt > 0.001
    // Still folding away after the thing stopped: the pill keeps the shape it had.
    readonly property bool leaving: root.parked && !root.shown && root.amt > 0.001

    readonly property real grow: 0.5 + 0.5 * root.amt
    xScale: root.grow
    yScale: root.grow
}
