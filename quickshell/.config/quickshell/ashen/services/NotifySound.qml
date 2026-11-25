pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick

// The sound a notification makes, and the list of sounds the picker offers.
Singleton {
    id: root

    Component.onCompleted: root.refreshSounds()
    function arm() {}

    // ── Sound ──────────────────────────────────────────────────────────────
    // Off by default. A system that makes noise without being asked to is a
    // system you end up muting altogether.
    readonly property string defaultSound: Paths.shellSounds + "/ashen-notif.mp3"

    // What the picker offers: whatever is actually THERE, in the shell's own
    // folder first and the system theme after it. It used to be five names
    // written into the settings page, which is a list that goes stale and says
    // nothing about what the machine has.
    property var soundChoices: []
    function refreshSounds() { soundList.running = false; soundList.running = true }

    Process {
        id: soundList
        running: false
        // Everything in the shell's own folder, whatever it is -- drop a file
        // there and it shows up. From the system theme only the handful that
        // are actually alerts: the set also ships channel tests and phone
        // tones, and a picker with thirty-four entries is not a choice.
        readonly property var themePicks: ["message", "message-new-instant", "bell",
                                           "complete", "dialog-information", "window-attention"]
        command: ["sh", "-c",
                  '[ -d "$1" ] && for f in "$1"/*.ogg "$1"/*.oga "$1"/*.wav "$1"/*.mp3 "$1"/*.flac "$1"/*.opus; do ' +
                  '  [ -f "$f" ] && printf "%s\\n" "$f"; done; ' +
                  'for t in "$HOME"/.local/share/sounds/*/stereo /usr/share/sounds/*/stereo; do ' +
                  '  for n in ' + soundList.themePicks.join(" ") + '; do ' +
                  '    for f in "$t/$n".oga "$t/$n".ogg "$t/$n".wav; do ' +
                  '      [ -f "$f" ] && printf "%s\\n" "$f"; done; done; done',
                  "sh", Paths.shellSounds]
        stdout: StdioCollector {
            onStreamFinished: {
                let out = []
                for (const line of text.split("\n")) {
                    const p = line.trim()
                    if (p === "") continue
                    const parts = p.split("/")
                    const base = parts[parts.length - 1].replace(/\.[^.]+$/, "")
                    // Any installed sound theme; named after it unless it is the default one.
                    const theme = parts.length > 3 && parts[parts.length - 2] === "stereo"
                        ? parts[parts.length - 3] : ""
                    const name = theme !== "" && theme !== "freedesktop" ? base + " · " + theme : base
                    out.push({ path: p, name: name, mine: p.indexOf(Paths.shellSounds) === 0 })
                }
                root.soundChoices = out
            }
        }
    }
    readonly property string soundFile: Prefs.notifySoundFile !== ""
        ? Prefs.notifySoundFile : root.defaultSound

    function playSound(entry) {
        if (!Prefs.notifySound) return
        if (Prefs.notifySoundCriticalOnly && entry.urgency !== 2) return
        // A system toast is the shell talking to itself (screenshot taken,
        // night light on); it already showed you the thing it is about.
        if (entry.source === "system") return
        root.play(root.soundFile)
    }

    // Also used by the Settings preview button.
    function play(file) {
        if (!file || file === "") return
        soundProc.running = false
        // pw-play is part of pipewire, which Ashen already requires; paplay is
        // there for a machine still running the pulse daemon.
        soundProc.command = ["sh", "-c",
                             'pw-play --volume "$2" "$1" 2>/dev/null || paplay "$1" 2>/dev/null',
                             "sh", file, String(Prefs.soundVolume)]
        soundProc.running = true
    }

    Process { id: soundProc; running: false }
}
