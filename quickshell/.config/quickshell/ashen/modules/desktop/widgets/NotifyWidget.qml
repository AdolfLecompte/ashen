import QtQuick

import "root:/modules/desktop"
import "root:/modules/widgets" as Widgets
import "root:/services" as Services
import "root:/modules/ui" as UI

// The last few things that asked for you. It reads the same history the panel
// does, so dismissing one there takes it off the wallpaper too.
DesktopWidget {
    id: root
    wid: "notify"
    // Unfolding eases the plate in one motion instead of stepping the grid.
    easeSize: true


    readonly property var log: Services.Notifications.history || []
    readonly property var topApps: {
        const n = {}
        for (const e of root.log) { const a = e.appName || "?"; n[a] = (n[a] || 0) + 1 }
        return Object.keys(n).map(a => ({ app: a, n: n[a] })).sort((x, y) => y.n - x.n).slice(0, 3)
    }

    // "just now", "12m", "3h", "2d" -- a notification's age is the only part of
    // its time anyone reads.
    function ago(ms) {
        const d = Math.max(0, Date.now() - ms)
        const m = Math.floor(d / 60000)
        if (m < 1) return "now"
        if (m < 60) return m + "m"
        const h = Math.floor(m / 60)
        if (h < 24) return h + "h"
        return Math.floor(h / 24) + "d"
    }
    // Ticks once a minute so those ages do not freeze at whatever they were
    // when the widget was built.
    property int agoTick: 0
    Timer {
        running: root.live
        interval: 60000
        repeat: true
        onTriggered: root.agoTick++
    }

    component Line: Item {
        id: ln
        property var entry: null
        implicitWidth: 340
        implicitHeight: 42
        scale: Services.Sizes.hoverScale(lineArea.containsMouse, lineArea.pressed)
        Behavior on scale { UI.Anim { speed: Services.Sizes.pillHoverMs } }

        // A press opens what it was about; hovering offers to drop it.
        MouseArea {
            id: lineArea
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: if (ln.entry) Services.Notifications.activateFromHistory(ln.entry.id)
        }

        // The sender's own icon where there is one; its first letter otherwise.
        Rectangle {
            id: badge
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            width: 30
            height: 30
            radius: Services.Sizes.innerR
            color: Services.Colors.fillLine

            Image {
                id: shot
                anchors.fill: parent
                anchors.margins: 5
                source: ln.entry ? (ln.entry.image || ln.entry.icon || "") : ""
                fillMode: Image.PreserveAspectFit
                asynchronous: true
                visible: status === Image.Ready
            }
            Text {
                textFormat: Text.PlainText
                anchors.centerIn: parent
                visible: shot.status !== Image.Ready
                text: ln.entry && ln.entry.appName ? ln.entry.appName.charAt(0).toUpperCase() : "?"
                color: Services.Colors.ghost
                font.pixelSize: Services.Sizes.fsInput
                font.bold: true
                font.family: Services.Sizes.font
            }
        }

        Column {
            anchors.left: badge.right
            anchors.leftMargin: 10
            anchors.right: age.left
            anchors.rightMargin: 8
            anchors.verticalCenter: parent.verticalCenter
            spacing: 1

            Text {
                textFormat: Text.PlainText
                width: parent.width
                text: ln.entry ? (ln.entry.summary || ln.entry.appName || "") : ""
                color: Services.Colors.snow
                font.pixelSize: Services.Sizes.fsBody
                font.bold: true
                font.family: Services.Sizes.font
                elide: Text.ElideRight
            }
            Text {
                textFormat: Text.PlainText
                width: parent.width
                text: ln.entry ? (ln.entry.body || ln.entry.appName || "") : ""
                color: Services.Colors.mist
                font.pixelSize: Services.Sizes.fsMeta
                font.family: Services.Sizes.font
                elide: Text.ElideRight
                // The body arrives with the sender's own line breaks in it,
                // and one line is all there is room for.
                maximumLineCount: 1
            }
        }

        Text {
            textFormat: Text.PlainText
            id: age
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.topMargin: 4
            visible: !lineArea.containsMouse && !dropArea.containsMouse
            text: {
                root.agoTick
                return ln.entry ? root.ago(ln.entry.timestamp) : ""
            }
            color: Services.Colors.ash
            font.pixelSize: Services.Sizes.fsMeta
            font.family: Services.Sizes.font
        }
        Text {
            textFormat: Text.PlainText
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            visible: lineArea.containsMouse || dropArea.containsMouse
            text: "\ue5cd"
            color: dropArea.containsMouse ? Services.Colors.snow : Services.Colors.mist
            font.pixelSize: 16
            font.family: "Material Symbols Rounded"
            MouseArea {
                id: dropArea
                anchors.fill: parent
                anchors.margins: -6
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: if (ln.entry) Services.Notifications.removeById(ln.entry.id)
            }
        }
    }

    // Picked when the history actually empties, never per frame: a line that
    // changed under your eyes would read as a list still moving.
    property string quietLine: Services.Voice.pick("notify.empty")
    onLogChanged: if (root.log.length === 0) root.quietLine = Services.Voice.pick("notify.empty")
    // The language's own bank lands after the widget: without this the English
    // line picked first stays on screen in every other language.
    Connections {
        target: Services.Voice
        function onBankChanged() { root.quietLine = Services.Voice.pick("notify.empty") }
    }

    // Nothing waiting is worth saying plainly rather than drawing an empty box.
    component Quiet: Item {
        implicitWidth: 340
        implicitHeight: 46
        Row {
            anchors.centerIn: parent
            spacing: 8
            Text {
                textFormat: Text.PlainText
                anchors.verticalCenter: parent.verticalCenter
                text: "\ue86c"
                color: Services.Colors.ghost
                font.pixelSize: 20
                font.family: "Material Symbols Rounded"
            }
            Text {
                textFormat: Text.PlainText
                anchors.verticalCenter: parent.verticalCenter
                text: root.quietLine
                color: Services.Colors.mist
                font.pixelSize: Services.Sizes.fsBody
                font.family: Services.Sizes.font
            }
        }
    }


    // Pressing the cap folds the list out: more of it, or -- with nothing
    // waiting -- a little drawing to keep the quiet company. Picked on the
    // opening, never per frame.
    property bool unfolded: false
    property var sprite: []
    onUnfoldedChanged: if (root.unfolded) root.sprite = Services.Sprites.pick("empty")
    Connections {
        target: Services.Sprites
        function onBankChanged() { if (root.unfolded && root.sprite.length === 0) root.sprite = Services.Sprites.pick("empty") }
    }

    // No spacing: the folds open from 0, and a spaced Column adds its gap the
    // moment one turns visible -- 8 px popping in under the eased plate.
    component List_: Column {
        spacing: 0
        Item {
            implicitWidth: 340
            implicitHeight: 18
            WidgetHead {
                anchors.left: parent.left
                anchors.right: clearAll.left
                anchors.rightMargin: 6
                anchors.verticalCenter: parent.verticalCenter
                glyph: "\ue7f4"
                name: Services.I18n.t("widget.notifications")
                note: root.log.length
            }
            Text {
                textFormat: Text.PlainText
                id: clearAll
                anchors.right: chevron.left
                anchors.rightMargin: root.log.length > 0 ? 10 : 0
                anchors.verticalCenter: parent.verticalCenter
                // Empty rather than hidden: no width left behind next to the chevron.
                text: root.log.length > 0 ? "\ue0b8" : ""
                color: clearArea.containsMouse ? Services.Colors.snow : Services.Colors.ghost
                font.pixelSize: 16
                font.family: "Material Symbols Rounded"
                z: 1
                MouseArea {
                    id: clearArea
                    anchors.fill: parent
                    anchors.margins: -4
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Services.Notifications.clearAll()
                }
            }
            Text {
                textFormat: Text.PlainText
                id: chevron
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                text: "\ue5cf"
                color: capArea.containsMouse || root.unfolded ? Services.Colors.snow : Services.Colors.ghost
                font.pixelSize: 16
                font.family: "Material Symbols Rounded"
                rotation: root.unfolded ? 180 : 0
                Behavior on rotation { UI.Anim { speed: Services.Sizes.msMicro } }
            }
            MouseArea {
                id: capArea
                anchors.fill: parent
                anchors.margins: -4
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.unfolded = !root.unfolded
            }
        }
        Column {
            topPadding: 8
            spacing: 8
            visible: root.log.length > 0
            Repeater {
                model: Math.min(3, root.log.length)
                Line { entry: root.log[index]; required property int index }
            }
        }
        // The next three, folding out under the first ones.
        Item {
            id: more
            property real amt: root.unfolded ? 1 : 0
            Behavior on amt { UI.Anim { speed: Services.Sizes.msPanel } }
            readonly property int extra: Math.max(0, Math.min(6, root.log.length) - 3)
            implicitWidth: 340
            readonly property real full: more.extra > 0 ? moreCol.implicitHeight + 8 : 0
            implicitHeight: more.full * more.amt
            clip: true
            Column {
                id: moreCol
                y: 8
                spacing: 8
                opacity: more.amt
                Repeater {
                    model: more.extra
                    Line { entry: root.log[index + 3]; required property int index }
                }
            }
        }
        Binding { target: root; property: "foldH"; value: more.implicitHeight + art.implicitHeight }
        Binding {
            target: root; property: "foldTo"
            value: root.unfolded ? more.full + (root.log.length === 0 ? art.full : 0) : 0
        }
        // The drawing, folding out above the quiet line.
        Item {
            id: art
            property real amt: root.unfolded && root.log.length === 0 ? 1 : 0
            Behavior on amt { UI.Anim { speed: Services.Sizes.msPanel } }
            implicitWidth: 340
            readonly property real full: pix.implicitHeight + 16
            implicitHeight: art.full * art.amt
            clip: true
            Widgets.PixelArt {
                id: pix
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.bottom: parent.bottom
                rows: root.sprite
                opacity: art.amt
            }
        }
        Item {
            visible: root.log.length === 0
            implicitWidth: 340
            implicitHeight: quiet.implicitHeight + 8
            Quiet { id: quiet; y: 8 }
        }
    }

    // Just how many, for a desktop that wants the number and not the news.
    component Count: Column {
        spacing: -6
        Text {
            textFormat: Text.PlainText
            text: root.log.length
            color: Services.Colors.snow
            font.pixelSize: 72
            font.bold: true
            font.family: Services.Sizes.font
        }
        Text {
            textFormat: Text.PlainText
            text: Services.I18n.t(root.log.length === 1 ? "widget.notification" : "widget.notifications")
            color: Services.Colors.mist
            font.pixelSize: Services.Sizes.fsCaption
            font.letterSpacing: 1.6
            font.family: Services.Sizes.font
            topPadding: 10
            bottomPadding: 14
        }
        // Who is asking the most.
        Repeater {
            model: root.topApps
            delegate: Item {
                required property var modelData
                width: 180
                // 20 px a row once the Column's -6 has been taken off.
                height: 26
                Text {
                    textFormat: Text.PlainText
                    width: parent.width - 40
                    text: modelData.app
                    color: Services.Colors.snow
                    font.pixelSize: Services.Sizes.fsMeta
                    font.family: Services.Sizes.font
                    elide: Text.ElideRight
                }
                Text {
                    textFormat: Text.PlainText
                    anchors.right: parent.right
                    text: modelData.n
                    color: Services.Colors.ghost
                    font.pixelSize: Services.Sizes.fsMeta
                    font.bold: true
                    font.family: Services.Sizes.font
                }
            }
        }
    }

    Component { id: listShape; List_ {} }
    Component { id: countShape; Count {} }

    Loader {
        sourceComponent: root.style === "count" ? countShape : listShape
    }
}
