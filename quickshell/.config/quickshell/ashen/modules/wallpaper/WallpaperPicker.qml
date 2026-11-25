import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import QtQuick
import Qt5Compat.GraphicalEffects

import "root:/modules/widgets" as Widgets
import "root:/services" as Services
import "root:/modules/ui" as UI

Scope {
    id: root

    PanelWindow {
        id: win
        anchors { top: true; left: true; right: true; bottom: true }
        screen: Services.Screens.active
        exclusionMode: ExclusionMode.Ignore
        color: "transparent"
        // Everything but the bar's strip: a click on a pill has to reach it,
        // or changing panels costs two. See widgets/ShellMask.qml.
        mask: Widgets.ShellMask { winW: win.width; winH: win.height; keepRect: card.restRect }
        // stays mapped through the close animation, so the exit plays in reverse
        readonly property bool shown: Services.Panels.wallpaperVisible
        visible: shown || closeDelay.running
        // holdMs, not closeMs: unmapped on the last beat of the fade, the
        // carousel was still half there and vanished in one frame.
        Timer { id: closeDelay; interval: card.holdMs }

        WlrLayershell.keyboardFocus: shown ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

        // Every file found, unfiltered
        property var allWallpapers: []
        property bool scanned: false

        // Path of the wallpaper actually on screen (written by ashen-wallpaper.sh),
        // so the picker can open centred on it instead of at the far left.
        property string currentWallpaperPath: ""

        // Which screen the next pick lands on, by output NAME because that is
        // what awww and mpvpaper take. Empty means all of them, and that is
        // where every opening starts.
        property string targetOutput: ""
        // The same screen as the layout knows it: a description, because a port
        // name moves between reboots. See Displays.keyFor.
        readonly property string targetKey: win.targetOutput === ""
            ? "" : Services.Displays.keyFor(win.targetOutput)
        // What the chosen screen is wearing right now.
        function targetWallpaper() {
            return win.targetOutput === "" ? win.currentWallpaperPath
                                           : Services.Wallpaper.forKey(win.targetKey)
        }
        // Point the carousel at the newly chosen screen's own wallpaper.
        function retarget(name) {
            win.targetOutput = name
            win.positionAtCurrent()
        }

        // "static" = png/jpg/jpeg/webp (awww) | "animated" = gif (awww) + mp4/webm/mkv/mov (mpvpaper)
        property string category: "static"

        function isAnimated(p) {
            let l = p.toLowerCase()
            return l.endsWith(".gif") || l.endsWith(".mp4") || l.endsWith(".webm")
                || l.endsWith(".mkv") || l.endsWith(".mov")
        }
        function isVideo(p) {
            let l = p.toLowerCase()
            return l.endsWith(".mp4") || l.endsWith(".webm") || l.endsWith(".mkv") || l.endsWith(".mov")
        }

        // Every card reads the cached thumb: videos cannot be decoded by
        // Image at all, and a 4K png costs a full decode per card otherwise.
        function previewFor(p) {
            let name = p.split("/").pop()
            return "file://" + Quickshell.env("HOME") + "/.cache/ashen_wall_thumbs/" + name + ".jpg"
        }
        // Fallback while the thumb is still being written (first run).
        function originalFor(p) {
            return isVideo(p) ? "" : "file://" + p
        }

        // `category` is the tab you pressed; `shownCategory` is what the
        // carousel is showing. It turns over halfway through the slide, while
        // nothing is legible. Assigned, never bound: a binding would track the
        // tab live and the cards would swap under the animation.
        property string shownCategory: "static"
        // True while the picker places the category itself.
        property bool settling: false
        // What the search box holds. The picker opens with it empty every time:
        // a filter you cannot see the reason for is a picker that lost half your
        // wallpapers.
        property string query: ""
        function matches(p) {
            return win.query === ""
                || Services.Search.matches(p.split("/").pop(), win.query)
        }

        readonly property var wallpapers: allWallpapers.filter(p =>
            (shownCategory === "animated" ? isAnimated(p) : !isAnimated(p)) && win.matches(p))
        // Counted through the search too, or the tab promises wallpapers the
        // carousel is no longer willing to show.
        readonly property int animatedCount: allWallpapers.filter(p => isAnimated(p) && win.matches(p)).length
        readonly property int staticCount: allWallpapers.filter(p => !isAnimated(p) && win.matches(p)).length

        property int currentIndex: 0
        // Portrait cards: tall enough that the picture inside can slide
        // behind the frame without the crop turning into a letterbox.
        readonly property real skew: -0.07
        readonly property real cardH: Math.min(460, height * 0.46)
        // cardW is the pitch of the carousel, not the card: the front one
        // widens to cardWide and the rest sit at cardNarrow.
        // The pitch is the narrow card plus the gap; the widening in the
        // middle is paid for by pushing its neighbours aside (slot.shift), so
        // the gap reads the same everywhere. A fixed pitch alone left a wide
        // hole out at the sides and a tight one in the middle.
        readonly property real cardGap: 16
        readonly property real cardNarrow: 258
        readonly property real cardW: cardNarrow + cardGap

        // The card you are choosing is as wide as its picture is: a frame cut
        // to the image's own shape crops nothing, so the wallpaper is shown
        // WHOLE instead of through a portrait slot. The neighbours stay narrow
        // strips -- that contrast is what says which one you are on.
        //
        // The shape is read off the thumbnails as they decode (they are scaled
        // preserving aspect, so a thumb's shape IS the original's) and kept
        // here, because a card cannot ask another card how wide to stand.
        property var ratios: ({})
        function noteRatio(path, r) {
            if (!path || !(r > 0.05) || win.ratios[path] === r) return
            const m = win.ratios
            m[path] = r
            win.ratios = m
        }
        // 16:9 until the picture says otherwise: the overwhelming majority are,
        // so the guess is usually already right and nothing moves.
        function ratioOf(i) {
            const p = win.wallpapers.length > i ? win.wallpapers[i] : ""
            return (p && win.ratios[p]) ? win.ratios[p] : 16 / 9
        }
        // Every card has to read the SAME number or the gaps stop being equal,
        // so this is the front card's width and nobody computes their own.
        // Capped: an ultrawide wallpaper would otherwise push its neighbours
        // clean off the screen.
        readonly property real cardWideRaw:
            Math.min(win.cardH * win.ratioOf(win.currentIndex), Math.max(win.cardNarrow, win.width - 2 * win.cardW))
        property real cardWide: win.cardNarrow
        Behavior on cardWide { UI.Anim {} }
        onCardWideRawChanged: win.cardWide = win.cardWideRaw
        Component.onCompleted: win.cardWide = win.cardWideRaw
        readonly property real bandHeight: cardH + 24

        // The carousel is inside the card's body, which is rebuilt on every
        // open, so it is reached through what the body publishes -- never held
        // onto. It is absent until the card has built it.
        readonly property Item listView: card.bodyItem ? card.bodyItem.listView : null

        onShownCategoryChanged: {
            // While the picker is placing itself the index is already chosen;
            // resetting it here is what dragged the carousel off its target.
            if (win.landing) return
            currentIndex = 0
            if (!win.listView) return
            win.listView.currentIndex = 0
            win.listView.positionViewAtBeginning()
        }

        // The list under the carousel just changed length, so whatever it was
        // centred on is not there any more. Start over at the front.
        onQueryChanged: {
            win.currentIndex = 0
            win.pendingIndex = 0
            settleTimer.tries = 0
            settleTimer.ticks = 0
            win.settleAt()
        }

        onShownChanged: {
            if (shown) {
                win.arrived = false
                win.query = ""
                win.targetOutput = ""
                // Re-read the on-screen wallpaper first; its handler kicks off
                // the scan, and positionAtCurrent() runs once the list is in.
                stateReader.running = true
                focusItem.forceActiveFocus()
            } else {
                closeDelay.restart()
            }
        }

        // Centre the carousel on the wallpaper currently on screen. Switches the
        // static/animated tab to match so the entry is in the filtered list.
        function positionAtCurrent() {
            let cur = win.targetWallpaper()
            if (cur && cur.length > 0) {
                // No slide on the way in: landing on the category of the
                // wallpaper you already have is not a change you asked for,
                // and it played on top of the panel's own opening.
                win.settling = true
                win.category = win.isAnimated(cur) ? "animated" : "static"
                win.shownCategory = win.category
                Qt.callLater(function() { win.settling = false })
            }
            let idx = cur ? win.wallpapers.indexOf(cur) : -1
            if (idx < 0) idx = 0
            win.currentIndex = idx
            win.pendingIndex = idx
            settleTimer.tries = 0
            settleTimer.ticks = 0
            win.settleAt()
        }

        // The carousel is placed on the wallpaper you wear and the entrance may
        // start: until then every piece is still invisible. Played earlier, the
        // cards were seen sliding in from the left as the carousel found its place.
        property bool arrived: false
        Timer { interval: 1500; running: win.shown && !win.arrived; onTriggered: win.arrived = true }

        // Where the carousel still has to land, -1 once it is there.
        property int pendingIndex: -1
        // True while the picker places itself. The strict range animates every
        // correction it makes, so the entrance has to be silent: the carousel
        // must open ON the wallpaper you wear, not travel to it.
        readonly property bool landing: pendingIndex >= 0

        // The one door to the selection. The view owns currentIndex and writes
        // back through onCurrentIndexChanged; binding it the other way too
        // closed a loop that fought every imperative move.
        function select(i) {
            if (win.wallpapers.length === 0) return
            const t = Math.max(0, Math.min(win.wallpapers.length - 1, i))
            if (win.listView) win.listView.currentIndex = t
            else win.currentIndex = t
        }

        // positionViewAtIndex answers with whatever the view has realised so
        // far, and the strict range then drags it somewhere else -- it opened
        // several cards off the wallpaper you are actually wearing. So the
        // landing is arithmetic instead, on the view's own numbers: with a
        // strict highlight range the items are laid out from content x 0 and
        // the header sits OUTSIDE that origin, so a card's content x is
        // index * cardW -- the header width is not in it. Centring it means
        // pulling back half a viewport minus half a card.
        //
        // Flickable does not clamp an assigned contentX on the spot; it fixes
        // it up a frame later, once the delegates around it exist. So the
        // check reads what the PREVIOUS tick actually left behind before
        // asserting the position again -- at the ends of the list that fixup
        // is what moved it, since there the view had nothing realised yet to
        // hold the position against.
        function centreX(i) {
            const lv = win.listView
            if (!lv) return 0
            // The realised card is the ground truth; the arithmetic is the
            // guess that realises it in the first place.
            const it = lv.itemAtIndex(i)
            const x = it ? it.x : i * win.cardW
            const w = it ? it.width : win.cardW
            return x - (lv.width - w) / 2
        }

        function settleAt() {
            const lv = win.listView
            if (!lv || win.pendingIndex < 0) return
            settleTimer.ticks++
            // Give up rather than spin: better a carousel one card off than a
            // timer running behind a closed panel.
            if (settleTimer.ticks > 40) { win.landed(lv); return }
            if (lv.width <= 0 || lv.count <= win.pendingIndex) { settleTimer.restart(); return }

            const target = win.centreX(win.pendingIndex)
            const put = Math.abs(lv.contentX - target) < 0.5 && !lv.moving && !lv.flicking
            settleTimer.tries = put ? settleTimer.tries + 1 : 0
            if (settleTimer.tries >= 3) { win.landed(lv); return }

            lv.contentX = target
            lv.forceLayout()
            settleTimer.restart()
        }

        function landed(lv) {
            settleTimer.stop()
            const i = win.pendingIndex
            // Cleared first: the view's index is a choice again from here on.
            win.pendingIndex = -1
            win.arrived = true
            if (!lv) return
            lv.currentIndex = i
            win.currentIndex = i
        }

        Timer {
            id: settleTimer
            interval: 50
            // Consecutive ticks that found the view where it was put.
            property int tries: 0
            // Every tick, landed or not -- the deadline.
            property int ticks: 0
            onTriggered: win.settleAt()
        }

        // awww vs mpvpaper, gif frames for matugen, killing the other backend:
        // all of that lives in the script, this just hands it a path
        function applyWallpaper(path) {
            if (!path) return
            // Which screen the colours come from is the shell's call, not the
            // script's: the layout lives here. Everything, or the primary on
            // its own, repaints the shell; a secondary screen changes only its
            // own picture.
            const args = [Services.Paths.script("ashen-wallpaper.sh"), path]
            const leads = win.targetOutput === "" || win.targetKey === Services.Displays.primaryKey
            if (win.targetOutput !== "") {
                args.push("--output", win.targetOutput)
                if (leads) args.push("--palette")
            }
            // The look this wallpaper remembers goes on FIRST: the script runs
            // matugen itself, and it reads the mode and the style off disk. Only
            // for the screen the palette follows -- a profile pulled in by a
            // secondary screen would repaint the whole shell.
            if (leads) Services.Looks.prepare(path)
            Quickshell.execDetached(args)
            // The picker goes the instant you choose, and the script takes
            // seconds to repaint everything: without a word the shell just
            // changes colour under you.
            Services.Notifications.addSystemToast(Services.Voice.pick("wallpaper.applied"),
                                                  "\ue40b", false, "wallpaper",
                                                  { title: Services.I18n.t("wall.set") })
            Services.Panels.wallpaperVisible = false
        }

        // Reads the on-screen wallpaper path, then triggers the (re)scan; the
        // scanner positions the carousel once its list is ready.
        Process {
            id: stateReader
            command: ["cat", Quickshell.env("HOME") + "/.cache/ashen_wallpaper.txt"]
            running: false
            stdout: StdioCollector {
                onStreamFinished: {
                    win.currentWallpaperPath = text.trim()
                    wallpaperScanner.running = true
                }
            }
        }

        Process {
            id: wallpaperScanner
            // The folder is a setting now, so it rides as an argument
            command: [Services.Paths.script("ashen-wallpaper-thumbs.sh"),
                      Services.Prefs.wallpaperDir !== "" ? Services.Prefs.wallpaperDir : Services.Paths.wallpapers]
            running: false
            stdout: StdioCollector {
                onStreamFinished: {
                    let files = text.trim().split("\n").filter(f => f.length > 0)
                    win.allWallpapers = files
                    win.scanned = true
                    if (files.length === 0) win.arrived = true
                    win.positionAtCurrent()
                }
            }
        }

        Rectangle {
            anchors.fill: parent
            color: Qt.rgba(0, 0, 0, 0.0)
            MouseArea {
                anchors.fill: parent
                // Off while it is closing: the window stays mapped for the
                // animation, and a live dismiss layer ate the next click.
                enabled: Services.Panels.wallpaperVisible
                onClicked: Services.Panels.wallpaperVisible = false
            }
        }

        FocusScope {
            id: focusItem
            anchors.fill: parent
            focus: true

            // The search box has no TextInput of its own on purpose. The card's
            // body is rebuilt on every open, so a field in there would have to
            // be handed the focus after it exists, and while it held the focus
            // this scope's arrows -- which ARE the carousel -- would be dead.
            // Routing the printable keys here instead keeps the picker's whole
            // keyboard in one place. Runs before the named handlers below, so
            // it must only claim what they do not: Return, Escape and the
            // arrows all carry text under 0x20 or none at all.
            Keys.onPressed: event => {
                if (event.key === Qt.Key_Backspace) {
                    win.query = win.query.slice(0, -1)
                    event.accepted = true
                } else if (event.text.length === 1 && event.text.charCodeAt(0) >= 0x20) {
                    win.query += event.text
                    event.accepted = true
                }
            }

            // Wrap at both ends, then let select() do the moving.
            Keys.onLeftPressed: win.select(win.currentIndex > 0 ? win.currentIndex - 1
                                                                : win.wallpapers.length - 1)
            Keys.onRightPressed: win.select(win.currentIndex < win.wallpapers.length - 1
                                            ? win.currentIndex + 1 : 0)
            // Up/Down switch category
            Keys.onUpPressed: win.category = "static"
            Keys.onDownPressed: win.category = "animated"
            Keys.onReturnPressed: {
                if (win.wallpapers.length > 0) win.applyWallpaper(win.wallpapers[win.currentIndex])
            }
            // One step back at a time: a search you typed is worth more than
            // the panel being open, so Escape drops it first.
            Keys.onEscapePressed: {
                if (win.query !== "") win.query = ""
                else Services.Panels.wallpaperVisible = false
            }
        }


        // Never had a capsule of its own, so it unfolds where it lives instead
        // of dropping out of a chip -- and it is a card now, not a band welded
        // to the bottom of the screen.
        Widgets.PanelHost {
            id: card
            shown: win.shown
            restSide: "bottom"
            rise: 40
            // The body runs its own entrance (intro / piece): the shared one
            // would stack a second fade and rise on top of it.
            staged: true
            // Same clearance the other bottom panels keep, so it does not sit
            // welded to the edge the way the old band did.
            openYOverride: win.height - card.openH - Math.max(68, Services.Sizes.marginBottom + 18)

            // Edge to edge, the way the old band ran: the carousel is meant to
            // sweep the whole screen, and a narrower card just cropped it.
            openW: win.width
            openXOverride: 0
            // toolbar + carousel + dots, and the padding between them
            openH: 20 + 46 + 16 + win.bandHeight + 14 + 7 + 20
            cardRadius: 22
            // No plate: the wallpapers ARE the surface here, and a panel
            // behind them only got in the way.
            cardColor: "transparent"

            body: Component {
                Item {
                    id: bodyRoot
                    // The window drives the carousel (positionAtCurrent) and a
                    // Component is a boundary for ids, so it is handed out here.
                    readonly property Item listView: view

                    // Its own arrival. The shared stage() is spaced for a card
                    // whose box you can watch unfold; this one is invisible, so
                    // the pieces themselves have to carry the entrance, and they
                    // need real distance between them to read as an order.
                    property real intro: 0
                    property bool leaving: false
                    // The driver is linear so the gap between pieces is a real
                    // one; the shape (a soft landing in, an even fade out) is
                    // given to each piece here.
                    function piece(i) {
                        const start = i * 0.22
                        const t = Math.max(0, Math.min(1, (bodyRoot.intro - start) / (1 - start)))
                        return bodyRoot.leaving ? t : 1 - Math.pow(1 - t, 3)
                    }
                    UI.Anim {
                        id: introIn
                        target: bodyRoot; property: "intro"; to: 1
                        speed: 760; curve: Easing.Linear
                    }
                    // The window stays mapped for holdMs, past the end of this.
                    UI.Anim {
                        id: introOut
                        target: bodyRoot; property: "intro"; to: 0
                        speed: 360; curve: Easing.Linear
                    }
                    // Explicit, never Behaviors: in and out are different
                    // shapes, and starting one does not stop the other. The
                    // way in waits for the carousel to be in place.
                    function enter() { introOut.stop(); bodyRoot.leaving = false; introIn.restart() }
                    Connections {
                        target: win
                        function onShownChanged() {
                            if (!win.shown) { introIn.stop(); bodyRoot.leaving = true; introOut.restart() }
                        }
                        function onArrivedChanged() { if (win.arrived && win.shown) bodyRoot.enter() }
                    }
                    // The body is rebuilt on every open, and a property born
                    // with its value never emits a change.
                    Component.onCompleted: if (win.shown && win.arrived) bodyRoot.enter()

                    // Categories, above the carousel. The three pieces come in
                    // one after another rather than as one slab, and leave the
                    // same way -- the card itself is invisible here, so the
                    // arrival IS the content.
                    WallpaperTabs {
                        id: tabsWrap
                        picker: win
                        amt: bodyRoot.piece(0)
                    }

                    // Message shown when the category is empty
                    Text {
                        textFormat: Text.PlainText
                        anchors.centerIn: band
                        z: 20
                        visible: win.scanned && win.wallpapers.length === 0
                        readonly property string dir: Services.Prefs.wallpaperDir !== ""
                            ? Services.Prefs.wallpaperDir : Services.Paths.wallpapers
                        text: win.category === "animated"
                            ? Services.I18n.t("wall.noneAnimated", { d: dir })
                            : Services.I18n.t("wall.none", { d: dir })
                        color: Services.Colors.mist
                        font.pixelSize: 12
                        font.family: Services.Sizes.font
                    }


                    // Changing category slides, the same as every other set of
                    // sections in the shell.
                    UI.SlideSwap {
                        id: catSlide
                        axis: "horizontal"
                        travel: 56
                        index: win.category === "animated" ? 1 : 0
                        animate: !win.settling
                        onCommit: win.shownCategory = win.category
                    }

                    Item {
                        id: band
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.top: tabsWrap.bottom
                        anchors.topMargin: 16
                        height: win.bandHeight
                        clip: true
                        z: 10

                        // One card per notch: a horizontal list ignores the
                        // vertical wheel, and that is the wheel people have.
                        WheelHandler {
                            acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
                            property real acc: 0
                            function step(d) { win.select(win.currentIndex + d) }
                            onWheel: event => {
                                acc += event.angleDelta.y !== 0 ? event.angleDelta.y : event.angleDelta.x
                                while (acc >= 120) { acc -= 120; step(-1) }
                                while (acc <= -120) { acc += 120; step(1) }
                            }
                        }

                        readonly property real amt: bodyRoot.piece(1)
                        opacity: catSlide.fade * band.amt
                        transform: Translate { x: catSlide.offX; y: (1 - band.amt) * 34 }

                        ListView {
                            id: view
                            anchors.fill: parent
                            orientation: ListView.Horizontal
                            clip: false
                            spacing: 0
                            model: win.wallpapers.length

                            // Preload neighbouring cards so scrolling has no gaps
                            cacheBuffer: Math.round(win.cardW * 4)
                            reuseItems: true

                            highlightRangeMode: ListView.StrictlyEnforceRange
                            preferredHighlightBegin: width / 2 - win.cardW / 2
                            preferredHighlightEnd: width / 2 + win.cardW / 2
                            // Every correction the strict range makes is animated,
                            // so the opening slide is this number: zero while the
                            // picker is placing itself.
                            highlightMoveDuration: win.landing ? 0 : Services.Sizes.msPronounced

                            header: Item { width: view.width / 2 - win.cardW / 2 }
                            footer: Item { width: view.width / 2 - win.cardW / 2 }

                            // The view is the source of truth for the selection;
                            // while landing its index is still being placed, so it
                            // is not a choice anyone made.
                            onCurrentIndexChanged: if (!win.landing) win.currentIndex = currentIndex
                            // Delegates and geometry both arrive late, and either
                            // one moves the ground under the landing.
                            onCountChanged: win.settleAt()
                            onWidthChanged: win.settleAt()

                            delegate: WallpaperCard {
                                picker: win
                                carousel: view
                            }
                        }
                    }


                    Row {
                        id: dotsRow
                        anchors.top: band.bottom
                        anchors.topMargin: 14

                        readonly property real amt: bodyRoot.piece(2)
                        opacity: catSlide.fade * dotsRow.amt
                        transform: Translate { x: catSlide.offX; y: (1 - dotsRow.amt) * 16 }
                        anchors.horizontalCenter: parent.horizontalCenter
                        spacing: 8
                        z: 30
                        visible: win.wallpapers.length > 1

                        // Ten dots at most, and the run STARTS OVER once you go
                        // past them: with 46 wallpapers the marker used to fall
                        // off the end at the eleventh and nothing was lit at all.
                        readonly property int dotCount: Math.min(win.wallpapers.length, 10)
                        readonly property int litDot: dotCount > 0 ? win.currentIndex % dotCount : 0
                        readonly property int runStart: dotCount > 0
                            ? Math.floor(win.currentIndex / dotCount) * dotCount : 0

                        Repeater {
                            model: dotsRow.dotCount
                            delegate: Rectangle {
                                required property int index
                                readonly property bool lit: dotsRow.litDot === index
                                width: lit ? 20 : 7
                                height: 7; radius: 4
                                color: lit ? Services.Colors.ghost : Services.Colors.snowAlpha(0.2)
                                gradient: Services.Prefs.useGradients && lit ? Services.Colors.accentGradient : null
                                Behavior on width { UI.Anim {} }
                                Behavior on color { UI.ColorAnim {} }
                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    // Within the run you are on, so a dot still
                                    // takes you where it looks like it will.
                                    onClicked: win.select(dotsRow.runStart + index)
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
