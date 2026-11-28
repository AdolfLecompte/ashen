import QtQuick

import "root:/services" as Services

// A small chip with an icon and a word, meant to sit inside a pill of
// Colors.surfacePill. Hover brightens the content and grows the chip; the
// plate never lights up.
Item {
    id: act
    property string glyph: ""
    property string label: ""
    signal picked()

    width: actRow.width + 20
    height: 26
    scale: Services.Sizes.hoverScale(actHover.containsMouse, actHover.pressed)
    Behavior on scale { Anim { speed: Services.Sizes.pillHoverMs } }

    Row {
        id: actRow
        anchors.centerIn: parent
        spacing: 6
        Text {
            textFormat: Text.PlainText
            anchors.verticalCenter: parent.verticalCenter
            text: act.glyph
            color: actHover.containsMouse ? Services.Colors.snow : Services.Colors.mist
            font.pixelSize: 15
            font.family: "Material Symbols Rounded"
        }
        Text {
            textFormat: Text.PlainText
            anchors.verticalCenter: parent.verticalCenter
            text: act.label
            color: actHover.containsMouse ? Services.Colors.snow : Services.Colors.mist
            font.pixelSize: Services.Sizes.fsMeta
            font.bold: true
            font.family: Services.Sizes.font
        }
    }
    MouseArea {
        id: actHover
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: act.picked()
    }
}
