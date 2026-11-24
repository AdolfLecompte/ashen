import Quickshell
import QtQuick

import "root:/modules/widgets" as Widgets
import "root:/services" as Services

// Opens the timer panel. Not seated by default: on offer in Settings > Bar >
// Layout. Lit while anything is running, so a parked-then-seated pill also
// says that a timer is going.
ChipPill {
    id: root
    pillKey: "timer"

    width: Services.Sizes.pillH
    height: Services.Sizes.pillH
    open: Services.AppState.timerVisible
    glyph: "\ue425"
    label: ""
    onActivated: Services.AppState.togglePanel("timerVisible")
}
