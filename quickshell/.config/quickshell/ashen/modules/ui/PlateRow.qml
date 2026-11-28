import QtQuick

import "root:/services" as Services

// One option in a list of plates: an icon and a word on its own small plate.
// The plate never lights up under the pointer; the icon and the word do.
Control {
    id: root

    property string glyph: ""
    property string label: ""
    // What it is set to, in a word, at the far end; and whether it is the one picked.
    property string value: ""
    property bool selected: false

    grows: false
    implicitHeight: 40

    Surface {
        anchors.fill: parent
        color: Services.Colors.plate
        ring: root.selected
    }

    Row {
        anchors.left: parent.left
        anchors.leftMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        spacing: 12

        Label {
            anchors.verticalCenter: parent.verticalCenter
            text: root.glyph
            color: root.hovered ? Services.Colors.ghost : Services.Colors.mist
            font.pixelSize: 18
            font.family: "Material Symbols Rounded"
            Behavior on color { ColorAnim {} }
        }
        Label {
            anchors.verticalCenter: parent.verticalCenter
            text: root.label
            color: root.hovered || root.selected ? Services.Colors.snow : Services.Colors.mist
            font.pixelSize: Services.Sizes.fsInput
            Behavior on color { ColorAnim {} }
        }
    }

    Label {
        visible: root.value !== ""
        anchors.right: parent.right
        anchors.rightMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        text: root.value
        color: Services.Colors.ash
        font.pixelSize: Services.Sizes.fsMeta
    }
}
