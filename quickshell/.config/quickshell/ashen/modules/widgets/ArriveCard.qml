import QtQuick

import "root:/services" as Services

// The card for a panel with no pill to grow out of: it appears where it lives
// and unfolds from its centre. Same container contract as DropCard, so a panel
// can be handed either one. Timing lives in PanelArrive.
Item {
    id: root
    anchors.fill: parent

    property bool shown: false
    property real openW: 400
    property real openH: 300
    property real cardRadius: Services.Sizes.panelR
    // Pixels below its resting place to come up from.
    property int rise: 0
    // Which part of the screen it unfolds on when nobody names a position:
    // "center", "left", "right", "top" or "bottom". A panel with no pill has
    // no chip to line up with, so it takes a side of its own.
    property string restSide: "center"
    property real openXOverride: NaN
    property real openYOverride: NaN
    // Ignored here; a panel wired for both arrivals sets them either way.
    property string pillGlyph: ""
    property string pillLabel: ""
    // Where its capsule is. Nothing flies out of it here, but a panel that HAS
    // one still opens where it would have dropped.
    property real pillCX: 0
    property real pillCY: 0
    property Item glyphTarget: null
    property Item labelTarget: null
    property bool pillActive: false

    // A panel that HAS a capsule opens where it would have dropped: choosing
    // "window" changes how it arrives, never where. Only a panel with no
    // capsule at all falls back to its resting side.
    property bool fromPill: false
    // The edge the pill's bar stands on.
    readonly property string pillEdge: Services.Sizes.edgeAt(root.pillCX, root.pillCY, width, height)
    readonly property real openX: !isNaN(openXOverride) ? openXOverride
        : root.fromPill ? Services.Sizes.panelX(width, root.openW, root.pillCX, root.pillEdge)
        : root.restSide === "left" ? Services.Sizes.marginLeft
        : root.restSide === "right" ? width - root.openW - Services.Sizes.marginRight
        : (width - root.openW) / 2
    readonly property real openY: !isNaN(openYOverride) ? openYOverride
        : root.fromPill ? Services.Sizes.panelY(height, root.openH, root.pillCY, root.pillEdge)
        : root.restSide === "top" ? Services.Sizes.marginTop
        : root.restSide === "bottom" ? height - root.openH - Services.Sizes.marginBottom
        : (height - root.openH) / 2

    // Nothing flies, so the panel never hides its own pieces.
    readonly property bool morphing: false
    readonly property bool morphingGlyph: false
    readonly property bool morphingLabel: false

    readonly property alias contentAmt: arrive.contentAmt
    // Nothing travels here, so shared pieces are at their panel place already.
    readonly property real morph: 1
    readonly property alias arrive: arrive
    // Pieces of the body can come in one after another instead of all at once.
    function stage(i) { return arrive.stage(i) }
    function riseOf(i) { return arrive.riseOf(i) }
    // True when the body fades its own pieces with stage(), not as one block.
    property bool staged: false
    readonly property int closeMs: arrive.closeMs
    readonly property int holdMs: arrive.holdMs

    property color cardColor: Services.Colors.surfacePanel
    // No plate, no box to unfold: the unroll's clip was the only thing on
    // screen and cut straight through the wallpaper carousel. Such a panel
    // stays at its open rect and its own pieces carry the arrival.
    readonly property bool plateless: root.cardColor.a === 0

    default property alias content: body.data

    PanelArrive {
        id: arrive
        shown: root.shown
        waitForBox: !root.plateless
        rise: root.rise
    }

    Rectangle {
        id: card
        x: root.plateless ? root.openX : arrive.boxX(root.openX, root.openW)
        y: root.plateless ? root.openY : arrive.boxY(root.openY, root.openH)
        width: root.plateless ? root.openW : arrive.boxW(root.openW)
        height: root.plateless ? root.openH : arrive.boxH(root.openH)
        radius: root.cardRadius
        // "transparent" for a panel whose content is the surface -- the
        // wallpaper carousel is its own cards and wants no plate behind them.
        color: root.cardColor
            // No card, no edge: a transparent card would leave only a frame.
            border.width: root.cardColor.a > 0 ? Services.Colors.panelEdgeW : 0
            border.color: Services.Colors.panelEdgeColor
        clip: !root.plateless
        opacity: arrive.fade
        transform: Translate { y: arrive.offY }

        // Clicks inside must not reach the dismiss layer behind the panel.
        MouseArea { anchors.fill: parent; onClicked: {} }

        // Laid out at the open size from the first frame, so nothing reflows
        // while the box unfolds.
        Item {
            id: body
            width: root.openW
            height: root.openH
            // Centred while the box unfolds around its middle; pinned to the
            // top while it unrolls, or the contents would slide as it opens.
            x: root.plateless ? 0 : arrive.plain ? arrive.innerX(root.openW) : (parent.width - width) / 2
            y: root.plateless ? 0 : arrive.plain ? arrive.innerY(root.openH) : (parent.height - height) / 2
            // A staged body fades piece by piece (stage), so the box lets go.
            opacity: root.staged ? 1 : arrive.contentAmt
            visible: arrive.contentAmt > 0.01
        }
    }
}
