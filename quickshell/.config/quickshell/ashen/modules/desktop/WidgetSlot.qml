import QtQuick

import "root:/services" as Services
import "root:/modules/ui" as UI

// One widget's place on the desktop: the widget itself, and the row of shapes
// that follows it while arranging. Both are children of the field, never of
// each other -- see StyleChips for why.
Item {
    id: slot

    required property string wid
    required property Component source
    property bool live: true
    // The screen this slot's layer is on; the widget shows only on its own.
    property string hostKey: ""
    // Which of the screen's two layers this slot is on.
    property bool bare: false

    anchors.fill: parent
    // An open menu sits above every other widget.
    z: Services.Desktop.menuFor === slot.wid ? 10 : 0

    readonly property bool wanted: Services.Desktop.shown(slot.wid)
        && Services.Desktop.screenOf(slot.wid) === slot.hostKey
        && Services.Desktop.onBareLayer(slot.wid) === slot.bare

    Loader {
        id: holder
        // Stays built while it fades out: a wallpaper that turns its widgets
        // off should look like they are leaving, not like they were cut.
        active: slot.wanted || leaving.running
        sourceComponent: slot.source
        opacity: slot.wanted ? 1 : 0
        Behavior on opacity {
            UI.Anim {
                id: leaving
                speed: Services.Sizes.msPanel
                curve: Services.Sizes.easeOut
            }
        }
        onLoaded: {
            item.fieldW = Qt.binding(() => slot.width)
            item.fieldH = Qt.binding(() => slot.height)
            item.live = Qt.binding(() => slot.live)
            item.hostKey = slot.hostKey
            item.bareCopy = slot.bare
        }
    }

    StyleChips {
        wid: slot.wid
        target: holder.item
    }

    FrameGrips {
        wid: slot.wid
        target: holder.item
    }
}
