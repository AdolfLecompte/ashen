import QtQuick
import "root:/services" as Services

// The big number the timer tools wear: one size, so the three tools read alike.
Text {
    textFormat: Text.PlainText
    color: Services.Colors.snow
    font.pixelSize: 72
    font.bold: true
    font.family: Services.Sizes.font
}
