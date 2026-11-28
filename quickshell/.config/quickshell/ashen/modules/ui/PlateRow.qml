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
    // A second line under the name, when there is something to say about it.
    property string subtitle: ""
    property bool selected: false

    grows: false
    implicitHeight: root.subtitle !== "" ? 48 : 40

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
        Column {
            anchors.verticalCenter: parent.verticalCenter
            width: root.width - 12 - 18 - 12 - 12 - (root.value !== "" ? valueLabel.implicitWidth + 8 : 0)
            spacing: 1
            Label {
                width: parent.width
                text: root.label
                elide: Text.ElideRight
                color: root.hovered || root.selected ? Services.Colors.snow : Services.Colors.mist
                font.pixelSize: Services.Sizes.fsInput
                Behavior on color { ColorAnim {} }
            }
            Label {
                visible: root.subtitle !== ""
                width: parent.width
                text: root.subtitle
                elide: Text.ElideRight
                color: Services.Colors.ash
                font.pixelSize: Services.Sizes.fsMeta
            }
        }
    }

    Label {
        id: valueLabel
        visible: root.value !== ""
        anchors.right: parent.right
        anchors.rightMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        text: root.value
        color: Services.Colors.ash
        font.pixelSize: Services.Sizes.fsMeta
    }
}
