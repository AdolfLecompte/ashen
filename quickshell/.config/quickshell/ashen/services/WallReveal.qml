pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick

// The "spread" wallpaper change: the old picture holds the screen while the
// script swaps the one underneath, then the new one spreads over it. The script
// drives it over IPC (prepare, then go); this holds the numbers the windows draw.
// It also keeps the list of enabled styles where the script can read it.
Singleton {
    id: root

    property bool active: false
    property string oldPath: ""
    property string newPath: ""
    // "" covers every screen.
    property string output: ""
    property real progress: 0
    // Moves the patches, so no two changes look alike.
    property real seed: 0
    // "spread", "waterup" or "waterdown".
    property string mode: "spread"
    // Per output: its window has both pictures decoded. The script asks before it
    // changes what is underneath, instead of waiting a time it had to guess.
    property var readyOn: ({})
    function report(name, ok) { root.readyOn[name] = ok }
    function isReady() {
        if (!root.active) return false
        const on = root.readyOn
        return root.output === "" ? Object.keys(on).some(k => on[k]) : on[root.output] === true
    }

    // Both pictures are on the screen's windows; the script may now change what is underneath.
    function prepare(oldP, newP, out, kind) {
        anim.stop()
        root.mode = kind === "waterup" || kind === "waterdown" ? kind : "spread"
        root.readyOn = ({})
        root.progress = 0
        root.oldPath = oldP
        root.newPath = newP
        root.output = out
        root.seed = Math.random() * 40
        root.active = true
        // The script gives up on its own if this one never gets its go.
        guard.restart()
    }
    function go() {
        if (!root.active) return
        guard.stop()
        anim.restart()
    }
    function drop() { anim.stop(); guard.stop(); root.active = false }

    NumberAnimation {
        id: anim
        target: root
        property: "progress"
        from: 0
        to: 1
        duration: 1100
        easing.type: Easing.InOutSine
        onFinished: root.active = false
    }
    Timer { id: guard; interval: 8000; onTriggered: root.drop() }

    // ── The enabled styles, as the script reads them ────────────────────
    // One id per line. A file and not an argument: the script is also run at
    // login and by `ashen wallpaper`, with the shell nowhere in the chain.
    function writeStyles() {
        styleProc.command = ["sh", "-c",
            'mkdir -p "$HOME/.cache" && printf "%s\\n" "$1" | tr "," "\\n" > "$HOME/.cache/ashen_wall_styles.txt"',
            "sh", Prefs.wallStyles]
        styleProc.running = true
    }
    Process { id: styleProc; running: false }
    Connections {
        target: Prefs
        function onWallStylesChanged() { if (Prefs.loaded) root.writeStyles() }
        function onLoadedChanged() { if (Prefs.loaded) root.writeStyles() }
    }
    function arm() { if (Prefs.loaded) root.writeStyles() }
}
