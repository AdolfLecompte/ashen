import QtQuick

import "root:/services" as Services
import "root:/modules/ui" as UI

// What the picked day holds: one short line, always there under the calendar.
// Empty or full, it is that day's -- the grid above says which -- and it is
// edited in place. A TextBox that knows which day it is showing.
UI.TextBox {
    id: root

    // The day shown, as the grid counts it (month 0-11).
    property int year: 0
    property int month: 0
    property int day: 1

    // Another day slides the line out and in; the text changes halfway.
    property int shownDay: root.day
    readonly property string stored: Services.Reminders.noteFor(root.year, root.month, root.shownDay)

    function load() { if (!root.focused) root.text = root.stored }
    onStoredChanged: root.load()
    onShownDayChanged: root.load()
    onFocusedChanged: if (!root.focused) root.load()
    Component.onCompleted: root.load()

    UI.SlideSwap {
        id: daySwap
        index: root.year * 10000 + root.month * 100 + root.day
        travel: 18
        onCommit: root.shownDay = root.day
    }

    implicitHeight: 38
    placeholder: Services.I18n.t("planner.empty")
    opacity: daySwap.fade
    transform: Translate { x: daySwap.offX }

    // Saved when you leave the field or press Enter; emptied, the note goes.
    onEditingFinished: Services.Reminders.setNote(
        Services.Reminders.keyOf(root.year, root.month, root.shownDay), root.text)
}
