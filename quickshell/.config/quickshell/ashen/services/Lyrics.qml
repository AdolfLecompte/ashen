pragma Singleton
import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris
import QtQuick

// Timed lyrics for whatever is playing. MPRIS carries none -- not Brave, not
// Spotify, whose own lyrics are not offered to anyone else -- so they come from
// sources that ask for no key and no account: lrclib.net (exact, then a looser
// search) and NetEase as the last resort, which knows a great deal of Latin and
// Asian music. A song none of them has is a state, not a failure.
Singleton {
    id: root

    // Same sticky read as everywhere else: MPRIS drops to null for a few ms
    // between tracks, and asking for the lyrics of nothing wastes a request.
    readonly property var livePlayer: Media.player
    property var player: null
    onLivePlayerChanged: if (root.livePlayer !== null) root.player = root.livePlayer

    readonly property string title: root.player ? (root.player.trackTitle || "") : ""
    readonly property string artist: root.player ? (root.player.trackArtist || "") : ""
    readonly property real duration: root.player ? (root.player.length || 0) : 0

    // [{ at (seconds), text }], in order. Empty means: asked, nothing there.
    property var lines: []
    property bool loading: false
    readonly property bool has: root.lines.length > 0

    // Which line belongs to a moment. Linear from the top: a song has a few
    // dozen lines, and a binary search here would be a lie about the cost.
    function indexAt(pos) {
        let idx = -1
        for (let i = 0; i < root.lines.length; i++) {
            if (root.lines[i].at <= pos) idx = i
            else break
        }
        return idx
    }

    // A silent stretch is shown as dots, never as an empty space: a line with
    // no words, a long wait before the first line and a long wait between two.
    readonly property string gapText: "…"
    readonly property real longGap: 12

    // [mm:ss.xx] text -- several stamps can share one line.
    function parseLrc(lrc) {
        const raw = []
        for (const row of String(lrc).split("\n")) {
            const text = row.replace(/\[[0-9]{1,3}:[0-9]{2}(\.[0-9]{1,3})?\]/g, "").trim()
            const stamps = row.match(/\[[0-9]{1,3}:[0-9]{2}(\.[0-9]{1,3})?\]/g)
            if (!stamps) continue
            for (const st of stamps) {
                const p = st.slice(1, -1).split(":")
                raw.push({ at: parseInt(p[0]) * 60 + parseFloat(p[1]), text: text || root.gapText })
            }
        }
        raw.sort((x, y) => x.at - y.at)
        const out = []
        if (raw.length > 0 && raw[0].at > root.longGap / 2) out.push({ at: 0, text: root.gapText })
        for (let i = 0; i < raw.length; i++) {
            out.push(raw[i])
            const next = raw[i + 1]
            if (next && raw[i].text !== root.gapText && next.at - raw[i].at > root.longGap)
                out.push({ at: raw[i].at + root.longGap / 2, text: root.gapText })
        }
        return out
    }

    // One track at a time, and never the one already on the screen.
    property string wanted: ""
    onTitleChanged: askSoon.restart()
    onArtistChanged: askSoon.restart()
    Timer {
        id: askSoon
        // The title arrives before the artist, and both flicker on a track
        // change: asking on the first of them asks for a track that never was.
        interval: 900
        onTriggered: root.fetch()
    }

    // The lyrics are looked for in turn, each source only when the one before
    // had nothing. Every step carries the key it was started for, so a track
    // that changes mid-search never files its lyrics under the next one.
    component Http: Process {
        id: p
        property var then: null
        stdout: StdioCollector { onStreamFinished: if (p.then) p.then(text) }
    }
    Http { id: cacheRead }
    Http { id: lrcExact }
    Http { id: lrcSearch }
    Http { id: neSearch }
    Http { id: neLyric }
    Process { id: cacheWrite }

    function get(proc, args, then) {
        proc.running = false
        proc.then = then
        proc.command = ["curl", "-sfG", "--max-time", "8"].concat(args)
        proc.running = true
    }
    function json(text) { try { return JSON.parse(text.trim() || "{}") } catch (e) { return {} } }
    function enc(k, v) { return ["--data-urlencode", k + "=" + v] }

    // Of the candidates, the one that is this song (same title and artist) and
    // closest in length; a cover or a live take of another length loses.
    function best(list, titleOf, artistOf, lengthOf) {
        let pick = null, diff = 1e9
        for (const c of list) {
            if (Media.norm(titleOf(c)) !== Media.norm(root.title) || !Media.sameArtist(root.artist, artistOf(c))) continue
            const d = root.duration > 0 ? Math.abs(lengthOf(c) - root.duration) : 0
            if (d <= 6 && d < diff) { pick = c; diff = d }
        }
        return pick
    }

    function fetch() {
        const key = root.artist + "|" + root.title
        if (root.title === "" || key === root.wanted) return
        root.wanted = key
        root.lines = []
        root.loading = true
        const file = Paths.cache + "/ashen_lyrics_v2/" + Qt.md5(key) + ".json"
        const t = root.title, a = root.artist, dur = String(Math.round(root.duration))
        const live = () => root.wanted === key
        // Cached, a miss included: asking again for a song nobody has costs a
        // request every time it plays.
        cacheRead.running = false
        cacheRead.then = txt => {
            if (!live()) return
            if (txt.trim() !== "") { root.finish(key, file, root.json(txt).lrc || "", false); return }
            root.get(lrcExact, [...root.enc("artist_name", a), ...root.enc("track_name", t), ...root.enc("duration", dur),
                                "https://lrclib.net/api/get"], r1 => {
                if (!live()) return
                const d1 = root.json(r1)
                if (d1.syncedLyrics) { root.finish(key, file, d1.syncedLyrics, true); return }
                root.get(lrcSearch, [...root.enc("q", a + " " + t), "https://lrclib.net/api/search"], r2 => {
                    if (!live()) return
                    const found = root.json(r2)
                    const c2 = root.best((Array.isArray(found) ? found : []).filter(x => x.syncedLyrics),
                        x => x.trackName, x => x.artistName, x => x.duration)
                    if (c2) { root.finish(key, file, c2.syncedLyrics, true); return }
                    root.get(neSearch, ["-H", "Referer: https://music.163.com", "-d", "type=1", "-d", "limit=10",
                                        ...root.enc("s", a + " " + t), "https://music.163.com/api/search/get"], r3 => {
                        if (!live()) return
                        const songs = (root.json(r3).result || {}).songs || []
                        const c3 = root.best(songs, x => x.name, x => (x.artists && x.artists[0] ? x.artists[0].name : ""),
                                             x => x.duration / 1000)
                        if (!c3) { root.finish(key, file, "", true); return }
                        root.get(neLyric, ["-H", "Referer: https://music.163.com", "-d", "lv=1", "-d", "id=" + c3.id,
                                           "https://music.163.com/api/song/lyric"], r4 => {
                            if (!live()) return
                            root.finish(key, file, (root.json(r4).lrc || {}).lyric || "", true)
                        })
                    })
                })
            })
        }
        cacheRead.command = ["sh", "-c", 'cat "$1" 2>/dev/null', "sh", file]
        cacheRead.running = true
    }

    function finish(key, file, lrc, store) {
        if (root.wanted !== key) return
        root.loading = false
        root.lines = lrc !== "" ? root.parseLrc(lrc) : []
        if (!store) return
        cacheWrite.running = false
        // Written to a temp name and renamed, so a killed write cannot leave
        // half a file; the newest three hundred stay, a year of listening is not a cache.
        cacheWrite.command = ["sh", "-c",
            'mkdir -p "$(dirname "$1")" && printf %s "$2" > "$1.tmp" && mv -f "$1.tmp" "$1"; ' +
            'ls -1t "$(dirname "$1")" | tail -n +301 | while read -r o; do rm -f "$(dirname "$1")/$o"; done',
            "sh", file, JSON.stringify({ lrc: lrc })]
        cacheWrite.running = true
    }
}
