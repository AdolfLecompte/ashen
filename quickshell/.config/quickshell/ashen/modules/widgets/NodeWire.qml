import QtQuick
import QtQuick.Shapes

import "root:/services" as Services
import "root:/modules/ui" as UI

// One shape for every line on the node graph: out of the middle, rounded corner,
// vertical run, corner, arrive at the near side. Never a diagonal.
Shape {
    id: w

    // Where it leaves from, and how far out along the bearing to start.
    // A distance rather than a box, because the middle is a circle for most
    // of its life and a circle's edge is the same in every direction.
    property real fromX: 0
    property real fromY: 0
    property real fromTrim: 0
    // Where it arrives, as centre and half-size: the run comes in at the
    // node's near side, which needs the box, not a radius. On a 150×48 pill
    // a radius stops the line a third of the way inside it.
    property real toX: 0
    property real toY: 0
    property real toHW: 60
    property real toHH: 24
    // Nodes are translucent, so a line that stops under one shows through
    // as a stray dash. It stops short — close enough to read as attached.
    property real gap: 5

    property bool lit: false
    // A line to something already agreed can close up into a solid when you
    // point at it. One to a stranger cannot: nothing has been agreed yet,
    // and a solid line would say it had been. It thickens and brightens
    // instead, and stays dashed.
    property bool solidWhenLit: true

    anchors.fill: parent
    preferredRendererType: Shape.CurveRenderer
    z: 0

    readonly property real dx: toX - fromX
    readonly property real dy: toY - fromY
    readonly property real len: Math.max(1, Math.hypot(dx, dy))
    readonly property real x0: fromX + dx / len * fromTrim
    readonly property real y0: fromY + dy / len * fromTrim
    // Straight above or below the middle: there is no near side to speak
    // of, so the run drops into the top or bottom edge instead of setting
    // off sideways and doubling back. Both corners collapse to nothing on
    // their own, so this needs no case of its own further down.
    readonly property bool vertical: Math.abs(dx) < toHW
    readonly property real x1: vertical ? toX : toX - (dx > 0 ? 1 : -1) * (toHW + gap)
    readonly property real y1: vertical ? toY - (dy > 0 ? 1 : -1) * (toHH + gap) : toY
    // Turns halfway between the two, not up against the node, so the elbow
    // reads as a corner rather than a nick in the line.
    readonly property real turnX: vertical ? x1 : x0 + (x1 - x0) * 0.5
    readonly property real r: Math.min(10, Math.abs(turnX - x0), Math.abs(y1 - y0) / 2)
    readonly property real sx: turnX >= x0 ? 1 : -1
    readonly property real sy: y1 >= y0 ? 1 : -1

    // Bare card between the two ends. Callers whose ends move fade the
    // line out on this rather than draw it inside a node.
    // Measured against the side the run actually arrives at: taking the
    // larger half-size charged a 150-wide node's WIDTH against a drop that
    // only has to clear its 48 of height, so the wire to the top and bottom
    // slots was always declared not to fit and never drew.
    readonly property real clearance: len - fromTrim - (vertical ? toHH : toHW)

    ShapePath {
        strokeColor: w.lit ? Services.Colors.ghost : Services.Colors.ghostAlpha(0.4)
        strokeWidth: w.lit ? 3.5 : 2.5
        fillColor: "transparent"
        capStyle: ShapePath.RoundCap
        joinStyle: ShapePath.RoundJoin
        // Canvas cannot do this at all — Context2D has no setLineDash —
        // which is why the whole graph is Shapes rather than the Canvas
        // everything else in Ashen draws with.
        strokeStyle: (w.lit && w.solidWhenLit) ? ShapePath.SolidLine : ShapePath.DashLine
        // Dash lengths are multiples of the stroke width, so a thicker line
        // needs a shorter pattern or the dashes turn into bars.
        dashPattern: [2, 2.4]

        Behavior on strokeWidth { UI.Anim { speed: Services.Sizes.msMicro } }
        Behavior on strokeColor { UI.ColorAnim { speed: Services.Sizes.msMicro } }

        startX: w.x0
        startY: w.y0
        PathLine { x: w.turnX - w.sx * w.r; y: w.y0 }
        PathQuad {
            controlX: w.turnX; controlY: w.y0
            x: w.turnX; y: w.y0 + w.sy * w.r
        }
        PathLine { x: w.turnX; y: w.y1 - w.sy * w.r }
        PathQuad {
            controlX: w.turnX; controlY: w.y1
            x: w.turnX + (w.x1 >= w.turnX ? 1 : -1) * w.r; y: w.y1
        }
        PathLine { x: w.x1; y: w.y1 }
    }
}
