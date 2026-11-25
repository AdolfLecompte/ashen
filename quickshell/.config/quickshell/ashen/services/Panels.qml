pragma Singleton
import Quickshell
import QtQuick

import "root:/services" as Services

// Which panels are open, and the one-at-a-time rule that governs them: every pill and every keybind goes through togglePanel.
Singleton {
    id: root

    property bool clipboardVisible: false

    property var bigOverlays: ["launcherVisible", "settingsVisible", "wallpaperVisible", "clipboardVisible", "processVisible"]
    // Every panel that opens on a click. One at a time is not a nicety here:
    // the panels mask the bar's strip out of their input region so the click
    // reaches the pill, which means nothing else is left to close the panel
    // that was already up. `wsPreviewId` is not on the list -- it follows the
    // pointer, it is not something you open.
    readonly property var panelFlags: ["volumeVisible", "batteryVisible", "mediaVisible",
        "notificationsVisible", "settingsVisible", "powerMenuVisible", "calendarVisible",
        "networkVisible", "bluetoothVisible", "usbVisible", "processVisible",
        "clipboardVisible", "launcherVisible", "wallpaperVisible",
        "trayMenuVisible", "switcherVisible", "usageVisible", "timerVisible"]
    // Which screens have their auto-hiding bar out right now. The frame reads it
    // to hand that side over to the bar, so framed looks the same either way.
    property var barRevealed: ({})
    function setBarRevealed(name, on) {
        let m = Object.assign({}, root.barRevealed)
        m[name] = on
        root.barRevealed = m
    }

    // Whether something hanging off a BAR capsule is up: an auto-hiding bar
    // stays out for those, or the panel is left dangling off a bar that walked
    // away. The utility pill's tools are not the bar's business, and neither is
    // a pill the user has taken off it.
    readonly property bool barPanelOpen: {
        for (let id of Pills.arrangeable) {
            const f = Pills.opens(id)
            if (f !== "" && root[f] === true && BarLayout.barSectionOf(id) !== "") return true
        }
        return root.trayMenuVisible === true && BarLayout.barSectionOf("tray") !== ""
    }
    function closeOthers(name) {
        for (let n of root.panelFlags) if (n !== name && root[n] === true) root[n] = false
    }
    // What every pill and every keybind goes through: the one already open
    // steps down, and the one asked for takes its place in a single click.
    function togglePanel(name) {
        const wasOpen = root[name] === true
        root.closeOthers(name)
        root[name] = !wasOpen
    }
    // The timer panel (stopwatch / countdown / pomodoro). `timerMode` is the
    // tool it shows: 0 stopwatch, 1 countdown, 2 pomodoro.
    property int timerMode: 0
    property bool timerVisible: false
    // The big toast under the bar can be sent away; closing the panel brings
    // it back if something is still running.
    property bool timerDropHidden: false
    onTimerVisibleChanged: root.timerDropHidden = false
    function openTimerAt(mode) {
        root.timerMode = mode
        if (!root.timerVisible) root.togglePanel("timerVisible")
    }
    // Is the timer toast in the stack? Asked by TimerToast, which draws it, and
    // ONE place.
    readonly property bool timerBoxOut:
        (!Services.Stopwatch.idle || Services.Countdown.active)
        && !root.timerVisible && !root.timerDropHidden

    // Kept as the name the overlays were written against; the reach is wider now.
    function toggleOverlay(name) { root.togglePanel(name) }
    function closeBigOverlays() {
        for (let n of bigOverlays) root[n] = false
    }

    property bool settingsVisible: false
    property string settingsTab: "system"
    property bool notificationsVisible: false

    property bool volumeVisible: false
    property bool batteryVisible: false
    property bool usageVisible: false

    property bool mediaVisible: false

    // The first-run screen, and the same surface showing what changed after an
    // update. Not in `panelFlags`: it is not one of the bar's panels and must
    // not be swept away by opening one.
    property bool introVisible: false
    // "welcome" or "notes"
    property string introMode: "welcome"
    // Which face of the welcome card: "home" or "about". Here rather than in
    // the panel because it can be asked for before the panel is built.
    property string introPage: "home"

    property bool powerMenuVisible: false
    // The window switcher. It has no pill of its own: the keybind opens it and
    // the same keybind steps through it, so the index lives here too.
    property bool switcherVisible: false
    property int switcherIndex: 0
    // How many windows the panel found. Zero means it has not been built yet:
    // the keybind that OPENS the switcher also asks for a step, and that ask
    // arrives before the panel exists, so it is held here until it does.
    property int switcherCount: 0
    property int switcherPending: 0
    function stepSwitcher(d) {
        if (root.switcherCount <= 0) { root.switcherPending += d; return }
        const n = root.switcherCount
        root.switcherIndex = ((root.switcherIndex + d) % n + n) % n
    }
    property bool calendarVisible: false
    property bool networkVisible: false

    property bool bluetoothVisible: false

    property bool usbVisible: false

    // DBusMenuHandle of the tray item whose menu is open (null = none)
    property var trayMenuHandle: null
    property bool trayMenuVisible: false

    property real trayMenuCenterX: 900
    property real trayMenuCenterY: 60
    function openTrayMenu(item, centerX, centerY) {
        if (root.trayMenuVisible && root.trayMenuHandle === item.menu) {
            root.closeTrayMenu()
            return
        }
        root.closeOthers("trayMenuVisible")
        root.trayMenuHandle = item.menu
        root.trayMenuCenterX = centerX
        root.trayMenuCenterY = centerY !== undefined ? centerY : root.trayMenuCenterY
        root.trayMenuVisible = true
    }
    function closeTrayMenu() {
        root.trayMenuVisible = false
        root.trayMenuHandle = null
    }
    property bool launcherVisible: false
    property bool processVisible: false

    property bool wallpaperVisible: false
    property string networkTab: "wifi"
}
