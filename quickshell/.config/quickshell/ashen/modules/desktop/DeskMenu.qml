import QtQuick

import "root:/modules/widgets" as Widgets
import "root:/services" as Services
import "root:/modules/ui" as UI

// The short menu of the empty desktop: what you reach for from the wallpaper.
// A panel with no pill, so it is an ArriveCard: the box, its arrival in either
// panel style, its fill and its edge all come from there. Each option is a
// UI.PlateRow, a small plate inside the big one.
Item {
    id: menu

    property bool open: false
    // Where it was asked for; the card keeps itself on the screen.
    property point at: Qt.point(0, 0)
    signal closed()
    // How long the card stays mapped once closed: a caller that reopens it
    // elsewhere waits this long, so the close is seen.
    readonly property int holdMs: card.holdMs

    readonly property var rows: [
        { glyph: "", label: Services.I18n.t("kb.ipc.wallpaper"), run: () => {
            Services.Panels.closeBigOverlays()
            Services.Panels.wallpaperVisible = true
        } },
        { glyph: "", label: Services.I18n.t("desk.menu.edit"), run: () => { Services.Desktop.editMode = true } },
        // Settings, open on the page that is about how the shell looks.
        { glyph: "", label: Services.I18n.t("settings.tab.look"), run: () => {
            Services.Panels.settingsTab = "look"
            if (!Services.Panels.settingsVisible) Services.Panels.toggleOverlay("settingsVisible")
        } },
        { glyph: "", label: Services.I18n.t("kb.ipc.settings"), run: () => Services.Panels.toggleOverlay("settingsVisible") },
        { glyph: "", label: Services.I18n.t("power.lock"), run: () => Services.Session.lockRequested() }
    ]

    visible: menu.open || card.arrive.fade > 0.01

    Widgets.ArriveCard {
        id: card
        shown: menu.open
        staged: true
        cardRadius: Services.Sizes.cardR
        openW: 220
        openH: list.implicitHeight + 16
        openXOverride: Math.max(8, Math.min(menu.at.x, menu.width - card.openW - 8))
        openYOverride: Math.max(8, Math.min(menu.at.y, menu.height - card.openH - 8))

        Column {
            id: list
            x: 8
            y: 8
            width: parent.width - 16
            spacing: 4

            Repeater {
                model: menu.rows
                delegate: UI.PlateRow {
                    id: row
                    required property var modelData
                    required property int index
                    width: list.width
                    glyph: row.modelData.glyph
                    label: row.modelData.label
                    opacity: card.stage(row.index)
                    transform: Translate { y: card.riseOf(row.index) }
                    onClicked: { menu.closed(); row.modelData.run() }
                }
            }
        }
    }
}
