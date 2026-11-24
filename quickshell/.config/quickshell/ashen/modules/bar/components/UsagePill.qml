import Quickshell
import QtQuick

import "root:/modules/widgets" as Widgets
import "root:/services" as Services

// Today's screen time, on the bar. Not seated by default: it is on offer in
// Settings > Bar > Layout for whoever wants the number in view.
ChipPill {
    id: root
    pillKey: "usage"

    // The running span is not booked until the minute flush, so the reading is
    // re-asked once a minute -- a number of minutes changes no faster.
    property int beat: 0
    Timer { interval: 60000; running: true; repeat: true; onTriggered: root.beat++ }
    readonly property string reading: {
        root.beat; Services.Usage.revision
        return Services.Usage.span(Services.Usage.today().total)
    }
    open: Services.AppState.usageVisible
    glyph: ""
    label: root.content === "icon" ? "" : root.reading
    onActivated: Services.AppState.togglePanel("usageVisible")
}
