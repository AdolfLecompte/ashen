import Quickshell
import QtQuick

import "root:/modules/widgets" as Widgets
import "root:/services" as Services
import "root:/modules/ui" as UI

// The short menu of the empty desktop: what you reach for from the wallpaper.
// Content brightens on hover; the plate never lights up.
Rectangle {
    id: menu

    property bool open: false
    signal closed()

    readonly property var rows: [
        { glyph: "", label: Services.I18n.t("kb.ipc.wallpaper"), run: () => {
            Services.AppState.closeBigOverlays()
            Services.AppState.wallpaperVisible = true
        } },
        { glyph: "", label: Services.I18n.t("desk.menu.edit"), run: () => { Services.Desktop.editMode = true } },
        // Settings, open on the page that is about how the shell looks.
        { glyph: "", label: Services.I18n.t("settings.tab.look"), run: () => {
            Services.AppState.settingsTab = "look"
            if (!Services.AppState.settingsVisible) Services.AppState.toggleOverlay("settingsVisible")
        } },
        // What Settings was told to open for "editor", same as the keybind.
        { glyph: "", label: Services.I18n.t("apps.editor"), run: () => Quickshell.execDetached(["sh", "-c",
            'S="$HOME/ashen/scripts/ashen-app"; [ -x "$S" ] || S=ashen-app; exec "$S" editor']) },
        { glyph: "", label: Services.I18n.t("kb.ipc.settings"), run: () => Services.AppState.toggleOverlay("settingsVisible") },
        { glyph: "", label: Services.I18n.t("power.lock"), run: () => Services.AppState.lockRequested() }
    ]

    width: 220
    height: list.implicitHeight + 8
    radius: Services.Sizes.cardR
    color: Services.Colors.surfacePopup
    border.width: 1
    border.color: Services.Colors.fillOutline
    opacity: menu.open ? 1 : 0
    scale: menu.open ? 1 : 0.96
    transformOrigin: Item.TopLeft
    visible: opacity > 0.01
    Behavior on opacity { UI.Anim { speed: Services.Sizes.msMicro } }
    Behavior on scale { UI.Anim { speed: Services.Sizes.msMicro } }

    Column {
        id: list
        anchors.centerIn: parent
        width: parent.width - 8

        Repeater {
            model: menu.rows
            delegate: Item {
                id: row
                required property var modelData
                width: list.width
                height: 40

                Row {
                    anchors.left: parent.left
                    anchors.leftMargin: 12
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 12

                    Text {
                        textFormat: Text.PlainText
                        anchors.verticalCenter: parent.verticalCenter
                        text: row.modelData.glyph
                        color: hover.containsMouse ? Services.Colors.ghost : Services.Colors.mist
                        font.pixelSize: 18
                        font.family: "Material Symbols Rounded"
                        Behavior on color { UI.ColorAnim {} }
                    }
                    Text {
                        textFormat: Text.PlainText
                        anchors.verticalCenter: parent.verticalCenter
                        text: row.modelData.label
                        color: hover.containsMouse ? Services.Colors.snow : Services.Colors.mist
                        font.pixelSize: Services.Sizes.fsInput
                        font.family: Services.Sizes.font
                        Behavior on color { UI.ColorAnim {} }
                    }
                }

                MouseArea {
                    id: hover
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: { menu.closed(); row.modelData.run() }
                }
            }
        }
    }
}
