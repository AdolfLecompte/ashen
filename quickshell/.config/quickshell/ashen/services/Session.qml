pragma Singleton
import Quickshell
import QtQuick

// What is true of the session as a whole: is it locked, do not disturb, keep awake. The live values stay here and Prefs only holds the seed.
Singleton {
    id: root

    // Prefs may already be loaded by the time this singleton is built, in which
    // case onLoadedChanged never fires -- so try the restore here too.
    Component.onCompleted: root.restoreQuickToggles()
    function arm() {}

    // Asked for by anything in-process that wants the session locked, so it
    // does not have to shell out to `qs ipc call lockscreen lock`. The lock
    // surface listens; nothing else needs to know it exists.
    signal lockRequested()
    // Is the lock screen up? Published by it, for what has to stop while nobody
    // is at the machine -- screen time does not count the lock screen.
    property bool sessionLocked: false

    // "off" | "locks" | "full" -- see Prefs.keepAwakeMode. The bool below is
    // kept because plenty of things only ever asked "is it on at all", and a
    // rename across all of them buys nothing.
    property string keepAwakeMode: "off"
    readonly property bool keepAwake: root.keepAwakeMode !== "off"

    property bool doNotDisturb: false
    // What the notification gate actually asks. Game mode is quiet without
    // touching the user's own switch, so there is nothing to put back after.
    readonly property bool quiet: root.doNotDisturb || Game.on

    // ── Quick toggles that outlive a restart ──────────────────────────────
    // The live value stays here (everything reads AppState), Prefs only holds
    // the seed. Prefs loads async, so restoring before `loaded` would hand back
    // the default and write that default straight over the saved one.
    property bool prefsRestored: false
    function restoreQuickToggles() {
        if (root.prefsRestored || !Prefs.loaded) return
        root.doNotDisturb = Prefs.doNotDisturb
        root.keepAwakeMode = Prefs.keepAwakeMode
        // Set last: the change handlers below key on it to tell a restore from
        // a user flip, and a restore must not write back over what it just read.
        root.prefsRestored = true
    }
    Connections {
        target: Prefs
        function onLoadedChanged() { root.restoreQuickToggles() }
    }
    onDoNotDisturbChanged: if (root.prefsRestored) Prefs.doNotDisturb = root.doNotDisturb
    // hypridle is what actually blanks the screen, so the toggle has to reach it
    // no matter where it was flipped (settings, launcher, IPC). Storing it is
    // enough: Idle watches Prefs.keepAwake and rewrites its config from there.
    // The daemon is never killed — it also locks the session before a suspend,
    // and that must survive Keep Awake.
    onKeepAwakeModeChanged: if (root.prefsRestored) Prefs.keepAwakeMode = root.keepAwakeMode
}
