import Quickshell
import Quickshell.Widgets
import Quickshell.Services.Mpris
import QtQuick
import QtQuick.Layouts
import "root:/services" as Services
import "root:/modules/ui" as UI

// The "now playing" card, in one place: the bar's media panel morphs into this
// item and the lock screen mounts the same one. Content only, no background;
// `pad` is what the caller's plate leaves. The cover sets the height and
// nothing is allowed past it.
Item {
    id: root

    // ── Metrics ─────────────────────────────────────────────────────────
    // Stacked: cover on top, everything else under it (the media panel).
    property bool stacked: false
    readonly property real artSize: root.stacked ? root.contentW : 160
    // The column beside (or under) the cover. Stacked, the names (~60) and the
    // wave with the buttons (94) need more than 150: the wave sat on the album.
    readonly property real colH: root.stacked ? 164 : root.artSize
    // Narrow on purpose: the bars stand on an axis in the middle of this, so
    // every pixel of column is two pixels of air between the words and the
    // sound. 130 read as two separate things sharing an edge.
    readonly property real cavaW: 100
    readonly property real gap: 18
    readonly property real pad: 20
    property real contentW: root.stacked ? 340 : 630
    readonly property real chipLg: 40
    readonly property real playLg: 48
    // The words, when this copy of the card is offering them and the track has
    // any. ONE line -- the one being sung. A column beside the card made the
    // panel 938 px wide, a face of it made the words fight the player for the
    // same room, and a band under it pushed the panel 106 px further down the
    // screen. The line you are on needs none of that.
    readonly property bool lyricsShown: root.offerLyrics && Services.Lyrics.has
                                        && Services.Prefs.mediaLyrics

    // The line gets its own air rather than being squeezed between the name and
    // the wave: the card grows a little when there are words, and gives it back
    // when there are none. Animated in ONE place so the card, the panel's box
    // and the plate all grow together instead of each easing its own way there.
    // Two rows' worth: a long line wraps rather than being cut, which is what
    // the card grows for. Widening it instead would have paid for the longest
    // line the song ever has on every line it does not.
    readonly property real verseH: 58
    // Stacked shows the words on the back of the cover instead of in a row.
    property real verseRoom: root.lyricsShown && !root.stacked ? root.verseH : 0
    Behavior on verseRoom {
        NumberAnimation {
            duration: Services.Sizes.msPanel
            easing.type: Services.Sizes.easeBox
        }
    }

    implicitWidth: contentW
    implicitHeight: (root.stacked ? root.artSize + root.gap : 0) + root.colH + root.verseRoom
    width: implicitWidth
    height: implicitHeight

    // ── Morph support ───────────────────────────────────────────────────
    // With this on, the pieces the media panel flies in from the pill are still
    // laid out (they are what the copies aim at) but neither drawn nor
    // clickable. Off, this is just the whole card.
    property bool ghostShared: false
    readonly property real sharedOpacity: ghostShared ? 0 : 1

    // Off where the surface draws its own, bigger one (the desktop widget).
    property bool showSpectrum: true
    // Off when the caller draws the cover itself (the desktop widget's tall one).
    property bool showArt: true
    // A desktop widget hears the music whatever the visualiser switch says.
    property bool followSwitch: true
    readonly property bool hearing: root.followSwitch ? Services.Cava.enabled : Services.Cava.needed

    // Fade for everything the bar pill has no counterpart for. The panel drives
    // it so those pieces arrive after the blob has finished opening; the lock
    // screen leaves it at 1 and shows the whole card at once.
    property real extrasOpacity: 1
    // Where each part of the card is in the arrival, when whoever opened it
    // hands one in -- the title before the transport, the transport before the
    // sound. One fade for all of it reads as a picture of a card.
    property var stageFn: null
    function beat(i) {
        return root.stageFn ? root.stageFn(i) * root.extrasOpacity : root.extrasOpacity
    }
    // How far below its place each part still is while it arrives.
    property var riseFn: null
    function lift(i) { return root.riseFn ? root.riseFn(i) : 0 }

    // The player list: open, and where its button is in the card. A panel
    // whose pieces fly over the card draws the list itself (menuOutside).
    property bool pickOpen: false
    property real pickX: 0
    property real pickY: 0
    property bool menuOutside: false
    onHasPlayerChanged: if (!root.hasPlayer) root.pickOpen = false
    onPickOpenChanged: if (root.pickOpen) root.placePick()
    function placePick() {
        const p = source.mapToItem(root, source.width / 2, 0)
        root.pickX = p.x
        root.pickY = p.y
    }

    // Whether this copy of the card carries the lyric column. The panel does;
    // the lock screen has no room for it beside its other cards.
    property bool offerLyrics: false
    // The chip alone, for a caller that shows the words somewhere of its own
    // (the desktop widget opens them beside the card): it says lyricsPressed
    // and lights from lyricsActive instead of toggling the band.
    property bool lyricChip: root.offerLyrics
    property bool lyricsActive: Services.Prefs.mediaLyrics
    signal lyricsPressed()

    // ── Player ──────────────────────────────────────────────────────────
    // Raw MPRIS read: drops to null for a few ms while the player changes track
    readonly property var livePlayer: Services.Media.player

    // Held across that gap so the card does not flip to "Nothing playing"
    property var activePlayer: null
    readonly property bool hasPlayer: activePlayer !== null

    onLivePlayerChanged: {
        if (livePlayer !== null) {
            dropTimer.stop()
            activePlayer = livePlayer
        } else {
            dropTimer.restart()
        }
    }

    Timer {
        id: dropTimer
        interval: 5000
        onTriggered: if (root.livePlayer === null) root.activePlayer = null
    }

    // Cache the values the browser sends intermittently
    // (they sometimes arrive empty for an instant before coming back)
    property string stableArtist: ""
    property string stableAlbum: ""
    function updateTrackInfo() {
        // The PLAYER, not the flag: `hasPlayer` is a binding and lags a tick,
        // and MPRIS drops the object to null between tracks -- which is how
        // both of these threw "Cannot read property 'trackArtUrl' of null" on
        // every single track change.
        if (!root.activePlayer) {
            root.stableArtist = ""
            root.stableAlbum = ""
            return
        }
        if (root.activePlayer.trackArtist !== "") root.stableArtist = root.activePlayer.trackArtist
        if (root.activePlayer.trackAlbum !== "") root.stableAlbum = root.activePlayer.trackAlbum
    }
    onActivePlayerChanged: {
        root.stableArtist = ""
        root.stableAlbum = ""
        updateTrackInfo()
    }
    Component.onCompleted: { activePlayer = livePlayer; updateTrackInfo() }
    Connections {
        target: root.activePlayer
        ignoreUnknownSignals: true
        function onTrackArtUrlChanged() { root.updateTrackInfo() }
        function onTrackArtistChanged() { root.updateTrackInfo() }
        function onTrackAlbumChanged() { root.updateTrackInfo() }
        function onTrackTitleChanged() {
            // new title = possibly a new song, so reset the old artist/album
            // to avoid carrying the previous one over if the new one is slow
            root.stableArtist = ""
            root.stableAlbum = ""
            root.updateTrackInfo()
        }
    }

    // ── Changing track ──────────────────────────────────────────────────
    // Nothing here is bound straight to the player: title, cover and the rest
    // arrive on different frames and the cover decodes asynchronously, so a
    // live binding blinked the placeholder between songs. They are committed
    // together, halfway through a sweep, while nothing is legible.
    readonly property string liveTitle: root.hasPlayer ? (root.activePlayer.trackTitle || "") : ""
    // Settled, not live: the title empties for a moment on every change, and
    // sweeping to that would play two changes per track.
    property string settledKey: ""
    Timer {
        id: settle
        interval: 180
        // An empty title is the gap between tracks, never a track called
        // nothing: hold the last one and wait for the real one to land.
        onTriggered: {
            if (root.liveTitle !== "") root.settledKey = root.liveTitle
            else if (!root.hasPlayer) root.settledKey = ""
        }
    }
    onLiveTitleChanged: {
        if (root.liveTitle === "" && !root.hasPlayer) root.settledKey = ""
        else settle.restart()
    }
    property string shownTitle: Services.I18n.t("media.nothing")
    // The one cover every surface draws: the player's own art, held across
    // the gap between tracks by Services.Media.
    readonly property string shownArtUrl: Services.Media.art
    property string shownArtist: ""
    property string shownAlbum: ""

    // What the panel's flown pieces read to sweep with the card.
    readonly property real swapOffX: trackSwap.offX
    readonly property real swapFade: trackSwap.fade

    UI.SlideSwap {
        id: trackSwap
        travel: 18
        key: root.settledKey
        keyDir: Services.AppState.mediaDir
        onCommit: {
            root.shownTitle = root.settledKey !== "" ? root.settledKey : root.titleText
            root.shownArtist = root.stableArtist
            root.shownAlbum = root.stableAlbum
            Services.AppState.mediaDir = 1
        }
    }

    // MPRIS only emits position on demand
    Timer {
        interval: 1000
        repeat: true
        running: root.activePlayer !== null && root.activePlayer.isPlaying
        onTriggered: if (root.hasPlayer) root.activePlayer.positionChanged()
    }

    function formatTime(seconds) {
        if (!seconds || seconds <= 0) return "0:00"
        let m = Math.floor(seconds / 60)
        let s = Math.floor(seconds % 60)
        return m + ":" + (s < 10 ? "0" : "") + s
    }

    readonly property string titleText: root.hasPlayer
        ? (root.activePlayer.trackTitle || Services.I18n.t("media.untitled")) : Services.I18n.t("media.nothing")
    // Seconds into the track, for whoever needs the number rather than the
    // words -- the lyric column places its line with it.
    readonly property real position: root.activePlayer !== null ? root.activePlayer.position : 0
    readonly property string posText: root.activePlayer !== null ? root.formatTime(root.activePlayer.position) : "0:00"
    readonly property string lenText: root.activePlayer !== null ? root.formatTime(root.activePlayer.length) : "0:00"
    readonly property string playGlyph: root.activePlayer !== null && root.activePlayer.isPlaying ? "\ue034" : "\ue037"

    // ── Where the shared pieces sit, in this item's coordinates ─────────
    // Chained by hand rather than with mapToItem, which is a plain function
    // call and would never re-run when the layout shifts.
    readonly property real artCX: row.x + artSlot.x + artSlot.width / 2
    readonly property real artCY: row.y + artSlot.y + artSlot.height / 2

    readonly property real titleX: row.x + col.x + top.x + titleT.x
    readonly property real titleCY: row.y + col.y + top.y + titleT.y + titleT.height / 2
    readonly property real titleW: titleT.width

    readonly property real posX: row.x + col.x + bottom.x + wave.x + times.x + posT.x
    readonly property real posCY: row.y + col.y + bottom.y + wave.y + times.y + posT.y + posT.height / 2
    readonly property real lenX: row.x + col.x + bottom.x + wave.x + times.x + lenT.x
    readonly property real lenCY: row.y + col.y + bottom.y + wave.y + times.y + lenT.y + lenT.height / 2

    readonly property real ctlY: row.y + col.y + bottom.y + ctl.y
    readonly property real prevCX: row.x + col.x + bottom.x + ctl.x + prevChip.x + prevChip.width / 2
    readonly property real prevCY: ctlY + prevChip.y + prevChip.height / 2
    readonly property real playCX: row.x + col.x + bottom.x + ctl.x + playChip.x + playChip.width / 2
    readonly property real playCY: ctlY + playChip.y + playChip.height / 2
    readonly property real nextCX: row.x + col.x + bottom.x + ctl.x + nextChip.x + nextChip.width / 2
    readonly property real nextCY: ctlY + nextChip.y + nextChip.height / 2

    // ── Layout ──────────────────────────────────────────────────────────
    GridLayout {
        id: row
        anchors.fill: parent
        columns: root.stacked ? 1 : 3
        rowSpacing: root.gap
        columnSpacing: root.gap

        ClippingRectangle {
            id: artSlot
            visible: root.showArt
            Layout.preferredWidth: root.artSize
            Layout.preferredHeight: root.artSize
            Layout.alignment: Qt.AlignVCenter
            radius: 28
            color: Services.Colors.accentText
            // The panel draws its own flying copy of this, so the sweep here is
            // for the lock screen, where the card stands on its own.
            opacity: root.sharedOpacity * trackSwap.fade
            transform: Translate { x: trackSwap.offX }

            Image {
                id: artImg
                anchors.fill: parent
                source: root.shownArtUrl
                sourceSize: Qt.size(512, 512)
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                // The player reuses its temp file name: never serve a cached picture.
                cache: false
                visible: status === Image.Ready
            }
            Text {
                textFormat: Text.PlainText
                anchors.centerIn: parent
                // No cover, or one that did not load: never an empty square.
                visible: artImg.status !== Image.Ready
                text: "\ue405"
                color: Services.Colors.ash
                font.family: "Material Symbols Rounded"
                font.pixelSize: 40
            }
        }

        Item {
            id: col
            Layout.fillWidth: true
            // The card's height, NOT the cover's: the sung line is added to the
            // bottom stack, so a column still measured at the cover's 160 grows
            // upwards into the title instead of into the room the card just
            // opened. The cover keeps its own square.
            Layout.preferredHeight: root.colH + root.verseRoom
            Layout.alignment: Qt.AlignVCenter

            // The panel's title, bar and buttons stand on one sunk plate under the
            // cover, 10 px wider than the column so the words are not on its edge.
            Rectangle {
                visible: root.stacked
                anchors.fill: parent
                anchors.margins: -10
                radius: Services.Sizes.cardR
                color: Qt.rgba(Services.Colors.abyss.r, Services.Colors.abyss.g, Services.Colors.abyss.b, 0.38)
                opacity: root.beat(1)
                transform: Translate { y: root.lift(1) }
            }

            Column {
                id: top
                anchors.top: parent.top
                width: parent.width
                spacing: 4

                Text {
                    textFormat: Text.PlainText
                    id: titleT
                    opacity: root.sharedOpacity * trackSwap.fade
                    transform: Translate { x: trackSwap.offX }
                    width: parent.width
                    text: root.shownTitle
                    color: Services.Colors.snow
                    font.pixelSize: 18
                    font.bold: true
                    font.family: Services.Sizes.font
                    elide: Text.ElideRight
                }
                Text {
                    textFormat: Text.PlainText
                    opacity: root.beat(0) * trackSwap.fade
                    transform: [Translate { x: trackSwap.offX }, Translate { y: root.lift(0) }]
                    visible: root.shownArtist !== ""
                    width: parent.width
                    text: root.shownArtist
                    color: Services.Colors.mist
                    font.pixelSize: 12
                    font.family: Services.Sizes.font
                    elide: Text.ElideRight
                }
                Text {
                    textFormat: Text.PlainText
                    opacity: root.beat(0) * trackSwap.fade
                    transform: [Translate { x: trackSwap.offX }, Translate { y: root.lift(0) }]
                    visible: root.shownAlbum !== ""
                    width: parent.width
                    text: root.shownAlbum
                    color: Services.Colors.ash
                    font.pixelSize: 10
                    font.family: Services.Sizes.font
                    elide: Text.ElideRight
                }
            }

            Column {
                id: bottom
                anchors.bottom: parent.bottom
                width: parent.width
                spacing: 8

                // ── The line being sung ─────────────────────────────────
                // Above the wave, under the name: the card reads top to bottom
                // as what the track IS, what it is SAYING, and what it is
                // DOING. Invisible takes no room -- a column skips a child that
                // is not there, so a track without words is the old card.
                Item {
                    id: verse
                    width: parent.width
                    // The room the card grew for it, so the line opens and
                    // closes WITH the box rather than appearing once it has
                    // finished growing.
                    height: root.verseRoom
                    visible: height > 0.5
                    opacity: root.beat(3)
                    transform: Translate { y: root.lift(3) }
                    // The line arrives from below and leaves upwards; without
                    // this the one on its way out is drawn over the title.
                    clip: true

                    // The line follows the song; the text reads the COMMITTED
                    // index so the arriving line does not both leave and
                    // arrive.
                    UI.SlideSwap {
                        id: verseSlide
                        index: Services.Lyrics.indexAt(root.position)
                        axis: "vertical"
                        travel: 14
                    }

                    // What that slide has committed. Before it has committed
                    // anything -- the case the moment a card is built -- the
                    // live index stands in, or the line would sit empty until
                    // the song reached its next one.
                    property int at: -1
                    readonly property int shown: verse.at >= 0 ? verse.at : verseSlide.index
                    Component.onCompleted: verse.at = verseSlide.index
                    Connections {
                        target: verseSlide
                        function onCommit() { verse.at = verseSlide.index }
                    }

                    Text {
                        textFormat: Text.PlainText
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width
                        text: (verse.shown >= 0 && verse.shown < Services.Lyrics.lines.length)
                            ? Services.Lyrics.lines[verse.shown].text : ""
                        color: Services.Colors.snow
                        font.pixelSize: Services.Sizes.fsBody
                        font.family: Services.Sizes.font
                        // Centred: it is the only thing on the card that is not
                        // a fact about the track, and the one line of it has no
                        // column of facts to line up with.
                        horizontalAlignment: Text.AlignHCenter
                        // Up to the two rows the card grew for, and cut only
                        // past them: a third would push the wave off the bottom.
                        wrapMode: Text.WordWrap
                        maximumLineCount: 2
                        elide: Text.ElideRight
                        opacity: verseSlide.fade
                        transform: Translate { y: verseSlide.offY }
                    }
                }

                Item {
                    id: wave
                    width: parent.width
                    height: 38

                    // Material You's wavy progress (WaveProgress): travels while
                    // it plays, flat when paused, a pill where you are.
                    Item {
                        id: snake
                        anchors.top: parent.top
                        width: parent.width
                        height: 20
                        opacity: root.beat(1)
                        transform: Translate { y: root.lift(1) }

                        property real progress: (root.activePlayer !== null && root.activePlayer.length > 0)
                            ? Math.max(0, Math.min(1, root.activePlayer.position / root.activePlayer.length)) : 0
                        Behavior on progress { UI.Anim { speed: Services.Sizes.msEmphasis } }

                        WaveProgress {
                            anchors.fill: parent
                            progress: snake.progress
                            playing: root.activePlayer !== null && root.activePlayer.isPlaying
                        }
                    }

                    Item {
                        id: times
                        anchors.bottom: parent.bottom
                        width: parent.width
                        height: 14

                        Text {
                            textFormat: Text.PlainText
                            id: posT
                            opacity: root.sharedOpacity
                            anchors.left: parent.left
                            anchors.verticalCenter: parent.verticalCenter
                            text: root.posText
                            color: Services.Colors.mist
                            font.pixelSize: 10; font.bold: true
                            font.family: Services.Sizes.font
                        }
                        Text {
                            textFormat: Text.PlainText
                            id: lenT
                            opacity: root.sharedOpacity
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            text: root.lenText
                            color: Services.Colors.mist
                            font.pixelSize: 10; font.bold: true
                            font.family: Services.Sizes.font
                        }

                        // Which player the card follows: its name, and a list
                        // of every player to pick another from.
                        Row {
                            id: source
                            anchors.centerIn: parent
                            spacing: 2
                            visible: root.hasPlayer
                            opacity: root.beat(1)
                            transform: Translate { y: root.lift(1) }
                            scale: Services.Sizes.hoverScale(pick.containsMouse, pick.pressed)
                            Behavior on scale { UI.Anim {} }
                            readonly property color tint: pick.containsMouse || root.pickOpen
                                ? Services.Colors.snow : Services.Colors.ghost
                            Text {
                                textFormat: Text.PlainText
                                anchors.verticalCenter: parent.verticalCenter
                                width: Math.min(implicitWidth, times.width - posT.width - lenT.width - 60)
                                text: Services.Media.nameOf(root.activePlayer)
                                color: source.tint
                                font.pixelSize: 10; font.bold: true
                                font.family: Services.Sizes.font
                                elide: Text.ElideRight
                            }
                            Text {
                                textFormat: Text.PlainText
                                anchors.verticalCenter: parent.verticalCenter
                                text: "\ue5cf"
                                color: source.tint
                                font.pixelSize: 14
                                font.family: "Material Symbols Rounded"
                                rotation: root.pickOpen ? 180 : 0
                                Behavior on rotation { UI.Anim { speed: Services.Sizes.msMicro } }
                            }
                        }
                        MouseArea {
                            id: pick
                            anchors.fill: source
                            anchors.margins: -6
                            visible: source.visible
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.pickOpen = !root.pickOpen
                        }
                    }
                }

                // Shuffle and repeat are only ever here, so they stay put; the
                // middle three are what the panel's morph replaces. They are
                // laid out either way, which is what makes the flying chips'
                // targets stand still.
                Row {
                    id: ctl
                    anchors.horizontalCenter: parent.horizontalCenter
                    spacing: 10

                    // Shuffle: lit when it is on, dimmed when the player does
                    // not offer it at all.
                    UI.CtlChip {
                        anchors.verticalCenter: parent.verticalCenter
                        opacity: root.beat(2)
                        transform: Translate { y: root.lift(2) }
                        size: root.chipLg
                        glyphSize: 20
                        glyph: "\ue043"
                        available: root.activePlayer !== null && root.activePlayer.shuffleSupported
                        active: root.activePlayer !== null && root.activePlayer.shuffle
                        onTriggered: if (root.activePlayer)
                            root.activePlayer.shuffle = !root.activePlayer.shuffle
                    }
                    UI.CtlChip {
                        id: prevChip
                        anchors.verticalCenter: parent.verticalCenter
                        opacity: root.sharedOpacity
                        inert: root.ghostShared
                        size: root.chipLg
                        glyphSize: 20
                        glyph: "\ue045"
                        tip: Services.I18n.t("kb.prevTrack")
                        available: root.activePlayer !== null && root.activePlayer.canGoPrevious
                        onTriggered: if (root.activePlayer) { Services.AppState.mediaStep(-1); root.activePlayer.previous() }
                    }
                    UI.CtlChip {
                        id: playChip
                        anchors.verticalCenter: parent.verticalCenter
                        opacity: root.sharedOpacity
                        inert: root.ghostShared
                        size: root.playLg
                        glyphSize: 24
                        glyph: root.playGlyph
                        available: root.hasPlayer
                        active: root.activePlayer !== null && root.activePlayer.isPlaying
                        onTriggered: if (root.activePlayer) root.activePlayer.togglePlaying()
                    }
                    UI.CtlChip {
                        id: nextChip
                        anchors.verticalCenter: parent.verticalCenter
                        opacity: root.sharedOpacity
                        inert: root.ghostShared
                        size: root.chipLg
                        glyphSize: 20
                        glyph: "\ue044"
                        tip: Services.I18n.t("kb.nextTrack")
                        available: root.activePlayer !== null && root.activePlayer.canGoNext
                        onTriggered: if (root.activePlayer) { Services.AppState.mediaStep(1); root.activePlayer.next() }
                    }
                    // The words, on or off. The band is the default and this
                    // only takes it away -- so the chip shows up only where
                    // there is a band to close, and remembers the answer.
                    UI.CtlChip {
                        id: lyricChip
                        anchors.verticalCenter: parent.verticalCenter
                        // Opens and closes in width, so the row glides rather than jumps.
                        property real amt: root.lyricChip && Services.Lyrics.has ? 1 : 0
                        Behavior on amt { NumberAnimation { duration: Services.Sizes.msPronounced; easing.type: Services.Sizes.easeOut } }
                        visible: amt > 0.01
                        width: root.chipLg * amt
                        clip: true
                        opacity: root.beat(2) * amt
                        transform: Translate { y: root.lift(2) }
                        scale: 0.7 + 0.3 * amt
                        size: root.chipLg
                        glyphSize: 20
                        glyph: "\uec0b"
                        active: root.lyricsActive
                        onTriggered: {
                            if (root.offerLyrics) Services.Prefs.mediaLyrics = !Services.Prefs.mediaLyrics
                            else root.lyricsPressed()
                        }
                    }
                    // Repeat cycles the three MPRIS states, and says which one
                    // it is with the glyph: the whole list, or this one track.
                    UI.CtlChip {
                        anchors.verticalCenter: parent.verticalCenter
                        opacity: root.beat(2)
                        transform: Translate { y: root.lift(2) }
                        size: root.chipLg
                        glyphSize: 20
                        glyph: (root.activePlayer !== null
                                && root.activePlayer.loopState === MprisLoopState.Track)
                               ? "\ue041" : "\ue040"
                        available: root.activePlayer !== null && root.activePlayer.loopSupported
                        active: root.activePlayer !== null
                                && root.activePlayer.loopState !== MprisLoopState.None
                        onTriggered: {
                            if (!root.activePlayer) return
                            const p = root.activePlayer
                            p.loopState = p.loopState === MprisLoopState.None ? MprisLoopState.Playlist
                                        : p.loopState === MprisLoopState.Playlist ? MprisLoopState.Track
                                        : MprisLoopState.None
                        }
                    }
                }
            }
        }

        // ── Spectrum column ─────────────────────────────────────────────
        // Cava used to wash the whole card as a backdrop. It has its own room
        // now: bars laid on their side and mirrored about the centre line, so
        // the column reads as a swell rather than a row of teeth.
        Item {
            id: cavaCol
            // Switched off it takes no room either.
            visible: root.showSpectrum && root.hearing && !root.stacked
            Layout.preferredWidth: cavaCol.visible ? root.cavaW : 0
            Layout.preferredHeight: root.artSize
            Layout.alignment: Qt.AlignVCenter
            // Solid, and no fade when the room goes quiet: silence is said by
            // the bars collapsing onto their axis, not by the column going
            // translucent. A washed cava reads as a screenshot of one.
            opacity: root.beat(4)
            transform: Translate { y: root.lift(4) }
            Behavior on opacity { UI.Anim { speed: Services.Sizes.msPanel } }

            // Axis the bars grow out of. Silence collapses every bar to its cap,
            // and without something to sit on those caps read as a column of
            // stray dots rather than a level meter.
            Rectangle {
                anchors.centerIn: parent
                width: 2
                height: parent.height
                radius: 1
                color: Services.Colors.fillLine
            }

            Canvas {
                id: cavaCanvas
                anchors.fill: parent

                // 96 raw bars in 160 px would be slivers; folded down to two
                // dozen they have room to be read as waves.
                readonly property int rows: 24
                readonly property real barH: 4

                Connections {
                    target: Services.Cava
                    function onBarValuesChanged() { cavaCanvas.requestPaint() }
                }

                onPaint: {
                    const ctx = getContext("2d")
                    ctx.reset()
                    const src = Services.Cava.barValues
                    if (!src || src.length === 0) return

                    const n = rows
                    const group = Math.max(1, Math.floor(src.length / n))
                    let vals = []
                    for (let i = 0; i < n; i++) {
                        let sum = 0
                        for (let k = 0; k < group; k++) sum += src[i * group + k] || 0
                        vals.push(Math.max(0, Math.min(100, sum / group)) / 100)
                    }
                    // One pass of neighbour averaging: without it the column is
                    // noise, with it the peaks roll.
                    const sm = vals.map((v, i) => (vals[Math.max(0, i - 1)] + v
                                                 + vals[Math.min(n - 1, i + 1)]) / 3)

                    const gap = (height - n * barH) / (n - 1)
                    const cx = width / 2
                    const maxLen = width / 2

                    // The accent itself, not a mix with the plate: the bars are
                    // the one thing on the card that IS the sound.
                    ctx.fillStyle = Services.Colors.ghost
                    for (let i = 0; i < n; i++) {
                        const half = Math.max(barH / 2, sm[i] * maxLen)
                        const y = i * (barH + gap)
                        ctx.beginPath()
                        ctx.roundedRect(cx - half, y, half * 2, barH, barH / 2, barH / 2)
                        ctx.fill()
                    }
                }
            }
        }
    }

    // Clicking anywhere else on the card closes the list.
    MouseArea {
        anchors.fill: parent
        visible: root.pickOpen && !root.menuOutside
        onClicked: root.pickOpen = false
    }
    PlayerMenu {
        open: root.pickOpen && !root.menuOutside
        x: Math.max(0, Math.min(root.width - width, root.pickX - width / 2))
        y: root.pickY - height - 6
        onPicked: root.pickOpen = false
    }
}
