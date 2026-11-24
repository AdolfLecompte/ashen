import QtQuick
import Quickshell.Widgets

import "root:/services" as Services

// A track's cover art, rounded and clipped, with the note glyph standing in
// until there is a picture. `cache: false` because the art's path is reused
// as the track changes and a cached frame would show the previous one.
ClippingRectangle {
    property alias source: img.source
    radius: Services.Sizes.cardR
    color: Services.Colors.fillInset

    Image {
        id: img
        anchors.fill: parent
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        cache: false
    }
    Text {
        textFormat: Text.PlainText
        anchors.centerIn: parent
        visible: img.status !== Image.Ready
        text: "\ue405"
        font.family: "Material Symbols Rounded"
        font.pixelSize: parent.width * 0.4
        color: Services.Colors.ash
    }
}
