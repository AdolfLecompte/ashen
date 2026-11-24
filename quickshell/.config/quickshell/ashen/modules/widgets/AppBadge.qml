import QtQuick

import "root:/services" as Services

// An application's icon on a small plate, with a glyph for when it has none
// (usage lists, per-app rows). The plate is the same everywhere it appears.
Rectangle {
    id: root

    // An icon name or an absolute path; empty means "none known".
    property string icon: ""
    // What to draw instead when there is no icon, or it is still loading.
    property string glyph: ""

    implicitWidth: 34
    implicitHeight: 34
    radius: Services.Sizes.innerR
    color: Services.Colors.fillLine

    AppIcon {
        id: img
        anchors.centerIn: parent
        width: 22
        height: 22
        icon: root.icon
        generic: false
        visible: status === Image.Ready
    }
    Text {
        textFormat: Text.PlainText
        anchors.centerIn: parent
        visible: img.status !== Image.Ready
        text: root.glyph
        color: Services.Colors.ghost
        font.pixelSize: 18
        font.family: "Material Symbols Rounded"
    }
}
