import QtQuick

import "root:/services" as Services
import "root:/modules/ui" as UI

// What the picked day holds: one short line, always there under the calendar.
// Empty or full, it is that day's -- the grid above says which -- and it is
// edited in place. A TextBox that knows which day it is showing.
UI.TextBox {
    id: root

    // The day asked for, as the grid counts it (month 0-11).
    property int year: 0
    property int month: 0
    property int day: 1

    // The day on show. Another day slides the line out and in, and the text
    // changes halfway: until then this still names the day the text belongs to.
    property int shownYear: root.year
    property int shownMonth: root.month
    property int shownDay: root.day
    readonly property string shownKey: Services.Reminders.keyOf(root.shownYear, root.shownMonth, root.shownDay)
    readonly property string stored: Services.Reminders.noteFor(root.shownYear, root.shownMonth, root.shownDay)

    // Saves what is written under the day it was written for. Safe to call any
    // time: an unchanged line is a no-op in the service.
    // Not before the first load: while the card is being built the line is
    // still empty, and saving "empty" over a day that has a note would delete it.
    property bool ready: false
    function flush() { if (root.ready) Services.Reminders.setNote(root.shownKey, root.text) }
    // Shows the day's note. While you are typing the line is yours; leaving the
    // day (which flushes first) is what lets it be replaced.
    function load(force) { if (force || !root.focused) root.text = root.stored }

    onStoredChanged: root.load(false)
    onFocusedChanged: if (!root.focused) root.load(false)
    Component.onCompleted: { root.load(true); root.ready = true }
    // Clicking another day does not move the focus out of the field, so neither
    // Enter nor leaving it can be what saves: the day changing is.
    onYearChanged: root.flush()
    onMonthChanged: root.flush()
    onDayChanged: root.flush()
    // A panel closed mid-sentence still keeps it.
    Component.onDestruction: root.flush()

    UI.SlideSwap {
        id: daySwap
        index: root.year * 10000 + root.month * 100 + root.day
        travel: 18
        onCommit: {
            root.shownYear = root.year
            root.shownMonth = root.month
            root.shownDay = root.day
            root.load(true)
        }
    }

    implicitHeight: 38
    placeholder: Services.I18n.t("planner.empty")
    opacity: daySwap.fade
    transform: Translate { x: daySwap.offX }

    // Enter and leaving the field save too. Enter is its own signal: the field
    // handles the key itself, so `editingFinished` never comes from it.
    onAccepted: root.flush()
    onEditingFinished: root.flush()
}
