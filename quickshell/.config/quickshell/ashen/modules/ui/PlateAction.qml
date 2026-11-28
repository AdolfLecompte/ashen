import QtQuick
import QtQuick.Layouts

import "root:/services" as Services

// A line of its own on a small plate: an icon, a title with an optional line
// under it, and whatever the row acts with (a button, a switch) at the far end.
// The control goes straight inside.
Rectangle {
    id: root

    property string glyph: ""
    property string title: ""
    property string subtitle: ""
    property color subtitleColor: Services.Colors.ash
    default property alias action: slot.data

    Layout.fillWidth: true
    implicitHeight: 56
    radius: Services.Sizes.innerR
    color: Services.Colors.plate

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 12
        anchors.rightMargin: 12
        spacing: 12

        RowGlyph { glyph: root.glyph }
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 1
            Label {
                Layout.fillWidth: true
                text: root.title
                elide: Text.ElideRight
                font.pixelSize: Services.Sizes.fsInput
            }
            Label {
                visible: text !== ""
                Layout.fillWidth: true
                text: root.subtitle
                color: root.subtitleColor
                elide: Text.ElideRight
                font.pixelSize: Services.Sizes.fsMeta
            }
        }
        RowLayout {
            id: slot
            spacing: 8
        }
    }
}
