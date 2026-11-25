import Quickshell
import QtQuick
import QtQuick.Layouts
import "root:/services" as Services
import "root:/modules/settings/components"
import "root:/modules/widgets" as Widgets
import "root:/modules/ui" as UI

// One workspace number in a screen's row: whose it is, and a click to give it to the selected screen.
Item {
    id: chip
    // The Display page: which screen is selected, and how a change is written.
    required property var page
    property int n: 0
    readonly property string owner: Services.Displays.ownerOf(chip.n)
    readonly property bool mine: chip.owner === page.sel && page.sel !== ""
    readonly property bool taken: chip.owner !== "" && !chip.mine
    readonly property bool isDefault: chip.mine && Services.Displays.defaultFor(page.sel) === chip.n
    readonly property bool warm: wsHover.containsMouse

    width: Services.Sizes.innerH
    height: Services.Sizes.innerH
    scale: Services.Sizes.hoverScale(chip.warm, wsHover.pressed)
    Behavior on scale { UI.Anim { speed: Services.Sizes.pillHoverMs; curve: Services.Sizes.easeOut } }
    // Spoken for by another screen: still readable, plainly not yours.
    opacity: chip.taken ? 0.4 : 1.0

    Rectangle {
        anchors.fill: parent
        radius: Services.Sizes.innerR
        color: chip.isDefault ? Services.Colors.ghost : Services.Colors.fillRest
        gradient: Services.Prefs.useGradients && chip.isDefault ? Services.Colors.accentGradient : null
        // Unclaimed numbers keep their outline and nothing else, so the
        // ones this screen owns are the only filled things in the row.
        opacity: chip.mine ? 1 : 0
        Behavior on opacity { UI.Anim {} }
        Behavior on color { UI.ColorAnim {} }
    }
    Rectangle {
        anchors.fill: parent
        radius: Services.Sizes.innerR
        color: "transparent"
        border.width: 1
        border.color: Services.Colors.fillLine
        opacity: chip.mine ? 0 : 1
        Behavior on opacity { UI.Anim {} }
    }

    Text {
        textFormat: Text.PlainText
        anchors.centerIn: parent
        text: chip.n
        color: chip.isDefault ? Services.Colors.accentText
             : chip.warm ? Services.Colors.snow
             : chip.mine ? Services.Colors.surfaceText : Services.Colors.ash
        font.pixelSize: Services.Sizes.fsBody
        font.bold: true
        font.family: Services.Sizes.font
        Behavior on color { UI.ColorAnim {} }
    }

    MouseArea {
        id: wsHover
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: {
            if (page.sel === "") return
            if (chip.mine && !chip.isDefault) page.patch({ defaultWs: chip.n })
            else Services.Displays.assignWorkspace(page.sel, chip.n, !chip.mine)
        }
    }
}
