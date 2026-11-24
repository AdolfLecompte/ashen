import QtQuick

import "root:/services" as Services

// What a day holds: its notes, and a row to add one. The strip
// that unfolds under the calendar when a day is picked.
Item {
    id: root

    // The day shown, as the grid counts it (month 0-11).
    property int year: 0
    property int month: 0
    property int day: 1

    // What is on show changes halfway through the sweep when another day is picked.
    property int shownDay: root.day
    SlideSwap {
        id: daySwap
        index: root.day
        travel: 18
        onCommit: root.shownDay = root.day
    }
    readonly property var items: Services.Reminders.forDay(root.year, root.month, root.shownDay)
    readonly property string dayKey: Services.Reminders.keyOf(root.year, root.month, root.day)
    readonly property bool canAdd: noteIn.text.trim() !== ""

    function submit() {
        if (!root.canAdd) return
        if (Services.Reminders.add(root.dayKey, noteIn.text)) noteIn.text = ""
    }

    implicitHeight: 156

    Text {
        id: title
        textFormat: Text.PlainText
        anchors.top: parent.top
        text: (Services.Time.dayShort(new Date(root.year, root.month, root.shownDay).getDay()).replace(".", "")
               + " " + root.shownDay).toUpperCase()
        opacity: daySwap.fade
        transform: Translate { x: daySwap.offX }
        color: Services.Colors.snow
        font.pixelSize: 13
        font.bold: true
        font.letterSpacing: 1.4
        font.family: Services.Sizes.font
    }

    // Three rows are on view; more scroll.
    ListView {
        id: list
        anchors.top: title.bottom
        anchors.topMargin: 4
        width: parent.width
        height: 90
        clip: true
        spacing: 4
        model: root.items
        opacity: daySwap.fade
        transform: Translate { x: daySwap.offX }
        boundsBehavior: Flickable.StopAtBounds
        delegate: Item {
            id: entry
            required property var modelData
            width: list.width
            height: 28

            Text {
                textFormat: Text.PlainText
                anchors.left: parent.left
                anchors.right: drop.left
                anchors.rightMargin: 6
                anchors.verticalCenter: parent.verticalCenter
                elide: Text.ElideRight
                text: entry.modelData.text
                color: Services.Colors.snow
                font.pixelSize: 14
                font.family: Services.Sizes.font
            }
            CtlChip {
                id: drop
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                glyph: ""
                tip: Services.I18n.t("tip.remove")
                size: 26
                glyphSize: 15
                onTriggered: Services.Reminders.remove(entry.modelData.id)
            }
        }

        // A day with nothing says so, instead of leaving a hole.
        Text {
            textFormat: Text.PlainText
            anchors.centerIn: parent
            visible: root.items.length === 0
            text: Services.I18n.t("planner.empty")
            color: Services.Colors.ash
            font.pixelSize: 14
            font.family: Services.Sizes.font
        }
    }

    // Add: an optional hour (empty = a note) and the text.
    Row {
        anchors.bottom: parent.bottom
        width: parent.width
        spacing: 6

        Rectangle {
            width: parent.width - 34 - 6
            height: 34
            radius: Services.Sizes.innerR
            color: Services.Colors.fillInset
            TextInput {
                id: noteIn
                anchors.fill: parent
                anchors.leftMargin: 10
                anchors.rightMargin: 10
                verticalAlignment: TextInput.AlignVCenter
                clip: true
                color: Services.Colors.snow
                font.pixelSize: 14
                font.family: Services.Sizes.font
                onAccepted: root.submit()
                Text {
                    textFormat: Text.PlainText
                    anchors.verticalCenter: parent.verticalCenter
                    visible: noteIn.text === ""
                    text: "+"
                    color: Services.Colors.ash
                    font.pixelSize: 14
                    font.family: Services.Sizes.font
                }
            }
        }
        CtlChip {
            glyph: ""
            tip: Services.I18n.t("tip.add")
            size: 34
            glyphSize: 18
            available: root.canAdd
            onTriggered: root.submit()
        }
    }
}
