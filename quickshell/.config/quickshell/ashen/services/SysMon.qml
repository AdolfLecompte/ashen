pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick

// Hardware stats + process list. Everything here used to live inside
// SettingsSystemTab; it now feeds the Process panel instead.
// Polling only runs while `active` is true, so nothing is sampled unless
// the panel is on screen.
Singleton {
    id: root

    // Who is reading the numbers right now. Two surfaces want them (the Process
    // panel and the desktop widget) and a plain flag meant the one that closed
    // switched sampling off under the one still on screen.
    // A claim comes in one of two weights. FULL wakes all five probes every
    // 1.5 s -- two of them, `sensors` and `nvidia-smi`, are not cheap. LIGHT
    // wants the two readings a glance needs, cpu and memory, and is happy with
    // them every few seconds.
    //
    // The distinction is not tidiness. A bar pill on a full claim measured 2.81%
    // of a core against a shell that otherwise idles at 0.18%: fifteen times the
    // whole rest of it, to draw two numbers. What a surface asks for has to be
    // what it shows.
    property var claims: ({})
    readonly property bool active: Object.keys(root.claims).length > 0
    readonly property bool deep: Object.keys(root.claims).some(k => root.claims[k] === "full")
    function claim(who, on, weight) {
        const next = Object.assign({}, root.claims)
        if (on) next[who] = weight === "light" ? "light" : "full"
        else delete next[who]
        root.claims = next
    }

    property real cpuPercent: 0
    property real cpuTemp: 0
    property real prevCpuTotal: 0
    property real prevCpuIdle: 0

    property real ramUsedMB: 0
    property real ramTotalMB: 0

    property real diskUsedGB: 0
    property real diskTotalGB: 0
    property int diskPercent: 0

    property string gpuInfo: "..."
    property real gpuUsage: 0
    property real gpuTemp: 0
    // hybrid laptop: the dGPU sleeps (runtime_status = suspended) and polling
    // nvidia-smi would wake it up, so fall back to the iGPU clock instead
    property bool dgpuAwake: false
    property real igpuFreq: 0
    property real igpuMaxFreq: 0
    // dGPU asleep: report how hard the iGPU is clocking instead
    readonly property real gpuPercent: dgpuAwake
        ? gpuUsage
        : (igpuMaxFreq > 0 ? (igpuFreq / igpuMaxFreq) * 100 : 0)

    property real netRxKBs: 0
    property real netTxKBs: 0
    property real prevRxBytes: -1
    property real prevTxBytes: -1


    onActiveChanged: if (active) sample()
    // The one-off reads and the expensive ones wait for somebody who shows them.
    onDeepChanged: if (deep) {
        // the static bits only need one read, ever
        if (gpuInfo === "...") gpuProc.running = true
        // rates need two samples, so drop the stale baseline
        prevRxBytes = -1
        prevTxBytes = -1
        sample()
        diskProc.running = true
    }

    // cpu and memory are two reads of /proc and cost nothing worth counting.
    // The other three are a temperature sensor, a GPU query and a rate that
    // needs two samples to mean anything -- only a surface that shows them asks.
    function sample() {
        root.readCpu()
        root.readRam()
        if (!root.deep) return
        root.remember()
        root.readNet()
        root.readTemp()
        root.readGpu()
    }

    // The last minute or so of the readings that move, oldest first, for the
    // meters that draw a past. Kept only while something is showing it: a
    // history nobody reads is not worth a timer. Each push reads the value the
    // previous sample left, which lags the number beside it by one tick --
    // invisible at this rate.
    readonly property int historyLen: 48
    property var cpuHistory: []
    property var gpuHistory: []
    property var netHistory: []
    function push(list, v) {
        const next = list.concat([Math.max(0, Math.min(1, v))])
        return next.length > root.historyLen ? next.slice(next.length - root.historyLen) : next
    }
    function remember() {
        root.cpuHistory = root.push(root.cpuHistory, root.cpuPercent / 100)
        root.gpuHistory = root.push(root.gpuHistory, root.gpuPercent / 100)
        // Traffic has no ceiling, so it is read on a log scale: 20 MB/s fills
        // a tick and the first kilobytes still show.
        const kb = root.netRxKBs + root.netTxKBs
        root.netHistory = root.push(root.netHistory, Math.log(1 + kb) / Math.log(1 + 20480))
    }

    Timer {
        // A panel you are reading wants 1.5 s. A pill you glance at does not,
        // and paying panel rates for a glance is what made it expensive.
        interval: root.deep ? 1500 : 4000
        running: root.active
        repeat: true
        onTriggered: root.sample()
    }
    Timer {
        interval: 10000
        running: root.deep
        repeat: true
        onTriggered: diskProc.running = true
    }


    // Read in-process: this comment used to say these two cost nothing worth
    // counting while each one was a shell and a grep.
    SysFile { id: statFile; path: "/proc/stat" }
    function readCpu() {
        let parts = statFile.read().split("\n")[0].trim().split(/\s+/).slice(1).map(Number)
        if (parts.length < 5) return
        let idle = parts[3] + (parts[4] || 0)
        let total = parts.reduce((a, b) => a + b, 0)
        if (root.prevCpuTotal > 0) {
            let totalDiff = total - root.prevCpuTotal
            let idleDiff = idle - root.prevCpuIdle
            if (totalDiff > 0) {
                root.cpuPercent = Math.max(0, Math.min(100, 100 * (1 - idleDiff / totalDiff)))
            }
        }
        root.prevCpuTotal = total
        root.prevCpuIdle = idle
    }

    // The CPU package temperature, read in-process off the sensor `sensors`
    // would have printed. Found once: it was a shell, sensors and three greps
    // every sample.
    SysFile { id: tempFile }
    property bool tempLooked: false
    function readTemp() {
        if (tempFile.path === "") { if (!root.tempLooked) tempFinder.running = true; return }
        const t = parseInt(tempFile.read())
        root.cpuTemp = isNaN(t) ? 0 : t / 1000
    }
    Process {
        id: tempFinder
        command: ["sh", "-c",
            "for h in /sys/class/hwmon/hwmon*; do case $(cat $h/name 2>/dev/null) in coretemp|k10temp|zenpower) " +
            "for l in $h/temp*_label; do grep -qiE '^(Package id 0|Tctl|Tdie)$' $l 2>/dev/null && { echo ${l%_label}_input; exit; }; done; " +
            "[ -r $h/temp1_input ] && { echo $h/temp1_input; exit; };; esac; done"]
        stdout: StdioCollector {
            onStreamFinished: {
                root.tempLooked = true
                const path = text.trim()
                if (path !== "") { tempFile.path = path; root.readTemp() }
            }
        }
    }

    // Used is total minus AVAILABLE, the same sum `free` does -- not total
    // minus free, which counts the page cache as used and reads a healthy
    // machine as nearly full.
    SysFile { id: memFile; path: "/proc/meminfo" }
    function readRam() {
        const kb = {}
        for (const line of memFile.read().split("\n")) {
            const m = line.match(/^(MemTotal|MemAvailable):\s+(\d+)/)
            if (m) kb[m[1]] = parseInt(m[2])
        }
        if (!(kb.MemTotal > 0) || kb.MemAvailable === undefined) return
        root.ramTotalMB = Math.floor(kb.MemTotal / 1024)
        root.ramUsedMB = Math.floor((kb.MemTotal - kb.MemAvailable) / 1024)
    }

    Process {
        id: diskProc
        command: ["sh", "-c", "df -BG --output=used,size,pcent / | tail -1"]
        running: false
        stdout: StdioCollector {
            onStreamFinished: {
                let parts = text.trim().split(/\s+/)
                if (parts.length === 3) {
                    root.diskUsedGB = parseFloat(parts[0].replace("G", "")) || 0
                    root.diskTotalGB = parseFloat(parts[1].replace("G", "")) || 0
                    root.diskPercent = parseInt(parts[2].replace("%", "")) || 0
                }
            }
        }
    }

    Process {
        id: gpuProc
        command: ["sh", "-c", "lspci | grep -E 'VGA|3D controller'"]
        running: false
        stdout: StdioCollector {
            onStreamFinished: {
                let lines = text.trim().split("\n").filter(l => l.length > 0)
                root.gpuInfo = lines.length > 0 ? lines.map(l => l.split(": ").pop()).join(" / ") : "Unknown"
            }
        }
    }

    // The GPU, read like /proc/stat: three kernel files in-process each sample,
    // and `nvidia-smi` only when the discrete card is actually awake. A shell
    // per sample for a card that is asleep nearly always was the widget's
    // whole cost. The paths are found once.
    property bool gpuLooked: false
    Process {
        id: gpuFinder
        command: ["sh", "-c",
            "ls -d /sys/bus/pci/drivers/nvidia/0000:*/power/runtime_status 2>/dev/null | head -1; " +
            "ls /sys/class/drm/card*/gt_cur_freq_mhz 2>/dev/null | head -1; " +
            "ls /sys/class/drm/card*/gt_max_freq_mhz 2>/dev/null | head -1"]
        stdout: StdioCollector {
            onStreamFinished: {
                const l = text.split("\n")
                nvStatus.path = (l[0] || "").trim()
                freqCur.path = (l[1] || "").trim()
                freqMax.path = (l[2] || "").trim()
                root.gpuLooked = true
                root.readGpu()
            }
        }
    }
    SysFile { id: nvStatus }
    SysFile { id: freqCur }
    SysFile { id: freqMax }
    function readGpu() {
        if (!root.gpuLooked) { gpuFinder.running = true; return }
        root.igpuFreq = freqCur.path !== "" ? (parseFloat(freqCur.read()) || 0) : 0
        root.igpuMaxFreq = freqMax.path !== "" ? (parseFloat(freqMax.read()) || 0) : 0
        if (nvStatus.path !== "" && nvStatus.read() === "active") {
            nvSmi.running = true
        } else {
            root.dgpuAwake = false
            root.gpuUsage = 0
            root.gpuTemp = 0
        }
    }
    Process {
        id: nvSmi
        command: ["nvidia-smi", "--query-gpu=utilization.gpu,temperature.gpu", "--format=csv,noheader,nounits"]
        stdout: StdioCollector {
            onStreamFinished: {
                const parts = text.trim().split(",").map(v => parseFloat(v.trim()))
                if (parts.length < 2 || isNaN(parts[0])) { root.dgpuAwake = false; return }
                root.gpuUsage = parts[0] || 0
                root.gpuTemp = parts[1] || 0
                root.dgpuAwake = true
            }
        }
    }

    // Every interface but loopback, summed; read in-process like /proc/stat.
    SysFile { id: netFile; path: "/proc/net/dev" }
    function readNet() {
        let rx = 0, tx = 0
        for (const line of netFile.read().split("\n").slice(2)) {
            const p = line.trim().split(/[:\s]+/)
            if (p.length < 10 || p[0] === "lo") continue
            rx += parseFloat(p[1]) || 0
            tx += parseFloat(p[9]) || 0
        }
        if (root.prevRxBytes >= 0) {
            root.netRxKBs = Math.max(0, (rx - root.prevRxBytes) / 1024 / 1.5)
            root.netTxKBs = Math.max(0, (tx - root.prevTxBytes) / 1024 / 1.5)
        }
        root.prevRxBytes = rx
        root.prevTxBytes = tx
    }
}
