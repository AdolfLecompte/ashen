import QtQuick

import "root:/services" as Services

// Text as the shell writes it: plain (never rich), in the UI face, light on a dark
// plate. Every Text in the shell used to say these three things again by hand.
Text {
    textFormat: Text.PlainText
    color: Services.Colors.snow
    font.family: Services.Sizes.font
    font.pixelSize: Services.Sizes.fsBody
}
