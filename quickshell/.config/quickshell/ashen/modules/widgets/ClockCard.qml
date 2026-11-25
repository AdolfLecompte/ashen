import QtQuick
import QtQuick.Layouts
import "root:/services" as Services
import "root:/modules/ui" as UI

// Clock, calendar and weather as one card. Content only, no background: `pad`
// is what the caller's plate is expected to leave. The pieces the bar pill also
// shows can be left laid out but undrawn, as targets for the panel's morph.
Item {
    id: root

    // ── Metrics ─────────────────────────────────────────────────────────
    readonly property real clockW: 350
    readonly property real weatherW: 330
    readonly property real gap: 24
    readonly property real pad: 20
    readonly property real contentW: 1100
    // Hugs the tallest column, which is the timer: header 184 + the wheels and
    // their two rows. Any slack past that piles up as dead space at the bottom --
    // the columns are anchored to the top, not spread down the card.
    readonly property real contentH: 400

    // The day the strip under the calendar shows: today until you pick another.
    property int planYear: 0
    property int planMonth: 0
    property int planDay: 1
    function selectToday() {
        const t = Services.Time.now
        root.planYear = t.getFullYear(); root.planMonth = t.getMonth(); root.planDay = t.getDate()
    }
    Component.onCompleted: root.selectToday()

    implicitWidth: contentW
    implicitHeight: contentH
    width: implicitWidth
    height: implicitHeight

    // ── Morph support ───────────────────────────────────────────────────
    property bool ghostShared: false
    readonly property real sharedOpacity: ghostShared ? 0 : 1
    property real extrasOpacity: 1
    // Where each part of the card is in the arrival, when whoever opened it
    // hands one in. Without it every part shares a single fade, which is what a
    // card looks like when it is a picture of a card.
    property var stageFn: null
    function beat(i) {
        return root.stageFn ? root.stageFn(i) * root.extrasOpacity : root.extrasOpacity
    }
    // How far below its place each part still is while it arrives.
    property var riseFn: null
    function lift(i) { return root.riseFn ? root.riseFn(i) : 0 }

    // ── Clock ───────────────────────────────────────────────────────────
    // One formatted string, exactly the pill's, so the two can be the same
    // object growing rather than two different clocks crossfading.
    readonly property string timeText: Services.Time.fmt(Services.Prefs.timeFormat)
    // The weekday is the title and travels from the pill; the date sits small under it.
    readonly property string dateText: Services.Time.fmt("dddd")
    readonly property date now: Services.Time.now

    // The column always reserves room for the longest clock there is: twelve
    // hour, with seconds and a meridiem. Sizing the type to *that* and centring
    // it means the digits are as large as they can ever be, and changing the
    // format moves nothing — a shorter string just sits in the same box.
    Text {
        textFormat: Text.PlainText
        id: probe
        visible: false
        text: "00:00:00 AM"
        font.pixelSize: 100
        font.bold: true
        font.family: Services.Sizes.font
    }
    readonly property real clockPx: Math.max(20,
        Math.floor(100 * (clockW - 30) / Math.max(1, probe.width)))
    // The one-line face "hh:mm" is sized to the column's width (the meridiem hangs off its
    // right edge, so a little room is kept for it), capped so a wide column does not shout.
    Text {
        textFormat: Text.PlainText
        id: probeFace
        visible: false
        text: "00:00"
        font.pixelSize: 100
        font.bold: true
        font.family: Services.Sizes.font
    }
    readonly property real facePx: Math.min(96, Math.max(24,
        Math.floor(100 * (clockW - 70) / Math.max(1, probeFace.width))))
    // The clock tab's face: hour and minute, the meridiem beside.
    readonly property var timeParts: {
        const m = root.timeText.match(/^(\d+):(\d+)/)
        const ap = root.timeText.match(/[AaPp]\.?[Mm]\.?/)
        return { h: m ? m[1] : "", m: m ? m[2] : "", ap: ap ? ap[0].toUpperCase() : "" }
    }
    // Follows the slide, not the press: the face swaps while the slide is
    // faded out, then rides back in with the tools.

    // ── Where the shared pieces sit, in this item's coordinates ─────────
    readonly property real timeCX: row.x + clockCol.x + timeT.x + timeT.width / 2
    readonly property real timeCY: row.y + clockCol.y + timeT.y + timeT.height / 2
    readonly property real dateCX: row.x + clockCol.x + grp.x + foot.x + dateBox.x + dateT.x + dateT.width / 2
    readonly property real dateCY: row.y + clockCol.y + grp.y + foot.y + dateBox.y + dateT.y + dateT.height / 2
    readonly property real wIconCX: row.x + wxCol.x + wxNow.x + wIcon.x + wIcon.width / 2
    readonly property real wIconCY: row.y + wxCol.y + wxNow.y + wIcon.y + wIcon.height / 2
    readonly property real wTempCX: row.x + wxCol.x + wxNow.x + wTemp.x + wTemp.width / 2
    readonly property real wTempCY: row.y + wxCol.y + wxNow.y + wTemp.y + wTemp.height / 2


    // Which day of the strip the weather column is showing. 0 is today, and
    // today is the live reading -- every other day is a forecast summary.
    property int selDay: 0
    // What the column is DRAWN from: follows `selDay` on the slide's commit, so
    // the figures change halfway through, off screen. Assigned, never bound --
    // a binding would swap them on the click and the sweep would carry the new
    // day out and back in.
    property int shownDay: 0
    // The sweep itself: the same one the calendar's months ride on.
    UI.SlideSwap {
        id: daySlide
        axis: "horizontal"
        travel: 30
        index: root.selDay
        onCommit: root.shownDay = root.selDay
    }
    readonly property real wxSlideX: daySlide.offX
    readonly property real wxSlideFade: daySlide.fade

    readonly property bool live: shownDay === 0
    readonly property var day: Services.Weather.forecast[shownDay] || null
    // A future day has no "now", so its curve is its own 24 hours; today's
    // starts at this hour, which is what the card has always drawn.
    readonly property var hours: live || !day
        ? (Services.Weather.hourly || [])
        : Services.Weather.hoursFor(day.date)

    // What the column says, from whichever day is picked. Today reads live;
    // a forecast day has no reading of "now", so its headline is the high.
    readonly property string wxIcon: live || !day ? Services.Weather.icon : day.icon
    readonly property string wxTemp: live || !day
        ? Services.Weather.temp : Services.Weather.tempString(day.maxC)
    // Just the condition: which day it is now has a title of its own above the
    // reading, so repeating it here said the same word twice.
    readonly property string wxCondition: live || !day
        ? Services.Weather.condition : day.condition
    // Same shape every day. The city moved up to the title, so this line is
    // only what the air feels like. A forecast day has no apparent temperature
    // of "now", so it uses its high, which is the number the headline pairs with.
    readonly property string wxSub: Services.I18n.t("weather.feels",
        { t: live || !day ? Services.Weather.feels
                          : Services.Weather.tempString(day.feelsC) })
    readonly property int wxHumidity: live || !day ? Services.Weather.humidity : day.humidity
    readonly property int wxWindKph: live || !day ? Services.Weather.windKph : day.windKph
    readonly property int wxWindDir: live || !day ? Services.Weather.windDir : day.windDir
    readonly property int wxUv: live || !day ? Services.Weather.uvMax : day.uv
    readonly property int wxRain: live || !day ? Services.Weather.rainProb : day.rain
    readonly property string wxRange: day
        ? Services.Weather.degrees(day.minC) + " / " + Services.Weather.degrees(day.maxC) : ""

    // The title over the reading: TODAY, or the day and its date. Built from
    // the date's FIELDS -- new Date("2026-08-15") is midnight UTC, which west
    // of Greenwich reads back as the day before.
    readonly property string wxDayTitle: {
        if (!day) return ""
        if (shownDay === 0) return Services.I18n.t("time.today").toUpperCase()
        const p = String(day.date).split("-")
        if (p.length < 3) return day.label.toUpperCase()
        const d = new Date(parseInt(p[0]), parseInt(p[1]) - 1, parseInt(p[2]))
        return day.label.toUpperCase() + " " + parseInt(p[2]) + " "
             + Services.Time.fmtOf(d, "MMM").toUpperCase()
    }

    // Pick a day back to today whenever the reading underneath it changes:
    // a new city (or a re-fetch that shortens the strip) would otherwise leave
    // the column showing a day that is no longer the one it named.
    onDayChanged: if (!day) { selDay = 0; shownDay = 0 }
    Connections {
        target: Services.Weather
        function onCityChanged() { root.selDay = 0 }
    }

    // The 24 hours folded into eight plateaus of three. Drawn hour by hour the
    // joints are 14 px apart and any rounding swallows the step, which put the
    // realistic curve back; three hours to a plateau is what makes it read as
    // levels the day sits at.
    readonly property var hourSteps: {
        const out = []
        for (let i = 0; i < hours.length; i += 3) {
            let sum = 0, n = 0
            for (let k = i; k < Math.min(i + 3, hours.length); k++) { sum += hours[k].tempC; n++ }
            if (n === 0) continue
            out.push({ i: out.length, t: Math.round(sum / n),
                       label: root.shortHour(hours[i].label) })
        }
        return out
    }
    readonly property int stepMin: {
        let m = 999
        for (const s of hourSteps) if (s.t < m) m = s.t
        return m === 999 ? 0 : m
    }
    readonly property int stepMax: {
        let m = -999
        for (const s of hourSteps) if (s.t > m) m = s.t
        return m === -999 ? 0 : m
    }

    // Three numbers on the curve and no more: now, the warmest hour and the
    // coldest. Eight of them across a day that moves seven degrees was a line
    // buried under its own labels -- the shape says the rest.
    readonly property var curveMarks: {
        const st = root.hourSteps
        if (st.length === 0) return []
        let hi = 0, lo = 0
        for (let i = 1; i < st.length; i++) {
            if (st[i].t > st[hi].t) hi = i
            if (st[i].t < st[lo].t) lo = i
        }
        const out = [{ i: 0, t: st[0].t }]
        if (hi !== 0) out.push({ i: hi, t: st[hi].t })
        if (lo !== 0 && lo !== hi) out.push({ i: lo, t: st[lo].t })
        return out
    }
    // The clock under the chart goes every SIX hours: eight stamps of
    // "12:00 AM" ran into each other across 330 px.
    readonly property var marks6h: {
        const out = []
        for (let i = 0; i < root.hourSteps.length; i += 2)
            out.push({ i: i, label: root.hourSteps[i].label })
        return out
    }
    // "3:00 PM" -> "3PM", "15:00" -> "15". On an axis the minutes are always
    // :00 and saying so eight times is just wider.
    function shortHour(s) {
        if (!s) return ""
        const t = String(s)
        const ap = t.indexOf("PM") >= 0 ? "PM" : (t.indexOf("AM") >= 0 ? "AM" : "")
        return t.split(":")[0] + ap
    }

    // The whole strip, today included: today's card is the way back from a day
    // that was picked, and with it in the row a card's index IS `selDay`.
    readonly property var fcDays: Services.Weather.forecast

    // ── Inline components ───────────────────────────────────────────────
    // These must be declared on the document's root object; nested inside a
    // Column they simply do not parse.

    // The hairline between sections. Thin, dim, and the only thing doing the
    // separating — no boxes, no fills.
    component VRule: Rectangle {
        Layout.preferredWidth: 1
        Layout.fillHeight: true
        color: Services.Colors.fillInset
    }

    // One cell of the weather grid: glyph and number on a line, its name under
    // them. No plate and no rule -- the grid is held together by its columns.
    RowLayout {
        id: row
        anchors.fill: parent
        spacing: root.gap

        // ── Left: the clock, and the tools that belong to a clock ───────
        Item {
            id: clockCol
            Layout.preferredWidth: root.clockW
            Layout.fillHeight: true

            // The clock leads and the day reads under it: the hour is what
            // this column is for, and a date on top made the reading feel like
            // a footnote to its own label.
            // The time leads at the top of the column; the day and its four
            // figures sit at the foot (`foot`), so the column fills the card's
            // height instead of leaving a gap in the middle.
            // Centred in the room above the foot, and the digits themselves are
            // what is centred: the meridiem hangs off their right edge instead of
            // being counted into the width, which shoved the pair off-centre.
            // The whole reading is ONE block centred in the column: the hour, the day
            // under it and the figures under that. Pinning the foot to the floor left a hole
            // between the hour and its own date, and the column read emptier than its
            // neighbours.
            Column {
                id: grp
                anchors.centerIn: parent
                width: parent.width
                spacing: 20

            Item {
                id: face
                width: parent.width
                height: stackT.height + 44

                Item {
                    id: stackT
                    anchors.centerIn: parent
                    width: digits.width
                    height: digits.height
                    opacity: root.beat(0)
                    transform: Translate { y: root.lift(0) }
                    visible: opacity > 0.01

                    // The sun's path over the digits.
                    SunTrack {
                        width: digits.width + 36
                        height: 24
                        x: (parent.width - width) / 2
                        y: -height + 4
                        riseMin: Services.Weather.sunriseMin
                        setMin: Services.Weather.sunsetMin
                        nowMin: root.now.getHours() * 60 + root.now.getMinutes()
                    }

                    // Big, on one line: the hour in white, the minutes in the system's tone.
                    Row {
                        id: digits
                        spacing: 0
                        Text {
                            textFormat: Text.PlainText
                            text: root.timeParts.h
                            color: Services.Colors.snow
                            font.pixelSize: root.facePx
                            font.bold: true
                            font.family: Services.Sizes.font
                        }
                        Text {
                            textFormat: Text.PlainText
                            text: ":"
                            color: Services.Colors.mist
                            font.pixelSize: root.facePx
                            font.bold: true
                            font.family: Services.Sizes.font
                        }
                        Text {
                            textFormat: Text.PlainText
                            text: root.timeParts.m
                            color: Services.Colors.ghost
                            font.pixelSize: root.facePx
                            font.bold: true
                            font.family: Services.Sizes.font
                        }
                    }
                    Text {
                        textFormat: Text.PlainText
                        visible: text !== ""
                        anchors.left: digits.right
                        anchors.leftMargin: 10
                        y: 8
                        text: root.timeParts.ap
                        color: Services.Colors.mist
                        font.pixelSize: 18
                        font.bold: true
                        font.family: Services.Sizes.font
                    }
                }
            }

            Column {
                id: foot
                width: parent.width
                spacing: 16

                // The weekday in bold capitals and the date small under it, as on the
                // desktop clock. The box is what the flying weekday lands on.
                Item {
                    id: dateBox
                    width: parent.width
                    height: dateT.height + 4 + dateSmall.height

                    Text {
                        textFormat: Text.PlainText
                        id: dateT
                        opacity: root.sharedOpacity
                        width: parent.width
                        horizontalAlignment: Text.AlignHCenter
                        text: root.dateText.toUpperCase()
                        color: Services.Colors.snow
                        font.pixelSize: 22
                        font.bold: true
                        font.letterSpacing: 1
                        font.family: Services.Sizes.font
                    }
                    Text {
                        textFormat: Text.PlainText
                        id: dateSmall
                        y: dateT.height + 4
                        opacity: root.beat(1)
                        transform: Translate { y: root.lift(1) }
                        width: parent.width
                        horizontalAlignment: Text.AlignHCenter
                        text: Services.Time.fmt("d MMMM").toUpperCase()
                        color: Services.Colors.mist
                        font.pixelSize: 12
                        font.letterSpacing: 2
                        font.family: Services.Sizes.font
                    }
                }

                // How far through the day it is: a tick for every slice, lit up to now.
                TickMeter {
                    width: parent.width - 40
                    height: 14
                    x: 20
                    tickW: 3
                    gap: 4
                    opacity: root.beat(1)
                    transform: Translate { y: root.lift(1) }
                    value: (root.now.getHours() * 60 + root.now.getMinutes()) / 1440
                }

                // The day's four figures, two by two: sun up and down on
                // one line, the week and the day of the year on the other.
                Grid {
                    id: clockRow
                    width: parent.width
                    columns: 2
                    rowSpacing: 14
                    opacity: root.beat(1)
                    transform: Translate { y: root.lift(1) }

                    WxCell {
                        width: parent.width / 2
                        slotW: 104
                        glyph: "\ue1c6"
                        value: Services.Weather.sunrise || "\u2014"
                    }
                    WxCell {
                        width: parent.width / 2
                        slotW: 104
                        glyph: "\ue1f9"
                        value: Services.Weather.sunset || "\u2014"
                    }
                    WxCell {
                        width: parent.width / 2
                        slotW: 104
                        glyph: "\ue916"
                        value: {
                            // ISO week: the Thursday of this week owns the year
                            let d = new Date(root.now.getFullYear(), root.now.getMonth(), root.now.getDate())
                            d.setDate(d.getDate() + 3 - ((d.getDay() + 6) % 7))
                            let jan4 = new Date(d.getFullYear(), 0, 4)
                            let n = 1 + Math.round(((d - jan4) / 86400000
                                    - 3 + ((jan4.getDay() + 6) % 7)) / 7)
                            return Services.I18n.t("clock.weekShort", { n: n })
                        }
                    }
                    WxCell {
                        width: parent.width / 2
                        slotW: 104
                        glyph: "\ue88b"
                        value: {
                            let start = new Date(root.now.getFullYear(), 0, 0)
                            return Math.floor((root.now - start) / 86400000)
                                + "/" + (root.isLeap ? 366 : 365)
                        }
                    }
                }
            }

            }

            // Only a landing spot for the flying clock: it settles where the
            // stacked face is, then the real one fades in.
            ClockText {
                id: timeT
                opacity: 0
                x: grp.x + face.x + stackT.x + stackT.width / 2 - width / 2
                y: grp.y + face.y + stackT.y + stackT.height / 2 - height / 2
                time: root.timeText
                px: root.clockPx
            }
        }

        VRule { opacity: root.beat(2) }

        // ── Middle: calendar ────────────────────────────────────────────
        Item {
            id: calCol
            Layout.fillWidth: true
            Layout.fillHeight: true
            opacity: root.beat(3)
            transform: Translate { y: root.lift(3) }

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
                        if (grid.curYear === t.getFullYear() && grid.curMonth === t.getMonth()) root.selectToday()
                        else { root.planYear = grid.curYear; root.planMonth = grid.curMonth; root.planDay = 1 }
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
                    selectedDay: (grid.curYear === root.planYear && grid.curMonth === root.planMonth) ? root.planDay : 0
                    markOf: d => Services.Reminders.countOn(grid.curYear, grid.curMonth, d) > 0
                    onPicked: day => { root.planYear = grid.curYear; root.planMonth = grid.curMonth; root.planDay = day }
                    // The days slide the way the arrow points; `shownIndex` is
                    // moved by that slide's commit, above.
                    opacity: monthSlide.fade
                    transform: Translate { x: monthSlide.offX }
                }

                // What the picked day holds: one line, always there.
                DayPlanner {
                    width: parent.width
                    year: root.planYear
                    month: root.planMonth
                    day: root.planDay
                }
            }
        }

        VRule { opacity: root.beat(4) }

        // ── Right: weather ──────────────────────────────────────────────
        // The city as the title, one day under it with an arrow to each side,
        // the reading, its 24 hours and six figures. No plates anywhere: the
        // strip of day cards was the last box left on this card.
        Item {
            id: wxCol
            Layout.preferredWidth: root.weatherW
            Layout.fillHeight: true

            // The title. It does NOT ride the day sweep -- the city is the same
            // city on every day of the strip.
            Text {
                textFormat: Text.PlainText
                id: wxCity
                anchors.top: parent.top
                anchors.horizontalCenter: parent.horizontalCenter
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                elide: Text.ElideRight
                opacity: root.beat(5)
                transform: Translate { y: root.lift(5) }
                text: Services.Weather.city.toUpperCase()
                color: Services.Colors.snow
                font.pixelSize: 13
                font.bold: true
                font.letterSpacing: 2
                font.family: Services.Sizes.font
            }

            // Which day, and the way to the next one. The arrows answer the
            // click, so they hang off the live `selDay`; the name between them
            // belongs to the body and changes mid-sweep with the figures.
            Row {
                id: wxDayNav
                visible: !Services.Weather.offline
                anchors.top: wxCity.bottom
                anchors.topMargin: 6
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: 6
                opacity: root.beat(5)
                transform: Translate { y: root.lift(5) }

                UI.CtlChip {
                    anchors.verticalCenter: parent.verticalCenter
                    glyph: ""
                    tip: Services.I18n.t("tip.prev")
                    size: 26
                    glyphSize: 16
                    available: root.selDay > 0
                    onTriggered: if (root.selDay > 0) root.selDay--
                }
                // A fixed width, or the arrows would shuffle sideways every
                // time a day's name changed length.
                Item {
                    width: 158
                    height: 26
                    anchors.verticalCenter: parent.verticalCenter
                    Text {
                        textFormat: Text.PlainText
                        anchors.centerIn: parent
                        width: parent.width
                        horizontalAlignment: Text.AlignHCenter
                        opacity: root.wxSlideFade
                        transform: Translate { x: root.wxSlideX }
                        text: root.wxDayTitle
                        color: Services.Colors.mist
                        font.pixelSize: 11
                        font.bold: true
                        font.letterSpacing: 1
                        font.family: Services.Sizes.font
                    }
                }
                UI.CtlChip {
                    anchors.verticalCenter: parent.verticalCenter
                    glyph: ""
                    tip: Services.I18n.t("tip.next")
                    size: 26
                    glyphSize: 16
                    available: root.selDay < root.fcDays.length - 1
                    onTriggered: if (root.selDay < root.fcDays.length - 1) root.selDay++
                }
            }

            // Conditions now: the glyph and the number are shared with the bar
            // pill, so they are slots here and fly in from it.
            Item {
                id: wxNow
                visible: !Services.Weather.offline
                anchors.top: wxDayNav.bottom
                anchors.topMargin: 14
                width: parent.width
                height: 76
                // Rides the day sweep. The glyph and the number are drawn by
                // the panel's flying copies, which carry the same two numbers.
                opacity: root.wxSlideFade
                transform: Translate { x: root.wxSlideX }

                // The headline is centred as one block: glyph, number, range.
                // wIcon is placed by hand instead of anchored to the middle so
                // the coordinates the panel's flying copies aim at stay a plain
                // sum of parents (see wIconCX).
                readonly property real heroW:
                    wIcon.width + 12 + wTemp.width + 10 + wRange.width

                Text {
                    textFormat: Text.PlainText
                    id: wIcon
                    opacity: root.sharedOpacity
                    x: Math.max(0, (wxNow.width - wxNow.heroW) / 2)
                    anchors.top: parent.top
                    text: root.wxIcon
                    color: Services.Colors.neutral
                    font.pixelSize: 48
                    font.family: "Material Symbols Rounded"
                }
                Text {
                    textFormat: Text.PlainText
                    id: wTemp
                    opacity: root.sharedOpacity
                    anchors.left: wIcon.right
                    anchors.leftMargin: 12
                    anchors.top: parent.top
                    anchors.topMargin: 2
                    text: root.wxTemp
                    color: Services.Colors.snow
                    font.pixelSize: 30
                    font.bold: true
                    font.family: Services.Sizes.font
                }
                // The day's range, next to the number it belongs to. Never a
                // flying piece -- the bar pill has no room for it -- so it
                // arrives with the rest of the extras.
                Text {
                    textFormat: Text.PlainText
                    id: wRange
                    anchors.left: wTemp.right
                    anchors.leftMargin: 10
                    anchors.baseline: wTemp.baseline
                    opacity: root.beat(5)
                    transform: Translate { y: root.lift(5) }
                    text: root.wxRange
                    color: Services.Colors.ash
                    font.pixelSize: 11
                    font.family: Services.Sizes.font
                }
                Column {
                    anchors.top: wTemp.bottom
                    anchors.topMargin: 4
                    anchors.horizontalCenter: parent.horizontalCenter
                    spacing: 1
                    opacity: root.beat(5)
                    transform: Translate { y: root.lift(5) }
                    Text {
                        textFormat: Text.PlainText
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: root.wxCondition
                        color: Services.Colors.mist
                        font.pixelSize: 11
                        font.family: Services.Sizes.font
                    }
                    Text {
                        textFormat: Text.PlainText
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: root.wxSub
                        color: Services.Colors.ash
                        font.pixelSize: 10
                        font.family: Services.Sizes.font
                    }
                }
            }

            // The next 24 hours: the one thing this column can say that no
            // other part of the card already says. The curve is the same Trend
            // the process panel draws, shifted so the coldest hour sits on the
            // floor -- a chart of absolute temperature is a flat line all day.
            Item {
                id: hourly
                anchors.top: wxNow.bottom
                anchors.topMargin: 14
                anchors.left: parent.left
                anchors.right: parent.right
                height: 160
                opacity: root.beat(5) * root.wxSlideFade
                transform: [Translate { x: root.wxSlideX }, Translate { y: root.lift(5) }]
                visible: root.hours.length > 1 && !Services.Weather.offline

                // The curve, with the temperature written ON it every three
                // hours and the clock under it. A line with no numbers was the
                // complaint and it was the right one: a shape alone says the
                // afternoon is warmer, which anyone already knew.
                Trend {
                    id: curve
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.topMargin: 14
                    height: 116
                    stepped: true
                    values: {
                        const out = []
                        for (const st of root.hourSteps) out.push(st.t - root.stepMin)
                        return out
                    }
                    // Never zero: a day that holds one temperature would divide
                    // the chart by nothing.
                    maxValue: Math.max(1, root.stepMax - root.stepMin)
                }

                // Each of the three sits just above where the line actually
                // is -- the same arithmetic Trend uses to place the point, or
                // the number would float off its own curve.
                Repeater {
                    model: root.curveMarks
                    delegate: Text {
                        textFormat: Text.PlainText
                        required property var modelData
                        // Slots, not points: the plateau's own middle.
                        readonly property int slots: Math.max(1, root.hourSteps.length)
                        readonly property real fx: hourly.width * (modelData.i + 0.5) / slots
                        readonly property real fy: {
                            const cap = Math.max(1, root.stepMax - root.stepMin)
                            const f = (modelData.t - root.stepMin) / cap
                            return curve.y + 3 + (curve.height - 6) * (1 - f)
                        }
                        x: Math.max(0, Math.min(hourly.width - width, fx - width / 2))
                        y: fy - height - 2
                        text: Services.Weather.degrees(modelData.t)
                        color: Services.Colors.snow
                        font.pixelSize: 10
                        font.bold: true
                        font.family: Services.Sizes.font
                    }
                }

                // The clock under the curve, every six hours.
                Repeater {
                    model: root.marks6h
                    delegate: Text {
                        textFormat: Text.PlainText
                        required property var modelData
                        readonly property int slots: Math.max(1, root.hourSteps.length)
                        x: Math.max(0, Math.min(hourly.width - width,
                                                hourly.width * (modelData.i + 0.5) / slots - width / 2))
                        anchors.top: curve.bottom
                        anchors.topMargin: 5
                        text: modelData.label
                        color: Services.Colors.ash
                        font.pixelSize: 9
                        font.family: Services.Sizes.font
                    }
                }
            }

            // The day's four figures, on one line. No plate under any of
            // them: the strip of day cards used to live here, and the arrows
            // over the reading replaced it. Sunrise and sunset are not here --
            // the clock column already says both, and the light it has left.
            // No forecast while the weather cannot be reached: say so instead.
            Column {
                anchors.centerIn: parent
                visible: Services.Weather.offline
                spacing: 10
                Text {
                    textFormat: Text.PlainText
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: "\ue2c1"      // cloud_off
                    color: Services.Colors.mist
                    font.pixelSize: Services.Sizes.fsHero
                    font.family: "Material Symbols Rounded"
                }
                Text {
                    textFormat: Text.PlainText
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: Services.Weather.condition
                    color: Services.Colors.mist
                    font.pixelSize: Services.Sizes.fsBody
                    font.family: Services.Sizes.font
                }
            }

            Grid {
                id: wxGrid
                visible: !Services.Weather.offline
                anchors.top: hourly.bottom
                anchors.topMargin: 24
                anchors.left: parent.left
                anchors.right: parent.right
                columns: 4
                opacity: root.beat(5) * root.wxSlideFade
                transform: [Translate { x: root.wxSlideX }, Translate { y: root.lift(5) }]

                WxCell {
                    width: wxGrid.width / 4
                    glyph: "\ue798"
                    value: root.wxHumidity + "%"
                }
                // The bearing as an arrow instead of two letters to decode: the
                // glyph points where the wind comes FROM, which is what the
                // reading means.
                WxCell {
                    width: wxGrid.width / 4
                    glyph: Services.Weather.windGlyph(root.wxWindDir)
                    value: root.wxWindKph + " km/h"
                }
                WxCell {
                    width: wxGrid.width / 4
                    glyph: "\uf157"
                    value: Services.I18n.t("weather.uv", { n: root.wxUv })
                }
                WxCell {
                    width: wxGrid.width / 4
                    glyph: "\uf176"
                    value: root.wxRain + "%"
                }
            }
        }
    }

    readonly property bool isLeap: {
        let y = now.getFullYear()
        return (y % 4 === 0 && y % 100 !== 0) || y % 400 === 0
    }
}
