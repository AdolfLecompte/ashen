import QtQuick

import "root:/services" as Services

// The system's one arrival for a panel body that does not stagger itself: its
// top-level pieces fade in and climb into place one after another, the same
// numbers every hand-wired panel uses (Sizes.stageOf / riseOf). A panel that
// sets `staged: true` is left alone; so is one with nothing to split.
//
// Pieces are found once, the first time the body is on screen -- before that
// every child reports itself invisible, because `visible` is the effective one.
Item {
    id: root

    // The loaded body root, and the card's content driver (0..1).
    property Item body: null
    property real amt: 0
    // False for a panel that staggers itself.
    property bool wanted: true

    // True once pieces were found: the card then stops fading the body as a block.
    property bool engaged: false
    property Item done: null

    visible: false

    onBodyChanged: { root.engaged = false; root.done = null }
    onAmtChanged: if (root.wanted && root.body && root.body !== root.done && root.amt > 0.02) root.engage()

    // Children that take part: sized, shown, and not a backdrop behind the rest.
    function pieces(it) {
        const out = []
        for (let i = 0; i < it.children.length; i++) {
            const c = it.children[i]
            const sized = (c.width > 1 || c.implicitWidth > 1) && (c.height > 1 || c.implicitHeight > 1)
            if (c.visible && c.z >= 0 && sized) out.push(c)
        }
        return out
    }
    // A body that is one container holding everything is split one level down.
    function pick(b) {
        let kids = root.pieces(b)
        for (let d = 0; d < 2 && kids.length === 1; d++) {
            const next = root.pieces(kids[0])
            if (next.length === 0) break
            kids = next
        }
        return kids
    }

    function engage() {
        const b = root.body
        root.done = b
        const targets = root.pick(b)
        if (targets.length === 0) return
        targets.forEach((it, i) => {
            // A piece that already animates its own opacity keeps it.
            if (it.opacity === 1) it.opacity = Qt.binding(() => Services.Sizes.stageOf(root.amt, i))
            const tr = rise.createObject(it, { idx: i })
            const all = []
            for (let k = 0; k < it.transform.length; k++) all.push(it.transform[k])
            all.push(tr)
            it.transform = all
        })
        root.engaged = true
    }

    Component {
        id: rise
        Translate {
            property int idx: 0
            y: Services.Sizes.riseOf(root.amt, idx)
        }
    }
}
