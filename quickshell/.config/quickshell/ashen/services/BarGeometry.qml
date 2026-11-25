pragma Singleton
import Quickshell
import QtQuick

// Where the bar's pills and plates are and what they show, published by the pills themselves so the panel that grows out of one can start from its exact rect, colour and face.
Singleton {
    id: root

    property real volumePillCenterX: 400
    property real batteryPillCenterX: 520
    // Vertical twins, used when the bar sits on a side edge
    property real volumePillCenterY: 60
    property real batteryPillCenterY: 60
    property real timerPillCenterX: 960
    property real timerPillCenterY: 60
    property real timerPillW: 44
    property real timerPillH: 32
    property real usagePillCenterX: 960
    property real usagePillCenterY: 60
    property real mediaPillCenterY: 60
    property real networkPillCenterY: 60
    property real bluetoothPillCenterY: 60
    property real usbPillCenterY: 60
    property real clockPillCenterX: 960
    property real clockPillCenterY: 60
    property real notificationPillCenterX: 80
    property real notificationPillCenterY: 0
    property real notificationPillW: 44
    property real notificationPillH: 44

    property real mediaPillCenterX: 200
    // Media pill footprint, published by the pill itself: MediaPanel morphs out
    // of this exact rect instead of just scaling from its centre point.
    property real mediaPillW: 200
    property real mediaPillH: 44

    // Same story for the clock pill: the calendar panel morphs out of it
    property real clockPillW: 200
    property real clockPillH: 44

    // True from the frame the morph actually starts drawing (a layer surface is
    // mapped a few frames after the flag flips) until it is home again. The
    // pill hides off this, not off mediaVisible, so the handover has no gap.
    property bool mediaMorphing: false

    // Where the bar's plates stand on screen, so a panel growing out of a pill
    // can wear the colour of what it came out of. key -> rect.
    property var barPlates: ({})
    // The plate under a point, or null: a pill in the pills style carries its own.
    function plateAt(cx, cy) {
        for (const k in root.barPlates) {
            const r = root.barPlates[k]
            if (r.width > 0 && cx >= r.x && cx <= r.x + r.width && cy >= r.y && cy <= r.y + r.height) return r
        }
        return null
    }
    // What a panel growing out of the pill at (cx, cy) wears, so it reads as
    // the bar stretching rather than a card laid over it.
    function joinColorAt(cx, cy) {
        return root.plateAt(cx, cy) !== null
            ? (Prefs.barOutline ? Colors.surfaceGlass : Colors.surfaceBar)
            : Colors.surfacePill
    }
    // The bar's outer edge on `side` where a pill stands: the plate's when it
    // has one -- a pill shorter than its plate would leave the panel a step
    // inside the plate -- else the pill's own.
    function outerEdgeAt(side, cx, cy, w, h) {
        const r = root.plateAt(cx, cy)
        if (side === "top") return r !== null ? r.y : cy - h / 2
        if (side === "bottom") return r !== null ? r.y + r.height : cy + h / 2
        if (side === "left") return r !== null ? r.x : cx - w / 2
        return r !== null ? r.x + r.width : cx + w / 2
    }
    function setPlate(key, r) {
        const was = root.barPlates[key]
        if (was && was.x === r.x && was.y === r.y && was.width === r.width && was.height === r.height) return
        const next = Object.assign({}, root.barPlates)
        next[key] = r
        root.barPlates = next
    }
    property bool clockMorphing: false

    // ── Workspace hover preview ─────────────────────────────────────────
    // Only one chip can be previewed at a time, so one set of fields covers
    // every workspace instead of a pair per chip. 0 = nothing showing.
    property int wsPreviewId: 0
    property string wsPreviewLabel: ""
    property real wsPreviewX: 0
    property real wsPreviewY: 0
    property real wsPreviewW: 32
    property real wsPreviewH: 32
    property bool wsPreviewMorphing: false

    // What the chip looked like when the preview was asked for: the card is
    // born in it and fades into the panel, instead of a dark square over it.
    property color wsPreviewColor: "transparent"
    function setWsPreview(id, label, x, y, w, h, color) {
        root.wsPreviewColor = color !== undefined ? color : "transparent"
        root.wsPreviewLabel = label
        root.wsPreviewX = x
        root.wsPreviewY = y
        root.wsPreviewW = w
        root.wsPreviewH = h
        root.wsPreviewId = id
    }

    property real volumePillW: 44
    property real volumePillH: 32
    property real batteryPillW: 44
    property real batteryPillH: 32
    property real usagePillW: 44
    property real usagePillH: 32
    property real usbPillW: 44
    // The system readout: the processes panel grows out of it.
    property real sysPillW: 44
    property real sysPillH: 32
    property real sysPillCenterX: 0
    property real sysPillCenterY: 0
    property real usbPillH: 32
    property real networkPillW: 44
    property real networkPillH: 32
    property real bluetoothPillW: 44
    property real bluetoothPillH: 32
    property real networkPillCenterX: 700

    property real powerPillCenterX: 1800
    property real powerPillCenterY: 28
    property real powerPillW: 44
    property real powerPillH: 44
    property real bluetoothPillCenterX: 760

    property real usbPillCenterX: 500

    // Written by PillCenter reporters in the bar
    // What each chip is showing right now, so the panel falling out of it can
    // wear the same face for the first few frames of the drop. Replaced whole
    // rather than mutated: a map edited in place emits no change signal.
    property var pillFaces: ({})
    function setPillFace(key, glyph, label) {
        const f = pillFaces[key]
        if (f && f.glyph === glyph && f.label === label)
            return
        const next = Object.assign({}, pillFaces)
        next[key] = { glyph: glyph, label: label }
        root.pillFaces = next
    }
    function pillGlyph(key) { const f = pillFaces[key]; return f ? f.glyph : "" }
    function pillLabel(key) { const f = pillFaces[key]; return f ? f.label : "" }

    function setPillSize(key, w, h) {
        if (key === "network")        { root.networkPillW = w;   root.networkPillH = h }
        else if (key === "bluetooth") { root.bluetoothPillW = w; root.bluetoothPillH = h }
        else if (key === "media")     { root.mediaPillW = w;     root.mediaPillH = h }
        else if (key === "clock")     { root.clockPillW = w;     root.clockPillH = h }
        else if (key === "volume")     { root.volumePillW = w;     root.volumePillH = h }
        else if (key === "battery")    { root.batteryPillW = w;    root.batteryPillH = h }
        else if (key === "timer")      { root.timerPillW = w;      root.timerPillH = h }
        else if (key === "usage")      { root.usagePillW = w;      root.usagePillH = h }
        else if (key === "usb")        { root.usbPillW = w;        root.usbPillH = h }
        else if (key === "power")      { root.powerPillW = w;      root.powerPillH = h }
        else if (key === "sys")        { root.sysPillW = w;        root.sysPillH = h }
        else if (key === "notification") { root.notificationPillW = w; root.notificationPillH = h }
    }


    // Where a tool's chip is: an edge name while it lives on the utility pill,
    // "" once it has been moved onto the bar.

    function setPillCenter(key, x, y) {
        if (key === "volume")            { root.volumePillCenterX = x;        root.volumePillCenterY = y }
        else if (key === "battery")      { root.batteryPillCenterX = x;       root.batteryPillCenterY = y }
        else if (key === "timer")        { root.timerPillCenterX = x;         root.timerPillCenterY = y }
        else if (key === "usage")        { root.usagePillCenterX = x;         root.usagePillCenterY = y }
        else if (key === "media")        { root.mediaPillCenterX = x;         root.mediaPillCenterY = y }
        else if (key === "network")      { root.networkPillCenterX = x;       root.networkPillCenterY = y }
        else if (key === "bluetooth")    { root.bluetoothPillCenterX = x;     root.bluetoothPillCenterY = y }
        else if (key === "usb")          { root.usbPillCenterX = x;           root.usbPillCenterY = y }
        else if (key === "clock")        { root.clockPillCenterX = x;         root.clockPillCenterY = y }
        else if (key === "notification") { root.notificationPillCenterX = x;  root.notificationPillCenterY = y }
        else if (key === "power")        { root.powerPillCenterX = x;         root.powerPillCenterY = y }
        else if (key === "sys")          { root.sysPillCenterX = x;           root.sysPillCenterY = y }
    }
}
