pragma Singleton
import Quickshell
import QtQuick

// Where each pill stands on the bar, and what each shows. The saved form is the
// packed strings in Prefs; this is the working copy built from them.
Singleton {
    id: root

    // The legacy field, parsed. Only sync reads it.
    property var hiddenPillList: []
    function syncHidden() {
        root.hiddenPillList = Prefs.hiddenPills.split(",").filter(x => x !== "")
    }

    // Runtime truth. Same reason as hiddenPillList: reading the string back in
    // the tick it was written returns the old value.
    property var barSections: ({ left: [], centre: [], right: [] })
    // Pills the user took off the bar. Not "hidden": off the bar IS off.
    property var barParked: []

    // The arrangement the bar shipped with, used until the user moves anything.
    readonly property var defaultSections: ({
        left: ["notifications", "workspaces", "media"],
        centre: ["clock"],
        right: ["tray", "keyboard", "network", "volume", "battery", "power"]
    })

    readonly property var contentMap: {
        let out = ({})
        for (const pair of (Prefs.barContent || "").split(",")) {
            const kv = pair.split(":")
            if (kv.length === 2 && kv[0] !== "") out[kv[0]] = kv[1]
        }
        return out
    }

    function contentOf(id) { return root.contentMap[id] || "full" }
    function setContent(id, v) {
        let next = ({})
        for (const k in root.contentMap) next[k] = root.contentMap[k]
        // "full" is the default and is not written down: an absent key IS full.
        if (v === "full") delete next[id]
        else next[id] = v
        let out = []
        for (const k in next) out.push(k + ":" + next[k])
        Prefs.barContent = out.join(",")
    }

    // The five pills the system plate became, in the order they sat in it.
    readonly property string sysSplit: "network,bluetooth,volume,battery,keyboard"

    function sync() {
        // The plate became five pills. A saved layout naming it is rewritten in
        // place, so the five inherit its seat AND its parked mark -- without
        // this, someone who had dragged the plate off the bar would get all five
        // back, because the rule below hands a factory seat to any pill that is
        // in neither list.
        const raw = (Prefs.barLayout || "").replace(
            /(^|[|;,])system([;,]|$)/g, "$1" + root.sysSplit + "$2")
        if (raw === "") {
            // First run, or an upgrade from when only visibility existed: start
            // from the shipped order minus whatever was switched off back then,
            // and remember those as parked so they stay off.
            const hidden = root.hiddenPillList
            const keep = list => list.filter(id => hidden.indexOf(id) === -1)
            root.barSections = {
                left: keep(root.defaultSections.left),
                centre: keep(root.defaultSections.centre),
                right: keep(root.defaultSections.right)
            }
            root.barParked = hidden.slice()
            return
        }
        const v2 = raw.indexOf("v2|") === 0
        const parts = (v2 ? raw.slice(3) : raw).split(";")
        const cut = i => (parts[i] || "").split(",").filter(x => x !== "")
        let next = { left: cut(0), centre: cut(1), right: cut(2) }
        // 3.6 builds had a second bar, kept in parts 4-6. Its pills go back to
        // their factory seat, or the end of the right section.
        const orphans = [4, 5, 6].map(cut).reduce((a, b) => a.concat(b), [])
        for (const id of orphans) {
            const home = root.sectionIds.find(t => root.defaultSections[t].indexOf(id) !== -1) || "right"
            const at = root.defaultSections[home].indexOf(id)
            next[home].splice(at < 0 ? next[home].length : Math.min(at, next[home].length), 0, id)
        }
        if (orphans.length > 0) barWriteTimer.restart()
        // Before v2 there was nowhere to record a pill dragged off the bar, so
        // the old visibility field stands in for it.
        let parked = v2 ? cut(3) : root.hiddenPillList.slice()

        // A pill shipped after this string was written is in neither list, so
        // it takes its factory seat instead of hiding in Available for ever.
        const known = id => root.sectionIds.some(s => next[s].indexOf(id) !== -1)
        for (const s of root.sectionIds) {
            const shipped = root.defaultSections[s] || []
            for (let i = 0; i < shipped.length; i++) {
                const id = shipped[i]
                if (known(id) || parked.indexOf(id) !== -1) continue
                next[s].splice(Math.min(i, next[s].length), 0, id)
            }
        }
        root.barSections = next
        root.barParked = parked
    }

    readonly property var sectionIds: ["left", "centre", "right"]
    function barPills(section) { return root.barSections[section] || [] }

    function barSectionOf(id) {
        for (const s of root.sectionIds)
            if (root.barSections[s].indexOf(id) !== -1) return s
        return ""
    }

    // Drop `id` into `section` at `index`; section "" parks it as available.
    function moveBarPill(id, section, index) {
        const from = root.barSectionOf(id)
        let next = {}
        for (const s of root.sectionIds)
            next[s] = root.barSections[s].filter(x => x !== id)
        const placed = root.sectionIds.indexOf(section) !== -1
        if (placed) {
            let at = (index === undefined || index < 0) ? next[section].length : index
            // The index was read with the chip still in the row, so inside its
            // own section every slot past it is counted one too high.
            if (from === section && root.barSections[section].indexOf(id) < at) at--
            at = Math.max(0, Math.min(at, next[section].length))
            next[section].splice(at, 0, id)
        }
        root.barSections = next
        root.barParked = placed ? root.barParked.filter(x => x !== id)
                                : root.barParked.filter(x => x !== id).concat([id])
        barWriteTimer.restart()
    }

    function resetBarLayout() {
        let next = {}
        let shipped = []
        for (const s of root.sectionIds) {
            next[s] = (root.defaultSections[s] || []).slice()
            shipped = shipped.concat(next[s])
        }
        // Known pills the shipped arrangement has no seat for stay off the bar
        // (`window`); the rest lose their parked mark or the next load would
        // throw them out again.
        let known = root.barParked.slice()
        for (const s of root.sectionIds)
            known = known.concat(root.barSections[s])
        root.barSections = next
        root.barParked = known.filter((id, i) => shipped.indexOf(id) === -1
                                                 && known.indexOf(id) === i)
        barWriteTimer.restart()
    }


    // Writes the working copy back into Prefs a tick later.
    function write() { barWriteTimer.restart() }

    Timer {
        id: barWriteTimer
        interval: 0
        onTriggered: Prefs.barLayout = "v2|"
            + ["left", "centre", "right"].map(s => root.barSections[s].join(",")).join(";")
            + ";" + root.barParked.join(",")
    }
}
