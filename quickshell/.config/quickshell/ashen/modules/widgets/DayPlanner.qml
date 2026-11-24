import QtQuick

import "root:/services" as Services

// What the picked day holds: one short line, always there under the calendar.
// Empty or full, it is that day's -- the grid above says which -- and it is
// edited in place.
Rectangle {
    id: root

    // The day shown, as the grid counts it (month 0-11).
    property int year: 0
    property int month: 0
    property int day: 1

    // Another day slides the line out and in; the text changes halfway.
    property int shownDay: root.day
    readonly property string stored: Services.Reminders.noteFor(root.year, root.month, root.shownDay)

    function load() { if (!input.activeFocus) input.text = root.stored }
    onStoredChanged: root.load()
    onShownDayChanged: root.load()
    Component.onCompleted: root.load()

    SlideSwap {
        id: daySwap
        index: root.year * 10000 + root.month * 100 + root.day
        travel: 18
        onCommit: root.shownDay = root.day
    }

    implicitHeight: 38
    radius: Services.Sizes.innerR
    color: Services.Colors.fillInset

    TextInput {
        id: input
        anchors.fill: parent
        anchors.leftMargin: 12
        anchors.rightMargin: 12
        verticalAlignment: TextInput.AlignVCenter
        clip: true
        color: Services.Colors.snow
        font.pixelSize: Services.Sizes.fsInput
        font.family: Services.Sizes.font
        opacity: daySwap.fade
        transform: Translate { x: daySwap.offX }
        // Saved when you leave the field or press Enter; emptied, the note goes.
        onEditingFinished: Services.Reminders.setNote(
            Services.Reminders.keyOf(root.year, root.month, root.shownDay), text)
        onActiveFocusChanged: if (!activeFocus) root.load()

        Text {
            textFormat: Text.PlainText
            anchors.verticalCenter: parent.verticalCenter
            visible: input.text === ""
            text: Services.I18n.t("planner.empty")
            color: Services.Colors.ash
            font.pixelSize: Services.Sizes.fsInput
            font.family: Services.Sizes.font
        }
    }
}
