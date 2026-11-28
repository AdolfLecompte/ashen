import QtQuick
import QtQuick.Effects

import "root:/modules/widgets" as Widgets
import "root:/services" as Services
import "root:/modules/ui" as UI

// A widget sitting on the wallpaper. Holds the plate, the dragging and the
// clamping; what it says is the content its caller puts inside.
Item {
    id: root

    required property string wid
    // The screen box the widget has to stay inside.
    property real fieldW: 0
    property real fieldH: 0
    // False when the desktop is behind a fullscreen window: anything that
    // paints on a clock -- a canvas, a poll -- has to stop, because nobody is
    // looking at it.
    property bool live: true
    default property alias content: body.data

    // The lock screen builds its columns out of these same widgets: there it
    // chooses the shape, lays them out itself, and there is nothing to drag
    // them onto. Unmanaged means no record is read or written -- no position,
    // no arranging, no outline.
    property bool managed: true
    property string styleOverride: ""
    property string skinOverride: ""
    property string faceOverride: ""

    readonly property bool editing: root.managed && Services.Desktop.editMode
    readonly property var entry: Services.Desktop.entry(root.wid)
    // The shape this widget is wearing, and -- where it has a second axis --
    // how it draws. Every widget picks its face off these and nothing else.
    readonly property string style: root.styleOverride !== "" ? root.styleOverride : root.entry.style
    readonly property string skin: root.skinOverride !== "" ? root.skinOverride : root.entry.skin
    // The typeface, for the widgets that write text in a choice of them.
    readonly property string face: root.faceOverride !== "" ? root.faceOverride : root.entry.face
    readonly property bool bare: root.managed && root.entry.bare

    // Where the record says it goes, kept on screen and off the bar. Dragging
    // writes straight to x/y (that is what drag does), so the binding is
    // restored by hand when the hand lets go.
    //
    // Off the bar: a layout arranged under a top bar keeps its pixels, and
    // moving the bar to a side put it straight on top of whatever stood along
    // that edge -- the media card and the visualiser showed through between
    // the pills. The record is left alone; only where it is DRAWN steps clear
    // of the bar's band, so putting the bar back puts the widget back too.
    // Only on the desktop: the lock screen places its own and has no bar.
    readonly property string barEdge: root.managed ? Services.Sizes.applied : ""
    readonly property real band: Services.Sizes.panelTop
    function onBar(e) { return root.barEdge === e }
    // A widget can be pulled to a size of its own: `zoom` scales the whole box,
    // and `fit` shrinks them all a little on a screen shorter than 1080, where
    // the same pixels simply read bigger. A picture keeps its own frame instead.
    property bool scalable: root.managed && !root.resizable
    readonly property real fit: root.scalable && root.fieldH > 0 ? Math.max(0.7, Math.min(1, root.fieldH / 1080)) : 1
    readonly property real zoom: root.scalable ? (root.entry.size > 0 ? root.entry.size : 1) * root.fit : 1
    // What it occupies on screen, which is what limits, magnet and grips measure.
    readonly property real vw: width * root.zoom
    readonly property real vh: height * root.zoom
    readonly property real minX: root.onBar("left") ? root.band : 0
    readonly property real minY: root.onBar("top") ? root.band : 0
    readonly property real maxX: root.fieldW - (root.onBar("right") ? root.band : 0) - vw
    readonly property real maxY: root.fieldH - (root.onBar("bottom") ? root.band : 0) - vh
    readonly property real targetX: Math.max(root.minX, Math.min(root.entry.x, Math.max(root.minX, root.maxX)))
    readonly property real targetY: Math.max(root.minY, Math.min(root.entry.y, Math.max(root.minY, root.maxY)))
    x: root.targetX
    y: root.targetY

    // The LEAST the plate leaves around its content -- the rest is whatever
    // the grid adds below. A picture wants none: there the widget IS the
    // picture, and a rim of plate around it reads as a mount.
    property real padH: 24
    property real padV: 20

    // Every plate lands on the same 48 grid the guides and the magnet already
    // use, so two widgets side by side line up whatever they are showing.
    // Widths of 126 and 728 next to each other never can. Off for the picture:
    // there the plate IS the image and growing it would letterbox it.
    property bool onGrid: true
    function toGrid(v) {
        const step = Services.Desktop.gridStep
        return root.onGrid ? Math.ceil(v / step) * step : v
    }

    // Where the plate is going. It eases there in one motion -- a fold opening
    // or a new shape -- and keeps its content placed by the end size so it
    // does not slide while the plate catches up. Off where the plate must
    // follow the hand (a picture pulled by its corners).
    readonly property real targetW: root.toGrid(body.implicitWidth + root.padH)
    property bool easeSize: true
    // How much of the height is a fold the widget has opened (lyrics, more
    // notifications, the battery line), and the height it has without them:
    // the lock's columns stand on that, so a fold grows down and moves nothing.
    property real foldH: 0
    // Where the fold is going: its full height when open, 0 when shut. The
    // plate aims there ONCE per toggle. Aiming at the live height made the
    // grid step mid-fold, restart the ease and jump the content 24 px.
    property real foldTo: 0
    // The height without the fold, taken only while the fold is still. Mid
    // fold, foldH moves at once but the content's Column re-measures a frame
    // later, so the difference wobbled by ~6 px, the rest height crossed a
    // grid step and the lock's columns jumped 24 px up and down.
    property real restContentH: 0
    function settle() {
        if (root.foldH === root.foldTo)
            root.restContentH = body.implicitHeight - root.foldH
    }
    onFoldHChanged: root.settle()
    onFoldToChanged: root.settle()
    readonly property real restH: root.toGrid(root.restContentH + root.padV)
    readonly property real targetH: root.toGrid(root.restContentH + root.foldTo + root.padV)
    implicitWidth: root.targetW
    implicitHeight: root.targetH
    Behavior on implicitWidth {
        enabled: root.easeSize
        UI.Anim { speed: Services.Sizes.msPanel }
    }
    Behavior on implicitHeight {
        enabled: root.easeSize
        UI.Anim { speed: Services.Sizes.msPanel }
    }

    // Off while a widget owns the pointer for something else -- framing a
    // picture is done with the same button that would otherwise move it.
    property bool dragEnabled: true
    // Which button drags the box. A widget whose body already means something
    // else while arranging -- a picture being framed slides under the left
    // button -- hands the drag to another one rather than giving it up.
    property int dragButtons: Qt.LeftButton
    // Can this one be pulled to a size of its own? The corner grips are drawn
    // OUTSIDE the frame, by the slot, so they say so from here.
    property bool resizable: false
    // …and can what it shows be framed by hand? Same arrangement: the button
    // that turns it on sits outside the widget, with the grips.
    property bool croppable: false
    // While arranging, a press anywhere on a widget is a drag. Only a widget
    // whose body is itself arranged by hand (the picture's framing) keeps it.
    property bool bodyWhileEditing: false

    // Widgets with something to press say so: the wallpaper layer is deaf by
    // default (a click on the desktop has to reach the desktop), so it cuts a
    // hole for exactly these boxes and no others.
    property bool wantsInput: false
    // Set by its slot: which screen this copy is drawn on.
    property string hostKey: ""
    // Set by its slot: whether this copy is on the bare layer.
    property bool bareCopy: false

    // The magnet reads these when something is dropped, so they have to be
    // current -- including while a widget is being dragged past its neighbours.
    // Nothing off the lock screen belongs in the desktop's map: the magnet
    // would snap wallpaper widgets onto boxes that are not out there.
    // Every managed widget takes the pointer over its box: right-click opens its menu.
    function publish() {
        if (!root.managed) return
        Services.Desktop.setRect(root.wid, root.x, root.y, root.vw, root.vh)
        Services.Desktop.setInputRect(root.wid, root.x, root.y, root.vw, root.vh)
    }
    onXChanged: root.publish()
    onYChanged: root.publish()
    onWidthChanged: root.publish()
    onZoomChanged: root.publish()
    onHeightChanged: root.publish()
    Component.onCompleted: root.publish()
    // A widget that only moved to another screen keeps its boxes: the copy
    // there has already published them.
    Component.onDestruction: if (root.managed
                                 && (root.hostKey === "" || Services.Desktop.screenOf(root.wid) === root.hostKey)
                                 && Services.Desktop.onBareLayer(root.wid) === root.bareCopy) {
        Services.Desktop.dropRect(root.wid)
        Services.Desktop.dropInputRect(root.wid)
    }

    property real swapIn: 1
    // A widget that wants to look off (nothing playing) dims what it SHOWS
    // through this, never the plate behind it.
    property real contentDim: 1
    UI.Anim {
        id: swapAnim
        target: root; property: "swapIn"
        from: 0; to: 1
        speed: Services.Sizes.msPanel
        curve: Services.Sizes.easeOut
    }
    onStyleChanged: swapAnim.restart()
    onSkinChanged: swapAnim.restart()

    Rectangle {
        id: plate
        anchors.fill: parent
        radius: Services.Sizes.panelR
        color: root.bare ? "transparent"
             : Services.Prefs.widgetOutline ? Services.Colors.surfaceGlass
                                            : Services.Colors.surfacePill
        Behavior on color { UI.ColorAnim { speed: Services.Sizes.msMicro } }
        // Two reasons for a border, and arranging wins: while you are dragging
        // boxes around, the accent edge says which ones are grabbable. The rest
        // of the time it is the widget outline, or nothing.
        border.color: root.editing ? Services.Colors.ghost
                    : Services.Prefs.widgetOutline && !root.bare ? Services.Colors.fillOutline
                    : "transparent"
        border.width: root.editing ? 2
                    : Services.Prefs.widgetOutline && !root.bare ? Services.Sizes.outlineW : 0
        Behavior on border.width { UI.Anim { speed: Services.Sizes.msMicro } }
    }

    // Hover is the box growing, never a fill; only when there is something to
    // grab. Content brightening is each widget's own business.
    transformOrigin: Item.TopLeft
    scale: root.zoom * (root.editing ? Services.Sizes.hoverScaleFor(width, drag_.containsMouse, drag_.pressed) : 1)
    Behavior on scale { UI.Anim { speed: Services.Sizes.pillHoverMs } }

    Item {
        id: body
        anchors.centerIn: root.easeSize ? undefined : parent
        // The lock forces a width of its own (unmanaged), so it centres on that.
        x: root.easeSize ? ((root.managed ? root.targetW : root.width) - body.width) / 2 : 0
        // Centred on the content's END height, eased with the plate: both
        // move once, together.
        y: root.easeSize ? (root.targetH - root.restContentH - root.foldTo) / 2 : 0
        Behavior on y {
            enabled: root.easeSize
            UI.Anim { speed: Services.Sizes.msPanel }
        }
        // Above the drag area below, which is declared later and would
        // otherwise swallow every press meant for something INSIDE the widget
        // while arranging -- which is exactly when a picture's corners are
        // there to be pulled. Items that are not MouseAreas do not take events,
        // so dragging the widget by its plate still works.
        z: 1
        // A new shape fades in rather than replacing the old one in one frame.
        opacity: root.swapIn * root.contentDim
        // Bare, the wallpaper is the background: a soft shadow keeps text
        // and glyphs readable on a bright one. Only bare widgets pay for it.
        layer.enabled: root.bare
        // Drawn at the size it ends up on screen, or the zoom stretches a small
        // texture and every letter goes soft.
        layer.textureSize: Qt.size(Math.max(1, Math.ceil(body.width * root.zoom)),
                                   Math.max(1, Math.ceil(body.height * root.zoom)))
        layer.smooth: true
        layer.effect: MultiEffect {
            shadowEnabled: true
            shadowColor: "black"
            shadowOpacity: 0.85
            shadowBlur: 0.45
            blurMax: 12
            shadowVerticalOffset: 1
        }
        // Controls inside (a calendar's day cells, media buttons) took the
        // press and the widget could only be grabbed by its rim.
        enabled: !root.editing || root.bodyWhileEditing
        // Measured from the FIRST child -- what the widget draws -- and never
        // from childrenRect. Anything else in here (an overlay filling the box)
        // is sized BY the box, so measuring the box by it is a loop: shrink the
        // picture and the plate keeps the size the overlay is still holding.
        readonly property Item shape: body.children.length > 0 ? body.children[0] : null
        implicitWidth: body.shape ? body.shape.width : 0
        implicitHeight: body.shape ? body.shape.height : 0
        width: implicitWidth
        height: implicitHeight
        onImplicitHeightChanged: root.settle()
    }

    // Right button only: left clicks fall through to the widget's own controls.
    // Only while arranging: outside edit mode the right button belongs to the
    // desktop's own short menu, and a widget's shapes are not one click away.
    MouseArea {
        anchors.fill: parent
        z: 2
        acceptedButtons: Qt.RightButton
        enabled: root.managed && root.editing
        onClicked: Services.Desktop.menuFor = Services.Desktop.menuFor === root.wid ? "" : root.wid
    }

    MouseArea {
        id: drag_
        anchors.fill: parent
        acceptedButtons: root.dragButtons
        enabled: root.editing && root.dragEnabled
        hoverEnabled: root.editing && root.dragEnabled
        cursorShape: root.editing && root.dragEnabled
            ? (pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor)
            : Qt.ArrowCursor
        drag.target: root.editing && root.dragEnabled ? root : undefined
        // The same limits the widget is drawn within, or it jumps on release.
        drag.minimumX: root.minX
        drag.minimumY: root.minY
        drag.maximumX: Math.max(root.minX, root.maxX)
        drag.maximumY: Math.max(root.minY, root.maxY)
        onReleased: {
            // The service decides where it actually lands: free hand, or on
            // the grid.
            Services.Desktop.place(root.wid, root.x, root.y,
                { minX: root.minX, minY: root.minY, maxX: root.maxX, maxY: root.maxY })
            // Dragging destroyed the binding above; without this the widget
            // stops following its record and a profile could not move it.
            root.x = Qt.binding(() => root.targetX)
            root.y = Qt.binding(() => root.targetY)
        }
    }
}
