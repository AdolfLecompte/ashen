pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick

// Notes for any day. One that is for a day ahead is said ONCE, the day before,
// as a toast -- when the shell starts or at `notifyHour`, whichever comes first --
// and never again. Nothing is deleted on its own: a day that had something keeps its dot.
Singleton {
    id: root

    // { id, day: "YYYY-MM-DD", text, said }
    property var list: []
    property bool loaded: false

    // The hour the day-before toast comes if the machine has been on since morning.
    // shortcut: fixed here, move it to Prefs if it should be chosen in Settings.
    readonly property int notifyHour: 9

    function pad(n) { return (n < 10 ? "0" : "") + n }
    function keyOf(y, m, d) { return y + "-" + root.pad(m + 1) + "-" + root.pad(d) }
    function keyOfDate(dt) { return root.keyOf(dt.getFullYear(), dt.getMonth(), dt.getDate()) }
    function tomorrowKey() {
        const t = new Date()
        t.setDate(t.getDate() + 1)
        return root.keyOfDate(t)
    }

    function forDay(y, m, d) {
        const key = root.keyOf(y, m, d)
        return root.list.filter(e => e.day === key)
    }
    function countOn(y, m, d) {
        const key = root.keyOf(y, m, d)
        return root.list.reduce((n, e) => n + (e.day === key ? 1 : 0), 0)
    }

    // The day's one note: its text, or "" when there is none.
    function noteFor(y, m, d) {
        const e = root.forDay(y, m, d)[0]
        return e ? e.text : ""
    }
    // Writes the day's one note: new, changed, or -- emptied -- gone. A change
    // says itself again the day before, unless that day is already here.
    function setNote(day, text) {
        const t = text.trim()
        const cur = root.list.find(e => e.day === day)
        if (!cur) { if (t !== "") root.add(day, t); return }
        if (t === cur.text) return
        if (t === "") { root.remove(cur.id); return }
        root.list = root.list.map(e => e.id !== cur.id ? e
            : Object.assign({}, e, { text: t, said: day <= root.tomorrowKey() }))
        root.save()
    }

    // A note for today or tomorrow needs no toast: you are looking at it.
    function add(day, text) {
        const t = text.trim()
        if (t === "") return false
        root.list = root.list.concat([{
            id: Date.now() + "-" + Math.floor(Math.random() * 100000),
            day: day, text: t, said: day <= root.tomorrowKey()
        }])
        root.save()
        return true
    }
    function remove(id) {
        root.list = root.list.filter(e => e.id !== id)
        root.save()
    }

    // Says what is due to be said: notes for tomorrow, or for today if the day
    // before was missed. Notes of days gone by are only marked.
    function check() {
        if (!root.loaded) return
        const today = root.keyOfDate(new Date())
        const tomorrow = root.tomorrowKey()
        let touched = false
        const out = root.list.map(e => {
            if (e.said || e.day > tomorrow) return e
            touched = true
            if (e.day >= today)
                Notifications.addSystemToast(e.text, "", false, "reminder-" + e.id,
                                             { title: I18n.t(e.day === today ? "toast.today" : "toast.reminder") })
            return Object.assign({}, e, { said: true })
        })
        if (touched) { root.list = out; root.save() }
        root.aim()
    }

    // The next time it is `notifyHour`; wakes then and checks again.
    function aim() {
        const next = new Date()
        next.setHours(root.notifyHour, 0, 5, 0)
        if (next.getTime() <= Date.now()) next.setDate(next.getDate() + 1)
        nine.interval = Math.min(next.getTime() - Date.now(), 2147483647)
        nine.restart()
    }
    Timer { id: nine; onTriggered: root.check() }

    function arm() { root.check() }

    // ── Storage ─────────────────────────────────────────────────────────
    // Same shape as looks.json: one string, written a moment after the last edit.
    function save() { saveSoon.restart() }
    Timer {
        id: saveSoon
        interval: 250
        onTriggered: adapter.data = JSON.stringify({ v: 2, list: root.list })
    }

    FileView {
        id: file
        path: Paths.config + "/reminders.json"
        // Nothing else writes it; re-reading our own write would undo the newest edit.
        onAdapterUpdated: if (root.loaded) writeAdapter()
        onLoaded: root.read()
        onLoadFailed: function(error) { root.loaded = true; writeAdapter() }

        JsonAdapter {
            id: adapter
            property string data: ""
        }
    }

    function read() {
        try {
            const parsed = JSON.parse(adapter.data || "{}")
            // v1 entries had an hour and a `done` flag; both are dropped here.
            root.list = Array.isArray(parsed.list)
                ? parsed.list.map(e => ({ id: e.id, day: e.day, text: e.text, said: e.said === true || e.done === true }))
                : []
        } catch (e) {
            root.list = []
        }
        root.loaded = true
        root.check()
    }
}
