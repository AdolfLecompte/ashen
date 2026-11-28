import QtQuick
import QtQuick.Layouts

import "root:/services" as Services

// A setting in one line: its name on the left, its control on the right. The
// control goes straight inside.
RowLayout {
    id: root

    property string label: ""
    default property alias control: slot.data

    Layout.fillWidth: true
    spacing: 8

    Label {
        Layout.fillWidth: true
        text: root.label
        color: Services.Colors.ash
        font.pixelSize: Services.Sizes.fsMeta
    }
    RowLayout {
        id: slot
        spacing: 8
    }
}
