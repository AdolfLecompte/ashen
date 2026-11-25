import QtQuick

import "root:/modules/widgets" as Widgets
import "root:/services" as Services
import "root:/modules/ui" as UI

Rectangle {
    id: root
    // The bar this pill stands on (Bar.qml hands it in).
    property var spec: Services.Sizes.first

    // How this pill draws itself, chosen in Settings > Bar > Layout.
    readonly property string content: Services.Pills.contentOf("notifications")
    readonly property bool outlined: root.spec.outlined("notifications")
    // The bar's one hover language, from Sizes: grow under the pointer, give
    // a little under the click.
    scale: Services.Sizes.hoverScale(hover.containsMouse, hover.pressed)
    Behavior on scale { UI.Anim { speed: Services.Sizes.pillHoverMs } }
    readonly property int pillH: Services.Sizes.pillH
    readonly property bool open: Services.AppState.notificationsVisible
    readonly property bool dnd: Services.AppState.doNotDisturb

    width: pillH; height: pillH
    radius: Services.Sizes.pillR
    border.width: root.outlined ? Services.Sizes.outlineW : 0
    border.color: Services.Colors.fillOutline
    // Whole containment pill fills with the accent while the panel is open, the
    // same inversion every other active pill uses (see RecordingPill /
    // No inner box, and no hover tint on the plate.
    color: root.outlined ? Services.Colors.surfaceGlass : ((open && root.spec.fills && !Services.Pills.wearsFace) ? Services.Colors.ghost : root.spec.pillPlate)
    gradient: Services.Prefs.useGradients && open && !Services.Pills.wearsFace ? Services.Colors.accentGradient : null
    Behavior on color { UI.ColorAnim { speed: Services.Sizes.msEmphasis } }

    // While the rail wears its shape the bell steps aside, on the same beats
    // as the other pills: once the rail's window is up, and back as it lands.
    property bool takenOver: false
    onOpenChanged: {
        if (open) { handBack.stop(); handOver.restart() }
        else { handOver.stop(); handBack.restart() }
    }
    Timer { id: handOver; interval: Services.Sizes.panelArmMs; onTriggered: root.takenOver = true }
    Timer { id: handBack; interval: Services.Sizes.panelHandBackMs; onTriggered: root.takenOver = false }
    opacity: (root.takenOver && Services.Pills.wearsFace) ? 0.0 : 1.0
    Behavior on opacity { UI.Anim { speed: Services.Sizes.msMicro } }

    PillCenter { key: "notification" }

    Text {
        textFormat: Text.PlainText
        id: bell
        anchors.centerIn: parent
        // Bell while normal, notifications_off glyph while Do Not Disturb.
        text: root.dnd ? "\uE7F6" : "\uE7F4"
        // Dark only on the accent fill. The hover plate is a surface tone, so
        // the glyph lifts to snow on it the same way it does at rest.
        color: root.open ? (root.spec.fills && !Services.Pills.wearsFace ? Services.Colors.accentText : Services.Colors.ghost)
             : hover.containsMouse ? Services.Colors.snow : Services.Colors.mist
        font.pixelSize: 24
        font.family: "Material Symbols Rounded"
        Behavior on color { UI.ColorAnim {} }

        // Subtle fade + scale pop whenever the glyph swaps (bell <-> DND).
        transform: Scale {
            id: bellScale
            origin.x: bell.width / 2
            origin.y: bell.height / 2
        }
        onTextChanged: bellSwap.restart()
        ParallelAnimation {
            id: bellSwap
            NumberAnimation { target: bell; property: "opacity"; from: 0.0; to: 1.0; duration: 180; easing.type: Services.Sizes.easeOut }
            NumberAnimation { target: bellScale; property: "xScale"; from: 0.7; to: 1.0; duration: 200; easing.type: Services.Sizes.easeOut }
            NumberAnimation { target: bellScale; property: "yScale"; from: 0.7; to: 1.0; duration: 200; easing.type: Services.Sizes.easeOut }
        }
    }

    // How many landed since the rail was last closed. Hidden while the rail is
    // open: the list itself is the answer, and the count is about to be zero.
    Rectangle {
        id: badge
        readonly property int count: Services.Notifications.unreadCount
        visible: count > 0 && !root.open
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.rightMargin: 3
        anchors.topMargin: 3
        width: Math.max(14, badgeTxt.implicitWidth + 8)
        height: 14
        radius: 7
        color: Services.Colors.ghost
        gradient: Services.Prefs.useGradients ? Services.Colors.accentGradient : null

        Text {
            textFormat: Text.PlainText
            id: badgeTxt
            anchors.centerIn: parent
            text: badge.count > 9 ? "9+" : badge.count
            // Never a fixed dark: with a light accent from matugen the digits
            // have to flip. See Colors.onColor.
            color: Services.Colors.accentText
            font.pixelSize: 9
            font.bold: true
            font.family: Services.Sizes.font
        }

        // Pops in rather than blinking, and only when the count actually moves.
        scale: 1.0
        onCountChanged: if (badge.count > 0) badgePop.restart()
        NumberAnimation {
            id: badgePop
            target: badge; property: "scale"
            from: 0.6; to: 1.0; duration: Services.Sizes.msStandard; easing.type: Services.Sizes.easeBox
        }
    }

    MouseArea {
        id: hover
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        hoverEnabled: true
        onClicked: Services.AppState.togglePanel("notificationsVisible")
    }
}
