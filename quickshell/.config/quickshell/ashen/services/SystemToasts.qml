pragma Singleton
import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower
import QtQuick
import "root:/services" as Services

// Says out loud what the machine just did on its own: a lock key flipped, the layout,
// language or city changed, the charger came or went, the power profile moved, the
// battery ran low, do not disturb or keep awake changed, a recording started.
// Never at startup: Notifications.initialized is the gate.
Singleton {
    id: root

    property string lastPowerProfile: ""
    function arm() { root.lastPowerProfile = root.profileIds[PowerProfiles.profile] || "" }

    // Caps Lock and Num Lock are read by services/Keyboard.qml, which owns the
    // keyboard; this only says so out loud when one of them flips.
    Connections {
        target: Services.Keyboard
        function onCapsLockChanged() {
            if (!Services.Notifications.initialized) return
            Services.Notifications.addSystemToast(Services.I18n.t(Services.Keyboard.capsLock ? "toast.capsOn" : "toast.capsOff"),
                                "\ue318", false, "capslock")
        }
        function onNumLockChanged() {
            if (!Services.Notifications.initialized) return
            Services.Notifications.addSystemToast(Services.I18n.t(Services.Keyboard.numLock ? "toast.numOn" : "toast.numOff"),
                                "\uf2af", false, "numlock")
        }
    }

    // The keyboard layout, the shell's language and the weather's city: said
    // when they change, never when they first arrive at startup.
    property string lastKbLayout: ""
    property string lastLang: ""
    property string lastCity: ""
    Connections {
        target: Services.Keyboard
        function onCodeChanged() {
            const c = Services.Keyboard.code
            if (c === "") return
            if (Services.Notifications.initialized && root.lastKbLayout !== "" && c !== root.lastKbLayout)
                Services.Notifications.addSystemToast(Services.I18n.t("toast.layout", { l: Services.Keyboard.label }),
                                    "\ue312", false, "kblayout")
            root.lastKbLayout = c
        }
    }
    // On the dictionary, not the pref: the toast speaks the new language.
    Connections {
        target: Services.I18n
        function onDictChanged() {
            const l = Services.I18n.lang
            if (Services.Notifications.initialized && root.lastLang !== "" && l !== root.lastLang)
                Services.Notifications.addSystemToast(Services.I18n.t("toast.language",
                                    { l: Services.I18n.entry(l).label.toUpperCase() }),
                                    "\ue8e2", false, "language")
            root.lastLang = l
        }
    }
    Connections {
        target: Services.Weather
        function onCityChanged() {
            const c = Services.Weather.city
            if (c === "") return
            if (Services.Notifications.initialized && root.lastCity !== "" && c !== root.lastCity)
                Services.Notifications.addSystemToast(Services.I18n.t("toast.location", { c: c.toUpperCase() }),
                                    "\uf1db", false, "weatherloc")
            root.lastCity = c
        }
    }

    // --- Cargador conectado/desconectado ---
    property bool lastCharging: false
    // The mains supply is named per machine -- AC0, ADP1, ACAD -- so it is found
    // once, by its type, and then read in-process on every poll. It used to be a
    // shell and a cat every two seconds for a single digit.
    SysFile { id: mainsFile }
    Process {
        id: mainsFinder
        running: true
        command: ["sh", "-c",
            "for d in /sys/class/power_supply/*; do " +
            "[ \"$(cat \"$d/type\" 2>/dev/null)\" = Mains ] && { printf %s \"$d/online\"; break; }; done"]
        stdout: StdioCollector {
            onStreamFinished: {
                mainsFile.path = text.trim()
                root.checkCharger()
            }
        }
    }
    function checkCharger() {
        let val = mainsFile.path === "" ? "" : mainsFile.read()
        if (val === "") return
        let charging = val === "1"
        if (Services.Notifications.initialized && charging !== root.lastCharging) {
            Services.Notifications.addSystemToast(Services.Voice.pick(charging ? "charger.in" : "charger.out"),
                                charging ? "" : "", false, "charger",
                                { title: Services.I18n.t(charging ? "toast.pluggedIn" : "toast.unplugged") })
        }
        root.lastCharging = charging
    }
    Timer {
        interval: 2000
        running: true
        repeat: true
        onTriggered: root.checkCharger()
    }

    // Power profile changes, read off the daemon's own property. It used to be
    // `powerprofilesctl monitor`, a subcommand newer daemons dropped: it exited
    // at once and the restart-on-exit relaunched python several times a second.
    readonly property var profileIds: ["power-saver", "balanced", "performance"]
    Connections {
        target: PowerProfiles
        function onProfileChanged() {
            const line = root.profileIds[PowerProfiles.profile] || ""
            if (line === "") return
            if (Services.Notifications.initialized && root.lastPowerProfile !== "" && line !== root.lastPowerProfile) {
                const profIcon = line === "power-saver" ? "\uec1a"
                    : line === "performance" ? "\ueb9b" : "\ueaf6"
                Services.Notifications.addSystemToast(Services.I18n.t("toast.profile", { p: line.toUpperCase() }), profIcon, false, "powerprofile")
            }
            root.lastPowerProfile = line
        }
    }
    // --- Low battery warnings (20/10/5%), once per threshold ---
    property bool warned20: false
    property bool warned10: false
    property bool warned5: false

    Connections {
        target: Services.Battery
        function onLevelChanged() {
            if (Services.Battery.charging) return
            let lvl = Services.Battery.level
            if (lvl <= 5 && !root.warned5) {
                root.warned5 = true
                Services.Notifications.addSystemToast(Services.Voice.pick("battery.critical"), "", false,
                                    "battery5", { title: Services.I18n.t("toast.battery", { n: 5 }) })
            } else if (lvl <= 10 && !root.warned10) {
                root.warned10 = true
                Services.Notifications.addSystemToast(Services.Voice.pick("battery.critical"), "", false,
                                    "battery10", { title: Services.I18n.t("toast.battery", { n: 10 }) })
            } else if (lvl <= 20 && !root.warned20) {
                root.warned20 = true
                Services.Notifications.addSystemToast(Services.Voice.pick("battery.low"), "", false,
                                    "battery20", { title: Services.I18n.t("toast.battery", { n: 20 }) })
            }
        }
        function onChargingChanged() {
            if (Services.Battery.charging) {
                root.warned20 = false
                root.warned10 = false
                root.warned5 = false
            }
        }
    }

    // System notice when Do Not Disturb is toggled
    Connections {
        target: Services.Session
        function onDoNotDisturbChanged() {
            // Reading the saved value back at startup is not something the user
            // did, so it gets no notice. Session sets `prefsRestored` last for
            // exactly this reason -- and the toast fired during the restore came
            // out wordless anyway, because Voice's bank is read from disk and
            // had not landed yet.
            if (!Services.Session.prefsRestored) return
            Services.Notifications.addSystemToast(
                Services.Voice.pick(Services.Session.doNotDisturb ? "dnd.on" : "dnd.off"),
                "",
                false,
                "dnd",
                { title: Services.I18n.t(Services.Session.doNotDisturb ? "toast.dndOn" : "toast.dndOff") }
            )
        }
        function onKeepAwakeModeChanged() {
            if (!Services.Session.prefsRestored) return
            const m = Services.Session.keepAwakeMode
            Services.Notifications.addSystemToast(
                Services.Voice.pick("awake." + m),
                "\uefef",
                false,
                "keepawake",
                { title: Services.I18n.t(m === "off" ? "toast.awakeOff"
                       : m === "locks" ? "toast.awakeLocks" : "toast.awakeOn") }
            )
        }
    }
    Connections {
        target: Services.Recorder
        function onRecordingChanged() {
            Services.Notifications.addSystemToast(
                Services.Voice.pick(Services.Recorder.recording ? "record.start" : "record.stop"),
                "",
                false,
                "recording",
                { title: Services.I18n.t(Services.Recorder.recording ? "toast.recording" : "toast.recStopped") }
            )
        }
    }
}
