pragma Singleton
import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris
import QtQuick

// Transport for the media keys, and the one cover every surface draws.
Singleton {
    id: root

    // Every player with something loaded. Each surface reads `player` from
    // here: with two playing, each one picked the first on its own, and the
    // one you could pause was never the one you meant.
    readonly property var live: Mpris.players.values.filter(p => p.playbackState !== MprisPlaybackState.Stopped)
    // Picked by hand from the card; kept while that player is still there.
    property var chosen: null
    onLiveChanged: if (root.chosen !== null && root.live.indexOf(root.chosen) === -1) root.chosen = null
    readonly property var player: {
        const live = root.live
        if (live.length === 0) return null
        if (root.chosen !== null && live.indexOf(root.chosen) !== -1) return root.chosen
        const playing = live.find(p => p.isPlaying)
        return playing !== undefined ? playing : live[0]
    }
    // The next source along, for the card's switch.
    function cycle() {
        const live = root.live
        if (live.length < 2) return
        root.chosen = live[(live.indexOf(root.player) + 1) % live.length]
    }
    function nameOf(p) { return p ? (p.identity || p.desktopEntry || "") : "" }

    // Is anything playing right now, on any player.
    readonly property bool playing: Mpris.players.values.some(p => p.isPlaying)

    // The cover, held on the last player through the few ms MPRIS drops to
    // nothing between tracks, so no surface ever blinks empty. Straight from
    // the player: the lyrics widget always read it this way and was the one
    // surface that never showed a wrong cover.
    property var held: null
    onPlayerChanged: {
        if (root.player !== null) { drop.stop(); root.held = root.player }
        else drop.restart()
    }
    Component.onCompleted: root.held = root.player
    Timer { id: drop; interval: 400; onTriggered: root.held = null }
    // Browsers hand MPRIS a 150 px thumbnail; a full-size cover is looked up
    // on Deezer by artist and title, cached, and used when it is found.
    // Spotify already hands MPRIS the real, full-size cover of the track on
    // screen: it is used as it comes, and nothing is looked up.
    readonly property bool ownCover: root.nameOf(root.held).toLowerCase().indexOf("spotify") !== -1
    readonly property string art: root.ownCover ? (root.held.trackArtUrl || "")
        : root.hiArt !== "" ? root.hiArt
        : root.held ? (root.held.trackArtUrl || "") : ""

    // ── Full-size covers ────────────────────────────────────────────────
    property string hiArt: ""
    readonly property string artist: root.held ? (root.held.trackArtist || "") : ""
    // YouTube titles carry "(Official Video)" and the like: drop the brackets.
    readonly property string title: root.held
        ? String(root.held.trackTitle || "").replace(/\s*[\(\[][^\)\]]*[\)\]]/g, "").trim() : ""
    readonly property string coverKey: root.title === "" ? "" : root.artist + "\u0001" + root.title
    readonly property string coverDir: Paths.cache + "/ashen_art"
    // Computed from the key, never read back from a binding: inside
    // onCoverKeyChanged a derived property may still hold the previous track.
    function fileFor(key) { return key === "" ? "" : root.coverDir + "/" + Qt.md5(key) + ".jpg" }
    // MPRIS updates artist and title one at a time: wait for the pair to settle.
    onCoverKeyChanged: {
        root.hiArt = ""
        coverSettle.restart()
    }
    Timer {
        id: coverSettle
        interval: 400
        onTriggered: root.lookUp()
    }
    function lookUp() {
        if (root.coverKey === "" || root.ownCover) return
        // Every step carries the file it was started for, so a track that
        // changes mid-search can never file its cover under the next one.
        root.reqFile = root.fileFor(root.coverKey)
        root.reqArtist = root.artist
        root.reqTitle = root.title
        coverFind.running = false
        coverSearch.running = false
        coverFind.command = ["sh", "-c", 'test -s "$1" && printf %s "$1"', "sh", root.reqFile]
        coverFind.running = true
    }
    property string reqFile: ""
    property string reqArtist: ""
    property string reqTitle: ""
    property int reqSource: 0
    function showIfCurrent(file) {
        if (file !== "" && file === root.fileFor(root.coverKey)) root.hiArt = "file://" + file
    }

    // A cover is taken only when it is THE track asked for: the same title and
    // the same artist, said however the source says them. Anything less showed
    // another song's album, which is worse than showing the thumbnail.
    function norm(s) {
        return String(s || "").toLowerCase().normalize("NFD").replace(/[\u0300-\u036f]/g, "")
            .replace(/\s*[\(\[][^\)\]]*[\)\]]/g, "").replace(/\s+-\s+.*$/, "")
            .replace(/vevo$/, "").replace(/[^a-z0-9]+/g, " ").trim()
    }
    function sameArtist(a, b) {
        a = root.norm(a).replace(/ topic$/, ""); b = root.norm(b)
        return a !== "" && b !== "" && (a === b || a.indexOf(b) !== -1 || b.indexOf(a) !== -1)
    }
    function isRequested(candTitle, candArtist) {
        const t = root.norm(candTitle)
        return t !== "" && t === root.norm(root.reqTitle) && root.sameArtist(root.reqArtist, candArtist)
    }
    // Where covers come from, in order; each says how to ask and which hit is the cover.
    readonly property var coverSources: [
        { url: "https://api.deezer.com/search", query: "q", extra: [],
          pick: j => { for (const d of (j.data || []))
              if (root.isRequested(d.title, d.artist && d.artist.name) && d.album && d.album.cover_xl) return d.album.cover_xl
              return "" } },
        { url: "https://itunes.apple.com/search", query: "term", extra: ["--data-urlencode", "entity=song", "--data-urlencode", "limit=15"],
          pick: j => { for (const d of (j.results || []))
              if (root.isRequested(d.trackName, d.artistName) && d.artworkUrl100)
                  return d.artworkUrl100.replace(/\/[0-9]+x[0-9]+bb\./, "/1000x1000bb.")
              return "" } }
    ]
    function ask(source) {
        if (source >= root.coverSources.length) return
        const src = root.coverSources[source]
        root.reqSource = source
        coverSearch.running = false
        coverSearch.command = ["sh", "-c",
            'f="$1"; shift; curl -s --max-time 8 -G "$@"; printf "\\n%s" "$f"',
            "sh", root.reqFile, src.url, "--data-urlencode", src.query + "=" + root.reqArtist + " " + root.reqTitle
        ].concat(src.extra)
        coverSearch.running = true
    }
    // Cached already, or ask the sources in turn.
    Process {
        id: coverFind
        stdout: StdioCollector {
            onStreamFinished: {
                if (text !== "") { root.showIfCurrent(text); return }
                root.ask(0)
            }
        }
    }
    Process {
        id: coverSearch
        stdout: StdioCollector {
            onStreamFinished: {
                // The last line is the file this search was started for.
                const cut = text.lastIndexOf("\n")
                const file = text.slice(cut + 1)
                if (file === "" || file !== root.reqFile) return
                let url = ""
                try { url = root.coverSources[root.reqSource].pick(JSON.parse(text.slice(0, cut))) } catch (e) {}
                if (url === "") { root.ask(root.reqSource + 1); return }
                coverGet.command = ["sh", "-c",
                    'mkdir -p "$(dirname "$1")" && curl -s --max-time 10 -o "$1.part" "$2" && mv "$1.part" "$1" && printf %s "$1"',
                    "sh", file, url]
                coverGet.running = false
                coverGet.running = true
            }
        }
    }
    Process {
        id: coverGet
        stdout: StdioCollector {
            // Filed under its own track; shown only if that track still plays.
            onStreamFinished: root.showIfCurrent(text)
        }
    }

    // Saying which way it goes before jumping is the whole point of routing the
    // keys through here: the sweep reads the same flag the buttons set.
    function next() {
        if (root.player === null) return
        Media.stepDir(1)
        if (root.player.canGoNext) root.player.next()
    }
    function previous() {
        if (root.player === null) return
        Media.stepDir(-1)
        if (root.player.canGoPrevious) root.player.previous()
    }
    function playPause() {
        if (root.player !== null) root.player.togglePlaying()
    }

    // Which way the next track change sweeps: +1 forwards, -1 back. Set by
    // whichever transport button was pressed -- pill, panel or lock screen all
    // drive the same two swaps, so the direction cannot live in either of them.
    // A track that simply ends sweeps forwards, which is why it resets.
    property int trackDir: 1
    function stepDir(dir) { root.trackDir = dir }
}
