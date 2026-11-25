import QtQuick
import QtQuick.Layouts

import "root:/modules/widgets" as Widgets
import "root:/services" as Services
import "root:/modules/ui" as UI

// The calendar column of the clock panel: the month, and under it the plan for
// the day picked on it. It arrives on the card's own beat.
Item {
    id: calCol
    // The clock card this column belongs to: its beats, and the day it has picked.
    required property var card
    Layout.fillWidth: true
    Layout.fillHeight: true
    opacity: card.beat(3)
    transform: Translate { y: card.lift(3) }

    Column {
        id: calStack
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width
        spacing: 12

        // Month on the left, controls gathered on the right, so the
        // label and the buttons stop competing for the middle.
        Item {
            width: parent.width
            height: 26

            // The name rides the SAME slide as the days. It already
            // reads off `shownIndex`, so it changed at the commit --
            // correct, but as a cut, next to a grid that travels.
            Text {
                textFormat: Text.PlainText
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                // Caps, like every other title on this card -- the
                // city, TODAY, the four figures under the arc.
                text: (Services.Time.monthName(grid.curMonth) + " " + grid.curYear).toUpperCase()
                color: Services.Colors.snow
                font.pixelSize: 14
                font.family: Services.Sizes.font
                font.bold: true
                font.letterSpacing: 1.4
                opacity: monthSlide.fade
                transform: Translate { x: monthSlide.offX }
            }

            Row {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                spacing: Services.Sizes.btnGap

                // Same chip as the media transport, so every small
                // button in the shell behaves identically. Today sits
                // between the arrows because that is where it belongs:
                // it is the middle of what they move you away from.
                UI.CtlChip {
                    glyph: "\ue5cb"
                    tip: Services.I18n.t("tip.prev")
                    size: 28
                    glyphSize: 17
                    onTriggered: grid.monthIndex--
                }
                UI.CtlChip {
                    glyph: "\ue8df"
                    tip: Services.I18n.t("tip.today")
                    size: 28
                    glyphSize: 15
                    // Lit while you are already looking at this month.
                    // Off `monthIndex`, not the month on show: a button
                    // answers when you press it, not a slide later.
                    active: grid.monthIndex === grid.todayYear * 12 + grid.todayMonth
                    onTriggered: grid.monthIndex = grid.todayYear * 12 + grid.todayMonth
                }
                UI.CtlChip {
                    glyph: "\ue5cc"
                    tip: Services.I18n.t("tip.next")
                    size: 28
                    glyphSize: 17
                    onTriggered: grid.monthIndex++
                }
            }
        }

        UI.SlideSwap {
            id: monthSlide
            axis: "horizontal"
            travel: 34
            index: grid.monthIndex
            onCommit: {
                grid.shownIndex = grid.monthIndex
                // Another month: today if it is this month, else its first day.
                const t = Services.Time.now
                if (grid.curYear === t.getFullYear() && grid.curMonth === t.getMonth()) card.selectToday()
                else { card.planYear = grid.curYear; card.planMonth = grid.curMonth; card.planDay = 1 }
            }
        }

        Row {
            width: parent.width
            Repeater {
                model: 7
                Text {
                    textFormat: Text.PlainText
                    required property int index
                    width: calStack.width / 7
                    horizontalAlignment: Text.AlignHCenter
                    // Sunday first, the order the grid below counts in.
                    text: Services.Time.dayShort(index).replace(".", "").toUpperCase()
                    color: Services.Colors.ash
                    font.pixelSize: 11
                    font.family: Services.Sizes.font
                }
            }
        }

        MonthGrid {
            id: grid
            width: parent.width
            cellW: calStack.width / 7 - 3
            cellSize: Math.min(calStack.width / 7 - 3, 34)
            pickable: true
            selectedDay: (grid.curYear === card.planYear && grid.curMonth === card.planMonth) ? card.planDay : 0
            markOf: d => Services.Reminders.countOn(grid.curYear, grid.curMonth, d) > 0
            onPicked: day => { card.planYear = grid.curYear; card.planMonth = grid.curMonth; card.planDay = day }
            // The days slide the way the arrow points; `shownIndex` is
            // moved by that slide's commit, above.
            opacity: monthSlide.fade
            transform: Translate { x: monthSlide.offX }
        }

        // What the picked day holds: one line, always there.
        DayPlanner {
            width: parent.width
            year: card.planYear
            month: card.planMonth
            day: card.planDay
        }
    }
}
