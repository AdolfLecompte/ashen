import QtQuick
import "root:/services" as Services
import "root:/modules/ui" as UI

// Every player with something loaded, to pick which one the card follows: each
// on its own plate inside the big one, with its name, what it is playing and a
// ring on the one in charge. Picking writes Media.chosen, so the bar, the panel
// and the widgets all follow.
//
// A card with no pill to grow out of, so an ArriveCard: the box, its arrival,
// its fill and its edge come from there and follow the panel style. It fills
// whatever it is placed in and keeps itself above the button at (atX, atY).
Item {
    id: menu

    property bool open: false
    // The button it opens from: its centre, and its top edge.
    property real atX: 0
    property real atY: 0
    signal picked()

    visible: menu.open || card.arrive.fade > 0.01

    ArriveCard {
        id: card
        shown: menu.open
        staged: true
        // Over the panel's own rows, so a little darker than the panel itself.
        cardColor: Services.Colors.surfaceMenu
        cardRadius: Services.Sizes.cardR
        openW: 240
        openH: list.implicitHeight + 16
        openXOverride: Math.max(8, Math.min(menu.atX - card.openW / 2, menu.width - card.openW - 8))
        openYOverride: Math.max(8, menu.atY - card.openH - 6)

        Column {
            id: list
            x: 8
            y: 8
            width: parent.width - 16
            spacing: 4

            Repeater {
                model: Services.Media.live
                delegate: UI.PlateRow {
                    id: entry
                    required property var modelData
                    required property int index
                    readonly property bool current: modelData === Services.Media.player
                    width: list.width
                    glyph: entry.current ? "\ue5ca" : (entry.modelData.isPlaying ? "\ue050" : "\ue034")
                    label: Services.Media.nameOf(entry.modelData)
                    subtitle: entry.modelData.trackTitle || ""
                    selected: entry.current
                    opacity: card.stage(entry.index)
                    transform: Translate { y: card.riseOf(entry.index) }
                    onClicked: {
                        Services.Media.chosen = entry.modelData
                        menu.picked()
                    }
                }
            }
        }
    }
}
