import QtQuick
import QtQuick.Shapes

import "root:/services" as Services
import "root:/modules/ui" as UI

// One arch for the whole turn of the day: sunrise on the left foot, the next
// sunrise on the right. The dot walks it as the sun until sunset, where it turns
// into a crescent moon and goes on to the right foot; the part already
// travelled is lit.
//
// Fed the sun's two times as minutes past midnight (Weather's numbers, never its
// printed strings, which follow the language).
Item {
    id: root

    property int riseMin: -1
    property int setMin: -1
    // Minutes past midnight now.
    property real nowMin: 0
    property real stroke: 2

    readonly property bool known: riseMin >= 0 && setMin > riseMin
    readonly property bool daytime: known && nowMin >= riseMin && nowMin < setMin
    // 0 at sunrise, 1 at the next sunrise; the sun is out for the first part.
    readonly property real t: !known ? 0
        : Math.max(0, Math.min(1, (nowMin >= riseMin ? nowMin - riseMin : nowMin + 1440 - riseMin) / 1440))

    // The arch is the top half of an ellipse whose feet sit on the item's floor.
    readonly property real rx: (width - stroke * 2) / 2
    readonly property real ry: height - stroke * 2 - dot.height / 2
    readonly property real cx: width / 2
    readonly property real cy: height - stroke

    // The arch is cut where the dot stands: the moon is a crescent, and a line
    // running through its bitten-out half showed the track behind it. The gap is
    // the dot's reach along the arch, turned into degrees by how fast the arch
    // moves there (slow across the top, quick on the steep feet).
    readonly property real gapDeg: {
        const th = Math.PI * root.t
        const speed = Math.sqrt(Math.pow(root.rx * Math.sin(th), 2) + Math.pow(root.ry * Math.cos(th), 2))
        return Math.min(40, (9 / Math.max(1, speed)) * 180 / Math.PI)
    }
    readonly property real behindSweep: Math.max(0, 180 * root.t - root.gapDeg)
    readonly property real aheadStart: 180 + 180 * root.t + root.gapDeg
    readonly property real aheadSweep: Math.max(0, 360 - root.aheadStart)

    visible: known
    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer

        // The way still to go, faint: from the dot to the far foot.
        ShapePath {
            strokeColor: Services.Colors.fillLine
            strokeWidth: root.stroke
            fillColor: "transparent"
            capStyle: ShapePath.RoundCap
            PathAngleArc {
                centerX: root.cx; centerY: root.cy
                radiusX: root.rx; radiusY: root.ry
                startAngle: root.aheadStart
                sweepAngle: root.aheadSweep
            }
        }
        // The part the sun has already crossed, up to the dot.
        ShapePath {
            strokeColor: Services.Colors.ghost
            strokeWidth: root.stroke
            fillColor: "transparent"
            capStyle: ShapePath.RoundCap
            PathAngleArc {
                centerX: root.cx; centerY: root.cy
                radiusX: root.rx; radiusY: root.ry
                startAngle: 180
                sweepAngle: root.behindSweep
            }
        }
    }

    Item {
        id: dot
        width: 9
        height: 9
        x: root.cx - root.rx * Math.cos(Math.PI * root.t) - width / 2
        y: root.cy - root.ry * Math.sin(Math.PI * root.t) - height / 2

        // The sun: a plain disc.
        Rectangle {
            anchors.fill: parent
            radius: width / 2
            antialiasing: true
            color: Services.Colors.snow
            opacity: root.daytime ? 1 : 0
            Behavior on opacity { UI.Anim { speed: 300 } }
        }
        // The moon: a full disc with a smaller one bitten out of its right side
        // (centres 3.3 apart, radii 6 and 4.8), so it is a fat crescent whose
        // horns point right. The horns are where the two circles cross.
        Shape {
            anchors.centerIn: parent
            width: 12; height: 12
            rotation: -20
            opacity: root.daytime ? 0 : 1
            preferredRendererType: Shape.CurveRenderer
            Behavior on opacity { UI.Anim { speed: 300 } }
            ShapePath {
                strokeWidth: 0
                fillColor: Services.Colors.snow
                startX: 9.61; startY: 1.21
                PathArc { x: 9.61; y: 10.79; radiusX: 6; radiusY: 6; useLargeArc: true; direction: PathArc.Counterclockwise }
                PathArc { x: 9.61; y: 1.21; radiusX: 4.8; radiusY: 4.8; useLargeArc: true; direction: PathArc.Clockwise }
            }
        }
    }
}
