import QtQuick
import QtQuick.Window
import "root:/services" as Services
import "root:/modules/ui" as UI

// Collapsible output/input device selector, shared by the volume panel for the
// sink (speakers/headphones) and the source (microphone). The caller passes the
// device list, the active device's node name, and a label glyph; picking a row
// emits picked(name). Same slide-open pattern used across the shell.
Column {
    id: picker

    property var devices: []
    property string current: ""
    property string glyph: ""
    signal picked(string name)

    property bool expanded: false
    // Settable: a picker standing in a toolbar has to match the pills beside
    // it, and one sitting in a column of settings has to match the rows.
    property int rowH: 28
    // The head's own plate, for the same reason. Transparent when the caller
    // has already drawn a surface under it.
    property color headPlate: Services.Colors.fillInset

    // Float the list over what is under it instead of pushing it down. The
    // volume panel wants the inline behaviour -- its picker IS the bottom of the
    // card -- but in a column of settings a list that shoves five rows down the
    // page loses you your place.
    property bool overlay: false

    // A floating list cannot stay a child of this column: Qt paints what leaves
    // its ancestors' bounds but stops delivering mouse events to it, so the rows
    // that fell past the card were visible and dead. The list is handed to the
    // window's content item instead and follows the header by hand -- on a timer
    // while it is open, so scrolling the page carries it along.
    property Item overlayRoot: picker.Window.contentItem
    property real popX: 0
    property real popY: 0
    // A floating list near the bottom of its card opens UPWARD: hung below, it
    // spilled past the card's edge over whatever was underneath.
    property bool openUp: false

    // Which side has room, measured against the nearest clipping ancestor (the
    // page that scrolls, the card), else the window. Decided once as it opens:
    // a list that flipped sides while the page scrolled would be a second move.
    function chooseSide() {
        let b = picker.overlayRoot
        for (let p = picker.parent; p; p = p.parent)
            if (p.clip) { b = p; break }
        if (!b) return
        const top = head.mapToItem(b, 0, 0).y
        const below = b.height - (top + head.height + 4)
        const above = top - 4
        picker.openUp = below < optsCol.implicitHeight + 8 && above > below
    }
    // A floating list lives on the window, not in its row, so nothing that
    // takes the row away takes the list with it: closing Settings, another
    // tab, or the row scrolling out of sight all left it open on its own.
    onVisibleChanged: if (!picker.visible) picker.expanded = false
    Connections {
        target: picker.Window.window
        ignoreUnknownSignals: true
        function onVisibleChanged() { picker.expanded = false }
    }
    // …and the panel's window outlives its closing animation, so the list
    // goes the moment the panel is told to close, not when it has finished.
    Connections {
        target: Services.AppState
        function onSettingsVisibleChanged() { if (!Services.AppState.settingsVisible) picker.expanded = false }
        function onWallpaperVisibleChanged() { if (!Services.AppState.wallpaperVisible) picker.expanded = false }
    }
    function place() {
        if (!picker.overlay || !picker.overlayRoot) return
        // The row has scrolled out of its page: close rather than float over
        // whatever took its place.
        for (let c = picker.parent; c; c = c.parent) {
            if (!c.clip) continue
            const y = head.mapToItem(c, 0, 0).y
            if (y + head.height < 0 || y > c.height) { picker.expanded = false; return }
            break
        }
        const p = head.mapToItem(picker.overlayRoot, 0,
            picker.openUp ? -(4 + optsCol.implicitHeight) : head.height + 4)
        picker.popX = p.x
        picker.popY = p.y
    }
    onExpandedChanged: {
        if (picker.expanded && picker.overlay) picker.chooseSide()
        picker.place()
    }

    Timer {
        running: picker.overlay && picker.expanded
        interval: 60
        repeat: true
        triggeredOnStart: true
        onTriggered: picker.place()
    }

    // Human label for the currently active device.
    function currentDesc() {
        for (let i = 0; i < devices.length; i++)
            if (devices[i].name === current) return devices[i].desc
        return "—"
    }

    spacing: 4

    // The lift has to be on the picker ITSELF: z only orders an item against
    // its own siblings, and the rows this list has to cover are siblings of the
    // picker, not of the list inside it.
    z: picker.overlay && picker.expanded ? 50 : 0

    // ── Header (current device + chevron) ──────────────────────────────────
    Rectangle {
        id: head
        width: parent.width
        height: picker.rowH
        radius: 8
        // A control at rest, and it stays that plate: hover lifts the name.
        color: picker.headPlate
        Behavior on color { UI.ColorAnim { speed: Services.Sizes.msMicro } }

        Row {
            anchors.left: parent.left
            anchors.leftMargin: 8
            anchors.right: chevron.left
            anchors.rightMargin: 6
            anchors.verticalCenter: parent.verticalCenter
            spacing: 8

            Text {
                textFormat: Text.PlainText
                anchors.verticalCenter: parent.verticalCenter
                text: picker.glyph
                font.family: "Material Symbols Rounded"
                font.pixelSize: 15
                color: Services.Colors.mist
            }
            Text {
                textFormat: Text.PlainText
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width - 26
                text: picker.currentDesc()
                elide: Text.ElideRight
                color: headArea.containsMouse ? Services.Colors.snow : Services.Colors.mist
                Behavior on color { UI.ColorAnim { speed: Services.Sizes.msMicro } }
                font.pixelSize: 11
                font.family: Services.Sizes.font
            }
        }

        Text {
            textFormat: Text.PlainText
            id: chevron
            anchors.right: parent.right
            anchors.rightMargin: 8
            anchors.verticalCenter: parent.verticalCenter
            text: "\ue5cf"
            font.family: "Material Symbols Rounded"
            font.pixelSize: 16
            color: Services.Colors.mist
            rotation: picker.expanded ? 180 : 0
            Behavior on rotation { UI.Anim {} }
        }

        MouseArea {
            id: headArea
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: picker.expanded = !picker.expanded
        }

        Item {
            id: listBox
            parent: picker.overlay && picker.overlayRoot ? picker.overlayRoot : head
            x: picker.overlay ? picker.popX : 0
            y: picker.overlay ? picker.popY : head.height + 4
            z: 999
            width: head.width
            clip: !picker.overlay
            height: picker.expanded ? optsCol.implicitHeight : 0
            Behavior on height { UI.Anim {} }
            opacity: picker.expanded ? 1.0 : 0.0
            Behavior on opacity { UI.Anim { speed: Services.Sizes.msMicro } }
            visible: opacity > 0.01

            // A floating list needs its own back, or the rows underneath show
            // through it.
            Rectangle {
                visible: picker.overlay
                anchors.fill: optsCol
                anchors.margins: -4
                radius: Services.Sizes.cardR
                color: Services.Colors.surfacePopup
                border.width: 1
                border.color: Services.Colors.fillLine
            }

            Column {
                id: optsCol
                width: parent.width
                spacing: 2
                // Slides out from the header's side rather than appearing whole.
                y: picker.expanded ? 0 : (picker.openUp ? 6 : -6)
                Behavior on y { UI.Anim {} }

                Repeater {
                    model: picker.devices
                    delegate: Rectangle {
                        required property var modelData
                        readonly property bool active: modelData.name === picker.current
                        width: optsCol.width
                        height: picker.rowH
                        radius: 8
                        // Picked is a state and takes a fill; hover is not.
                        color: active ? Services.Colors.fillRest : "transparent"
                        Behavior on color { UI.ColorAnim { speed: Services.Sizes.msMicro } }

                        Text {
                            textFormat: Text.PlainText
                            anchors.left: parent.left
                            anchors.leftMargin: 8
                            anchors.right: mark.left
                            anchors.rightMargin: 6
                            anchors.verticalCenter: parent.verticalCenter
                            text: modelData.desc
                            elide: Text.ElideRight
                            color: (active || optArea.containsMouse)
                                ? Services.Colors.snow : Services.Colors.mist
                            Behavior on color { UI.ColorAnim { speed: Services.Sizes.msMicro } }
                            font.pixelSize: 11
                            font.family: Services.Sizes.font
                            font.bold: active
                        }
                        Text {
                            textFormat: Text.PlainText
                            id: mark
                            anchors.right: parent.right
                            anchors.rightMargin: 8
                            anchors.verticalCenter: parent.verticalCenter
                            visible: active
                            text: "\ue5ca"
                            font.family: "Material Symbols Rounded"
                            font.pixelSize: 15
                            color: Services.Colors.ghost
                        }
                        MouseArea {
                            id: optArea
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                picker.picked(modelData.name)
                                picker.expanded = false
                            }
                        }
                    }
                }
            }
        }
    }

    // ── Options (slide open) ───────────────────────────────────────────────
    // Room for the list when it is inline; nothing at all when it floats.
    Item {
        width: 1
        height: picker.overlay ? 0 : listBox.height
    }
}
