import QtQuick
import QtQuick.Layouts

import "root:/services" as Services
import "root:/modules/widgets" as Widgets

// A selectable card: its name, whatever says more about it on the right (swatches, a
// glyph: put them inside) and a mark that says it is chosen. The chosen one takes a
// sunk fill and an accent edge. Wide, so it leans in with the width-aware hover
// scale and its name brightens. The colour schemes and the wallpaper transitions are
// both a Flow of these.
Control {
    id: root

    property string label: ""
    property bool selected: false
    // Several can be on at once: the mark is a circle that fills in, not a badge that
    // appears.
    property bool multi: false
    default property alias content: extra.data

    signal activated()

    grows: false
    implicitHeight: 44
    scale: Services.Sizes.hoverScaleFor(root.width, root.hovered, root.pressed)
    onClicked: root.activated()

    Surface {
        anchors.fill: parent
        radius: Services.Sizes.pillR
        color: root.selected ? Services.Colors.fillSunken : Services.Colors.fillRest
        border.color: root.selected ? Services.Colors.ghost : "transparent"
        border.width: root.selected ? 2 : 0
        Behavior on color { Widgets.ColorAnim { speed: Services.Sizes.msMicro } }
    }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 14
        anchors.rightMargin: 14
        spacing: 10

        Label {
            Layout.fillWidth: true
            text: root.label
            color: root.selected || root.hovered ? Services.Colors.snow : Services.Colors.mist
            font.bold: root.selected
            elide: Text.ElideRight
            Behavior on color { Widgets.ColorAnim { speed: Services.Sizes.msMicro } }
        }

        RowLayout {
            id: extra
            spacing: 5
        }

        // Chosen: a badge on the accent, or -- when several can be on -- a circle that
        // is either empty or ticked.
        Item {
            Layout.preferredWidth: 18
            Layout.preferredHeight: 18
            Surface {
                anchors.fill: parent
                visible: !root.multi && root.selected
                radius: Services.Sizes.innerR
                color: Services.Colors.ghost
                gradient: Services.Prefs.useGradients ? Services.Colors.accentGradient : null
                Text {
                    textFormat: Text.PlainText
                    anchors.centerIn: parent
                    text: ""
                    font.family: "Material Symbols Rounded"
                    font.pixelSize: 12
                    color: Services.Colors.accentText
                }
            }
            Text {
                textFormat: Text.PlainText
                anchors.centerIn: parent
                visible: root.multi
                text: root.selected ? "" : ""
                font.family: "Material Symbols Rounded"
                font.pixelSize: 18
                color: root.selected ? Services.Colors.ghost : Services.Colors.fillOutline
                Behavior on color { Widgets.ColorAnim { speed: Services.Sizes.msMicro } }
            }
        }
    }
}
