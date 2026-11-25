import QtQuick

import "root:/services" as Services
import "root:/modules/ui" as UI

// A month of days, seven across. Lived inside the clock card until the desktop
// wanted one too; the card keeps its own arrows and slide, this only draws.
Grid {
    id: root

    // ONE property moves the calendar. Month and year would be two changes for
    // one press, and anything watching would run twice.
    property int monthIndex: Services.Time.now.getFullYear() * 12 + Services.Time.now.getMonth()
    // The month the days are drawn from. Assigned by the caller when its slide
    // commits, so the days change off screen; never bound, or they would change
    // under the press.
    property int shownIndex: root.monthIndex
    property real cellW: 34
    property real cellSize: 34
    // Six rows always: a five-week month must not shorten the column.
    property bool reserveRows: true
    property bool interactive: true
    // Optional, for a calendar that is also a map: each day's share (0..1) of
    // whatever is being counted, tinting its cell -- screen time uses it. Left
    // null, the calendar is the clock's, bare.
    property var levelOf: null
    // A day that is being looked at, outlined; 0 for none. Pressing a day that
    // has happened says so through `picked`.
    property int selectedDay: 0
    // Any valid day answers a press, not only those with a level (levelOf).
    property bool pickable: false
    // Optional: a day -> bool, drawing a small dot under the numbers that have something.
    property var markOf: null
    signal picked(int day)

    columns: 7
    spacing: 3
    height: root.reserveRows ? 6 * cellSize + 5 * spacing : implicitHeight

    readonly property int curMonth: shownIndex % 12
    readonly property int curYear: Math.floor(shownIndex / 12)
    readonly property int today: Services.Time.now.getDate()
    readonly property int todayMonth: Services.Time.now.getMonth()
    readonly property int todayYear: Services.Time.now.getFullYear()
    readonly property int firstDay: new Date(curYear, curMonth, 1).getDay()
    readonly property int daysInMonth: new Date(curYear, curMonth + 1, 0).getDate()

    Repeater {
        model: root.firstDay + root.daysInMonth
        delegate: Rectangle {
            required property int index
            readonly property int day: index - root.firstDay + 1
            readonly property bool isValid: index >= root.firstDay
            readonly property bool isToday: isValid && day === root.today
                && root.curMonth === root.todayMonth && root.curYear === root.todayYear

            width: root.cellW
            height: root.cellSize
            radius: 8
            // Today takes the accent; every other day is bare and answers the
            // pointer by brightening its number.
            readonly property real level: (root.levelOf && isValid) ? root.levelOf(day) : -1
            readonly property bool isSelected: isValid && day === root.selectedDay
            // The picked day is FILLED, never outlined: the shell draws no
            // outlines unless the outline style asks for them.
            color: isToday ? Services.Colors.ghost
                 : isSelected ? Services.Colors.fillStrong
                 : level > 0 ? Services.Colors.tint(Services.Colors.fillInset, Services.Colors.ghost, 0.12 + 0.5 * level)
                 : "transparent"
            // Vertical: the cell is a square block, not a wide pill, so the
            // light reads down it -- lit top, dark foot.
            gradient: Services.Prefs.useGradients && isToday ? Services.Colors.accentGradientV : null
            Behavior on color { UI.ColorAnim { speed: Services.Sizes.msMicro } }

            readonly property bool marked: (root.markOf && isValid) ? root.markOf(day) === true : false
            Rectangle {
                width: 4; height: 4; radius: 2
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.bottom: parent.bottom
                anchors.bottomMargin: 3
                visible: parent.marked
                color: parent.isToday ? Services.Colors.accentText : Services.Colors.ghost
            }

            Text {
                textFormat: Text.PlainText
                anchors.centerIn: parent
                text: parent.isValid ? parent.day : ""
                color: parent.isToday ? Services.Colors.accentText
                     : (parent.isSelected || (dayHover.containsMouse && parent.isValid)) ? Services.Colors.snow
                     : Services.Colors.mist
                Behavior on color { UI.ColorAnim { speed: Services.Sizes.msMicro } }
                font.pixelSize: 12
                font.family: Services.Sizes.font
                font.bold: parent.isToday
            }

            MouseArea {
                id: dayHover
                anchors.fill: parent
                // A grid that only shows the month must not take the press.
                enabled: root.interactive
                hoverEnabled: root.interactive && parent.isValid
                cursorShape: Qt.PointingHandCursor
                onClicked: if (root.interactive && parent.isValid && (root.pickable || parent.level >= 0)) root.picked(parent.day)
            }
        }
    }
}
