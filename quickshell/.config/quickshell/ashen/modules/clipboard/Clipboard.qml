import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Widgets
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls

import "root:/modules/widgets" as Widgets
import "root:/services" as Services

Scope {
    id: root

    PanelWindow {
        id: win
        // The silences of this panel, each picked once rather than on every
        // keystroke -- a line rewriting itself as you type reads as a list
        // still searching.
        property string emptyLine: Services.Voice.pick("clipboard.empty")
        property string noShotsLine: Services.Voice.pick("clipboard.noShots")
        property string missLine: Services.Voice.pick("search.noMatch")
        anchors { top: true; left: true; right: true; bottom: true }
        screen: Services.Screens.active
        exclusionMode: ExclusionMode.Ignore
        color: "transparent"
        // Everything but the bar's strip: a click on a pill has to reach it,
        // or changing panels costs two. See widgets/ShellMask.qml.
        mask: Widgets.ShellMask { winW: win.width; winH: win.height; keepRect: card.restRect }
        // stays mapped through the close animation, so the exit plays in reverse
        readonly property bool shown: Services.AppState.clipboardVisible
        visible: shown || closeDelay.running
        onShownChanged: {
            if (!shown) { closeDelay.restart(); return }
            win.refresh()
            focusArm.restart()
        }
        Timer { id: closeDelay; interval: card.closeMs }
        // The surface is not on screen the frame the flag flips, and focusing a
        // field on an unmapped window does nothing.
        Timer {
            id: focusArm
            interval: Services.Sizes.panelArmMs + 40
            onTriggered: if (card.bodyItem && card.bodyItem.focusItem)
                             card.bodyItem.focusItem.forceActiveFocus()
        }

        WlrLayershell.keyboardFocus: shown ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

        // What cliphist remembers, and what the user pinned. A pin is a file of
        // its own, not a cliphist id: the history rotates and de-duplicates, and
        // a pin has to outlive both.
        property var history: []
        property var pins: []
        readonly property string pinDir: Services.Paths.state + "/clip-pins"

        // Order of the "All" list. Pins are not mixed into the history
        // timeline: they open the list, so the things you chose to keep are
        // never the ones you scroll for.
        function allOrder(pinned, recent) {
            // TODO(human): decide how pinned and recent entries interleave in "All".
            return pinned.concat(recent)
        }
        readonly property var entries: win.allOrder(win.pins, win.history)

        property string searchText: ""
        property int selectedIndex: 0

        readonly property var tabNames: ["All", "Pinned", "Text", "Images"]
        property string activeTab: "All"
        readonly property int imageCount: entries.filter(e => e.isImage).length
        readonly property int textCount: entries.length - imageCount
        readonly property int pinCount: pins.length
        readonly property bool onImages: activeTab === "Images"
        // The grid lays tiles three across, so up/down has to jump a row.
        readonly property int gridCols: 3

        function inTab(e) {
            switch (activeTab) {
            case "Pinned": return e.pinned
            case "Text": return !e.isImage
            case "Images": return e.isImage
            default: return true
            }
        }
        property var filtered: {
            let list = entries.filter(win.inTab)
            if (searchText.length === 0) return list
            return list.filter(e => Services.Search.matches(e.preview, searchText))
        }

        function refresh() {
            listProc.running = true
            pinListProc.running = true
        }

        Process {
            id: listProc
            command: ["sh", "-c", "cliphist list"]
            running: false
            stdout: StdioCollector {
                onStreamFinished: {
                    let lines = text.split("\n").filter(l => l.length > 0)
                    win.history = lines.slice(0, 50).map(line => {
                        let tabIdx = line.indexOf("\t")
                        let id = tabIdx >= 0 ? line.substring(0, tabIdx) : line
                        let preview = tabIdx >= 0 ? line.substring(tabIdx + 1) : line
                        let isImg = preview.indexOf("binary data") !== -1
                        return { fullLine: line, id: id, preview: preview, isImage: isImg, thumbPath: "", pinned: false, file: "" }
                    })
                    win.selectedIndex = 0
                    win.loadThumbnails()
                }
            }
        }

        // One line per pin, newest first: "<file>\t<first 400 chars of a text pin>".
        // The file name is a millisecond stamp plus .txt or .png, so it never
        // needs quoting.
        Process {
            id: pinListProc
            running: false
            command: ["sh", "-c",
                'd="$1"; mkdir -p "$d"; ls -1t "$d" | while read -r n; do '
                + 'case "$n" in *.png) printf "%s\\t\\n" "$n";; '
                + '*) printf "%s\\t" "$n"; head -c 400 "$d/$n" | tr "\\n\\t\\r" "   "; printf "\\n";; esac; done',
                "sh", win.pinDir]
            stdout: StdioCollector {
                onStreamFinished: {
                    win.pins = text.split("\n").filter(l => l.length > 0).map(line => {
                        const t = line.indexOf("\t")
                        const file = line.substring(0, t)
                        const isImg = file.endsWith(".png")
                        return { fullLine: "", id: "pin:" + file, file: file, pinned: true, isImage: isImg,
                                 preview: isImg ? "pinned image" : line.substring(t + 1),
                                 thumbPath: isImg ? win.pinDir + "/" + file : "" }
                    })
                    win.selectedIndex = 0
                }
            }
        }

        Process { id: copyProc; running: false }
        Process { id: deleteProc; running: false }
        Process { id: pinProc; running: false; onExited: pinListProc.running = true }
        Process {
            id: wipeProc
            command: ["sh", "-c", "cliphist wipe"]
            running: false
            onExited: win.refresh()
        }

        Process {
            id: thumbProc
            running: false
            onExited: {
                win.history = win.history.map(e => {
                    if (!e.isImage) return e
                    return Object.assign({}, e, { thumbPath: "/tmp/ashen_clip_thumbs/" + e.id + ".png" })
                })
            }
        }

        function loadThumbnails() {
            let imageIds = win.history.filter(e => e.isImage).map(e => e.id)
            if (imageIds.length === 0) return
            // The ids travel as an argv entry, never through the shell's
            // parser. Base64 was only ever a way to survive that parser, and
            // Qt.btoa is deprecated -- same route Notifications took.
            thumbProc.command = ["sh", "-c",
                "mkdir -p /tmp/ashen_clip_thumbs && for id in $1; do cliphist decode \"$id\" > /tmp/ashen_clip_thumbs/\"$id\".png 2>/dev/null; done",
                "sh", imageIds.join(" ")
            ]
            thumbProc.running = true
        }

        function copySelected() {
            if (filtered.length === 0) return
            let e = filtered[Math.min(selectedIndex, filtered.length - 1)]
            if (e.pinned)
                copyProc.command = ["sh", "-c",
                    'f="$1/$2"; case "$2" in *.png) wl-copy -t image/png < "$f";; *) wl-copy < "$f";; esac',
                    "sh", win.pinDir, e.file]
            else
                copyProc.command = ["sh", "-c",
                                    "printf %s \"$1\" | cliphist decode | wl-copy", "sh", e.id]
            copyProc.running = true
            Services.AppState.clipboardVisible = false
        }

        // Pins an entry from the history, or unpins one that already is.
        function togglePin(entry) {
            if (pinProc.running) return
            if (entry.pinned) {
                pinProc.command = ["rm", "-f", win.pinDir + "/" + entry.file]
                win.pins = win.pins.filter(p => p.file !== entry.file)
            } else {
                pinProc.command = ["sh", "-c",
                    'mkdir -p "$1" && printf %s "$2" | cliphist decode > "$1/$3"',
                    "sh", win.pinDir, entry.id, Date.now() + (entry.isImage ? ".png" : ".txt")]
            }
            pinProc.running = true
        }

        function deleteEntry(entry) {
            if (entry.pinned) { togglePin(entry); return }
            deleteProc.command = ["sh", "-c",
                                  "printf %s \"$1\" | cliphist delete", "sh", entry.fullLine]
            deleteProc.running = true
            win.history = win.history.filter(e => e.id !== entry.id)
        }

        function moveSelection(dir) {
            if (filtered.length === 0) return
            selectedIndex = Math.max(0, Math.min(filtered.length - 1, selectedIndex + dir))
            card.bodyItem.gridItem.positionViewAtIndex(selectedIndex, GridView.Contain)
        }

        function setTab(name) {
            if (win.activeTab === name) return
            win.pendingTab = name
            win.selectedIndex = 0
        }
        // What the list is showing; it turns over halfway through the slide,
        // while nothing is legible.
        property string pendingTab: "All"
        readonly property real listOpacity: listSlide.fade
        Widgets.SlideSwap {
            id: listSlide
            axis: "horizontal"
            index: win.tabNames.indexOf(win.pendingTab)
            onCommit: win.activeTab = win.pendingTab
        }

        MouseArea {
            anchors.fill: parent
            z: -1
            // Off while the panel is closing: the window stays mapped for the
            // animation, and a live dismiss layer ate the next click.
            enabled: Services.AppState.clipboardVisible
            onClicked: Services.AppState.clipboardVisible = false
        }

        // No capsule since the utility pill went: this panel arrives from the
        // screen edge. The rect is still read while that is decided, so it is a
        // zero rect and not null -- reading .cx off null throws four times a frame.
        readonly property string srcEdge: Services.Sizes.overlayEdge
        readonly property var chipRect: ({ cx: 0, cy: 0, w: 44, h: 44 })
        readonly property real openXCalc: srcEdge === "" ? NaN
            : srcEdge === "left" ? Services.Sizes.panelTop
            : srcEdge === "right" ? win.width - card.openW - Services.Sizes.panelTop
            : (win.width - card.openW) / 2
        readonly property real openYCalc: srcEdge === "" ? NaN
            : srcEdge === "top" ? Math.max(68, Services.Sizes.marginTop + 18)
            : srcEdge === "bottom" ? win.height - card.openH - Math.max(68, Services.Sizes.marginBottom + 18)
            : (win.height - card.openH) / 2

        Widgets.PanelHost {
            id: card
            shown: win.shown
            // Each piece fades and climbs in on its own beat (card.stage / riseOf).
            staged: true
            sourceEdge: win.srcEdge
            openXOverride: win.openXCalc
            openYOverride: win.openYCalc

            pillCX: win.chipRect.cx
            pillCY: win.chipRect.cy
            pillW: win.chipRect.w
            pillH: win.chipRect.h

            openW: Math.min(980, win.width - 80)
            openH: Math.min(560, win.height - 120)
            cardRadius: 22

            // Sections of one panel: a single accent that TRAVELS between
            // them, no box per row. See docs/DESIGN.md.
            component TabRow: Item {
                id: tab
                property string name: ""
                property string label: ""
                property string glyph: ""
                property int count: 0
                readonly property bool active: win.activeTab === tab.name
                readonly property color fg: active
                    ? Services.Colors.accentText
                    : (tabHover.containsMouse ? Services.Colors.snow : Services.Colors.mist)

                height: 34
                implicitWidth: tabInner.implicitWidth + 24

                RowLayout {
                    id: tabInner
                    anchors.fill: parent
                    anchors.leftMargin: 12
                    anchors.rightMargin: 12
                    spacing: 10
                    Text {
                        textFormat: Text.PlainText
                        text: tab.glyph
                        color: tab.fg
                        font.pixelSize: 16
                        font.family: "Material Symbols Rounded"
                        Behavior on color { Widgets.ColorAnim { speed: Services.Sizes.msMicro } }
                    }
                    Text {
                        textFormat: Text.PlainText
                        text: tab.label
                        color: tab.fg
                        font.pixelSize: Services.Sizes.fsBody
                        font.bold: true
                        font.family: Services.Sizes.font
                        Behavior on color { Widgets.ColorAnim { speed: Services.Sizes.msMicro } }
                    }
                    Text {
                        textFormat: Text.PlainText
                        text: tab.count
                        color: tab.fg
                        opacity: 0.7
                        font.pixelSize: 11
                        font.family: Services.Sizes.font
                        Behavior on color { Widgets.ColorAnim { speed: Services.Sizes.msMicro } }
                    }
                }

                MouseArea {
                    id: tabHover
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: win.setTab(tab.name)
                }
            }

            pillKey: "clipboard"
            restSide: "center"

            body: Component {
                Item {
                    // What takes the keyboard once the card is on screen.
                    readonly property Item focusItem: searchBox.focusItem
                    readonly property Item gridItem: grid

                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: 18
                        spacing: 12

                        // ── Top: what you are looking at, and what you are
                        // looking for. The tabs cost a pill's width up here
                        // and the entries get the whole card.
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 12
                            opacity: card.stage(0)
                            transform: Translate { y: card.riseOf(0) }

                            Rectangle {
                                id: tabsPill
                                Layout.preferredWidth: tabsRow.implicitWidth + 8
                                Layout.preferredHeight: 42
                                radius: 12
                                color: Services.Colors.surfacePill

                                // One accent for all the tabs, and it travels. See
                                // docs/DESIGN.md.
                                readonly property Item activeItem:
                                    win.activeTab === "Pinned" ? pinnedTab
                                    : win.activeTab === "Text" ? textTab
                                    : win.activeTab === "Images" ? imagesTab : allTab
                                Rectangle {
                                    x: tabsRow.x + tabsPill.activeItem.x
                                    y: 4
                                    width: tabsPill.activeItem.width
                                    height: parent.height - 8
                                    radius: Services.Sizes.innerR
                                    color: Services.Colors.ghost
                                    gradient: Services.Prefs.useGradients ? Services.Colors.accentGradient : null
                                    Behavior on x { Widgets.Anim { speed: Services.Sizes.msPronounced } }
                                    Behavior on width { Widgets.Anim {} }
                                }

                                Row {
                                    id: tabsRow
                                    x: 4
                                    y: 4
                                    height: parent.height - 8
                                    spacing: 2
                                    TabRow {
                                        id: allTab
                                        anchors.verticalCenter: parent.verticalCenter
                                        name: "All"
                                        label: Services.I18n.t("clipboard.all")
                                        glyph: "\ue9b0"
                                        count: win.entries.length
                                    }
                                    TabRow {
                                        id: pinnedTab
                                        anchors.verticalCenter: parent.verticalCenter
                                        name: "Pinned"
                                        label: Services.I18n.t("clipboard.pinned")
                                        glyph: "\uf10d"
                                        count: win.pinCount
                                    }
                                    TabRow {
                                        id: textTab
                                        anchors.verticalCenter: parent.verticalCenter
                                        name: "Text"
                                        label: Services.I18n.t("clipboard.text")
                                        glyph: "\ue14d"
                                        count: win.textCount
                                    }
                                    TabRow {
                                        id: imagesTab
                                        anchors.verticalCenter: parent.verticalCenter
                                        name: "Images"
                                        label: Services.I18n.t("clipboard.images")
                                        glyph: "\ue3f4"
                                        count: win.imageCount
                                    }
                                }
                            }

                            Widgets.SearchField {
                                id: searchBox
                                cornerR: 12
                                Layout.fillWidth: true
                                Layout.preferredHeight: 42
                                placeholder: win.onImages ? Services.I18n.t("clipboard.searchImages") : Services.I18n.t("clipboard.searchText")
                                trailing: Services.I18n.t(win.filtered.length === 1 ? "clipboard.item" : "clipboard.items", { n: win.filtered.length })
                                onTextChanged: { win.searchText = text; win.selectedIndex = 0 }
                                onAccepted: win.copySelected()
                                onEscaped: Services.AppState.clipboardVisible = false
                                // On the grid the arrows move by a row, not by one
                                // tile, or the selection crawls sideways.
                                onStepped: (dy, dx) => win.moveSelection(dy * win.gridCols + dx)
                            }

                            // Wipe: the far end of the same bar, where a
                            // destructive button is out of the way of the tabs
                            // you are actually aiming at. History only: pins stay.
                            Rectangle {
                                Layout.preferredWidth: 42
                                Layout.preferredHeight: 42
                                radius: 12
                                color: Services.Colors.fillInset
                                scale: Services.Sizes.hoverScale(wipeHover.containsMouse, wipeHover.pressed)
                                Behavior on scale { NumberAnimation { duration: Services.Sizes.pillHoverMs; easing.type: Services.Sizes.easeOut } }

                                Text {
                                    textFormat: Text.PlainText
                                    anchors.centerIn: parent
                                    text: "\ue0b8"
                                    color: wipeHover.containsMouse ? Services.Colors.snow : Services.Colors.mist
                                    font.pixelSize: 18
                                    font.family: "Material Symbols Rounded"
                                    Behavior on color { Widgets.ColorAnim { speed: Services.Sizes.msMicro } }
                                }

                                MouseArea {
                                    id: wipeHover
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: wipeProc.running = true
                                }
                            }
                        }

                        // Nothing to show: say so rather than leaving a hole where
                        // the list would be.
                        Text {
                            textFormat: Text.PlainText
                            visible: win.filtered.length === 0
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            opacity: card.stage(1)
                            transform: Translate { y: card.riseOf(1) }
                            text: win.searchText.length > 0 ? win.missLine
                                 : win.activeTab === "Pinned" ? Services.I18n.t("clipboard.noPins")
                                 : win.onImages ? win.noShotsLine : win.emptyLine
                            color: Services.Colors.ash
                            font.pixelSize: 12
                            font.family: Services.Sizes.font
                            horizontalAlignment: Text.AlignHCenter
                            verticalAlignment: Text.AlignVCenter
                        }

                        // ── One wall for everything: text tiles show their first
                        // few lines, captures show the picture. A row 900 px wide
                        // held one elided line and a lot of nothing.
                        GridView {
                            id: grid
                            opacity: card.stage(1) * win.listOpacity
                            transform: [
                                Translate { y: card.riseOf(1) },
                                Translate { x: listSlide.offX }
                            ]
                            visible: win.filtered.length > 0
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            model: win.filtered
                            clip: true
                            cellWidth: width / win.gridCols
                            cellHeight: 132
                            ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded; width: 4 }

                            delegate: Item {
                                id: tile
                                required property var modelData
                                required property int index
                                width: grid.cellWidth
                                height: grid.cellHeight

                                Rectangle {
                                    anchors.fill: parent
                                    anchors.margins: 4
                                    radius: 12
                                    color: tile.index === win.selectedIndex ? Services.Colors.fillRest
                                                                            : Services.Colors.fillInset
                                    Behavior on color { Widgets.ColorAnim { speed: Services.Sizes.msInstant } }

                                    Text {
                                        textFormat: Text.PlainText
                                        visible: !tile.modelData.isImage
                                        anchors.fill: parent
                                        anchors.margins: 12
                                        // Clear of the pin badge a pinned tile always wears.
                                        anchors.rightMargin: tile.modelData.pinned ? 34 : 14
                                        text: tile.modelData.preview
                                        color: Services.Colors.snow
                                        font.pixelSize: 11
                                        font.family: Services.Sizes.font
                                        wrapMode: Text.WrapAtWordBoundaryOrAnywhere
                                        elide: Text.ElideRight
                                        maximumLineCount: 5
                                        lineHeight: 1.2
                                    }

                                    ClippingRectangle {
                                        visible: tile.modelData.isImage
                                        anchors.fill: parent
                                        anchors.margins: 6
                                        radius: 9
                                        color: Services.Colors.fillLine

                                        Image {
                                            anchors.fill: parent
                                            source: tile.modelData.thumbPath !== "" ? "file://" + tile.modelData.thumbPath : ""
                                            fillMode: Image.PreserveAspectCrop
                                            visible: tile.modelData.thumbPath !== "" && status === Image.Ready
                                            asynchronous: true
                                            // The path is reused as entries come
                                            // and go, so a cached frame would show
                                            // the previous capture.
                                            cache: false
                                        }
                                        Text {
                                            textFormat: Text.PlainText
                                            anchors.centerIn: parent
                                            text: "\ue3f4"
                                            color: Services.Colors.ghost
                                            font.pixelSize: 24
                                            font.family: "Material Symbols Rounded"
                                            visible: tile.modelData.thumbPath === ""
                                        }
                                    }

                                    // Delete, then pin to its left. Their own hover
                                    // counts: they cover the tile's MouseArea, so
                                    // reaching for one used to make it fade away.
                                    Widgets.IconButton {
                                        id: tileDel
                                        size: 24
                                        glyph: "\ue5cd"
                                        anchors.right: parent.right
                                        anchors.top: parent.top
                                        anchors.margins: 6
                                        opacity: tileHover.containsMouse || tileDel.hovered || tilePin.hovered ? 1 : 0
                                        visible: opacity > 0.01
                                        Behavior on opacity { Widgets.Anim { speed: Services.Sizes.msMicro } }
                                        onActivated: win.deleteEntry(tile.modelData)
                                    }
                                    Widgets.IconButton {
                                        id: tilePin
                                        size: 24
                                        glyph: "\uf10d"
                                        anchors.right: tileDel.left
                                        anchors.rightMargin: 2
                                        anchors.top: parent.top
                                        anchors.topMargin: 6
                                        // A pinned tile always shows its pin.
                                        opacity: tile.modelData.pinned || tileHover.containsMouse || tileDel.hovered || tilePin.hovered ? 1 : 0
                                        visible: opacity > 0.01
                                        Behavior on opacity { Widgets.Anim { speed: Services.Sizes.msMicro } }
                                        onActivated: win.togglePin(tile.modelData)
                                    }

                                    MouseArea {
                                        id: tileHover
                                        anchors.fill: parent
                                        z: -1
                                        cursorShape: Qt.PointingHandCursor
                                        hoverEnabled: true
                                        onEntered: win.selectedIndex = tile.index
                                        onClicked: win.copySelected()
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
