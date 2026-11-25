pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick

// The screen recording and the area screenshot. The pid/start files are the source of truth, so a shell restart picks an ongoing recording back up.
Singleton {
    id: root

    Component.onCompleted: recordingCheckProc.running = true
    function arm() {}

    Process {
        id: recordingCheckProc
        command: ["sh", "-c", "PID=$(cat \"$HOME\"/.cache/ashen_recording.pid 2>/dev/null); if [ -n \"$PID\" ] && kill -0 \"$PID\" 2>/dev/null; then cat \"$HOME\"/.cache/ashen_recording_start 2>/dev/null; else rm -f \"$HOME\"/.cache/ashen_recording.pid \"$HOME\"/.cache/ashen_recording_start; fi"]
        running: false
        stdout: StdioCollector {
            onStreamFinished: {
                let t = text.trim()
                if (t.length > 0) {
                    let startMs = parseFloat(t)
                    if (!isNaN(startMs)) {
                        root.recording = true
                        root.recordingStartTime = startMs
                    }
                }
            }
        }
    }
    // Screen recording: the pid/start files are the source of truth, so a
    // shell restart picks an ongoing recording back up (recordingCheckProc).
    function startRecording() {
        let startMs = Date.now()
        // Settings > Sound > Screen Recording may point somewhere else
        let dir = Prefs.recordDir !== "" ? Prefs.recordDir : Paths.recordings
        let path = dir + "/ashen_" + startMs + ".mp4"
        // Desktop audio is opt-out: the sink monitor is what makes a recording
        // of a video usable, but a silent capture must stay possible.
        let audio = Prefs.recordAudio ? " --audio=\"$(pactl get-default-sink).monitor\"" : ""
        // The folder and file as argv ($1, $2): a name with a quote must not break the command.
        Quickshell.execDetached(["sh", "-c",
            'mkdir -p "$1"; wf-recorder' + audio + ' -c libx264 -x yuv420p -p color_range=tv -p colorspace=bt709 -p color_primaries=bt709 -p color_trc=bt709 -f "$2" & echo $! > "$HOME"/.cache/ashen_recording.pid; echo "$3" > "$HOME"/.cache/ashen_recording_start',
            "sh", dir, path, String(startMs)])
        root.recording = true
        root.recordingStartTime = startMs
    }
    // A wf-recorder the shell did not start is adopted; one that died is dropped.
    property bool recordingExternal: false
    // Quick while recording, so a recorder that died is dropped soon; slow
    // otherwise, since it is a shell and a pgrep every time.
    Timer {
        interval: root.recording ? 5000 : 15000
        running: true
        repeat: true
        onTriggered: recordingSyncProc.running = true
    }
    Process {
        id: recordingSyncProc
        command: ["sh", "-c", "PID=$(cat \"$HOME\"/.cache/ashen_recording.pid 2>/dev/null); if [ -n \"$PID\" ] && kill -0 \"$PID\" 2>/dev/null; then echo own; elif P=$(pgrep -x -o wf-recorder); then echo \"ext $(ps -o etimes= -p $P | tr -d ' ')\"; else echo none; fi"]
        stdout: StdioCollector {
            onStreamFinished: {
                const t = text.trim()
                if (t.startsWith("ext ")) {
                    if (!root.recording) {
                        root.recordingExternal = true
                        root.recordingStartTime = Date.now() - parseInt(t.slice(4)) * 1000
                        root.recording = true
                    }
                } else if (t === "none" && root.recording
                           && Date.now() - root.recordingStartTime > 4000) {
                    root.recording = false
                    root.recordingExternal = false
                }
            }
        }
    }

    function stopRecording() {
        if (root.recordingExternal) {
            Quickshell.execDetached(["pkill", "-INT", "-x", "wf-recorder"])
            root.recordingExternal = false
            root.recording = false
            return
        }
        Quickshell.execDetached(["sh", "-c",
            "PID=$(cat \"$HOME\"/.cache/ashen_recording.pid 2>/dev/null); [ -n \"$PID\" ] && kill -INT \"$PID\"; rm -f \"$HOME\"/.cache/ashen_recording.pid \"$HOME\"/.cache/ashen_recording_start"
        ])
        root.recording = false
    }
    function toggleRecording() {
        if (root.recording) root.stopRecording()
        else root.startRecording()
    }
    // An area screenshot, the same one SUPER+SHIFT+S takes.
    function screenshotArea() {
        Quickshell.execDetached(["sh", "-c",
            "DEFAULT_TARGET_DIR=\"$HOME/Pictures/Screenshots\" SLURP_ARGS=\"-b 12121a99 -s 00000000 -c 6e6e7aff -w 2 -d\" grimblast copysave area && qs ipc -c ashen call notifications screenshot"])
    }

    property bool recording: false
    property real recordingStartTime: 0
    // How long it has been running, as mm:ss. Here rather than in the pill:
    // the pill is a control and can be taken off the bar, but the recording
    // carries on, and whatever is showing it then needs the same number.
    property string recordingElapsed: "00:00"
    Timer {
        interval: 1000
        running: root.recording
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            const secs = Math.max(0, Math.floor((Date.now() - root.recordingStartTime) / 1000))
            const m = Math.floor(secs / 60)
            const s = secs % 60
            root.recordingElapsed = (m < 10 ? "0" + m : m) + ":" + (s < 10 ? "0" + s : s)
        }
    }
}
