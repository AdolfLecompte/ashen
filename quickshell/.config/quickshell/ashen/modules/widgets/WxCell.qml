import QtQuick

import "root:/services" as Services

// One of the day's figures: a glyph and the reading. No caption: a raindrop
// beside 67% is humidity without the word under it. No plate --
// four of these on a line ARE the row. Shared by the clock panel and the
// desktop weather widget so the same four numbers read the same in both.
Column {
    id: cell

    property string glyph: ""
    property string value: ""
    // > 0: the cell is a fixed-width slot, glyph in a box of its own and the
    // reading left-aligned, so a grid of them lines up in columns. 0: the
    // glyph and reading are centred as one, as the weather rows have always been.
    property real slotW: 0

    spacing: 3

    Row {
        anchors.horizontalCenter: parent.horizontalCenter
        width: cell.slotW > 0 ? cell.slotW : implicitWidth
        spacing: 5
        Text {
            textFormat: Text.PlainText
            anchors.verticalCenter: parent.verticalCenter
            width: cell.slotW > 0 ? 20 : implicitWidth
            horizontalAlignment: Text.AlignHCenter
            text: cell.glyph
            color: Services.Colors.ghost
            font.pixelSize: 15
            font.family: "Material Symbols Rounded"
        }
        Text {
            textFormat: Text.PlainText
            anchors.verticalCenter: parent.verticalCenter
            text: cell.value
            color: Services.Colors.snow
            font.pixelSize: 13
            font.bold: true
            font.family: Services.Sizes.font
        }
    }
}
