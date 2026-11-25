import Quickshell
import QtQuick

import "root:/services" as Services
import "root:/modules/widgets" as Widgets
import "root:/modules/ui" as UI

Rectangle {
    id: root
    // The bar this pill stands on (Bar.qml hands it in).
    property var spec: Services.Sizes.first

    // How this pill draws itself, chosen in Settings > Bar > Layout.
    readonly property string content: Services.Pills.contentOf("power")
    readonly property bool outlined: root.spec.outlined("power")
    // The bar's one hover language, from Sizes: grow under the pointer, give
    // a little under the click.
    scale: Services.Sizes.hoverScale(hover.containsMouse, hover.pressed)
    Behavior on scale { UI.Anim { speed: Services.Sizes.pillHoverMs } }
    readonly property bool active: Services.AppState.powerMenuVisible

    PillCenter { key: "power" }

    width: Services.Sizes.pillH; height: Services.Sizes.pillH
    radius: Services.Sizes.pillR
    border.width: root.outlined ? Services.Sizes.outlineW : 0
    border.color: Services.Colors.fillOutline
    // Declarative fill (no imperative color assignment, which would clobber the
    // binding). Fills accent while the power menu is open; the plate does not
    // react to hover -- a top-level pill answers by growing, not by lighting.
    color: root.outlined ? Services.Colors.surfaceGlass
         : ((active && root.spec.fills) ? Services.Colors.ghost : root.spec.pillPlate)
    gradient: Services.Prefs.useGradients && (active) ? Services.Colors.accentGradient : null
    Behavior on color { UI.ColorAnim {} }

    Text {
        textFormat: Text.PlainText
        anchors.centerIn: parent
        text: ""
        // Dark only on the accent fill. The hover plate is a surface tone, so
        // the glyph lifts to snow on it the same way it does at rest.
        color: root.active ? (root.spec.fills ? Services.Colors.accentText : Services.Colors.ghost)
             : hover.containsMouse ? Services.Colors.snow : Services.Colors.mist
        font.pixelSize: 22
        font.family: "Material Symbols Rounded"
        Behavior on color { UI.ColorAnim {} }
    }

    MouseArea {
        id: hover
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        hoverEnabled: true
        onClicked: Services.AppState.togglePanel("powerMenuVisible")
    }
}
