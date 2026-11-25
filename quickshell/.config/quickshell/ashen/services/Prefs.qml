// Ashen — persisted user prefs (prefs.json).  by Adolf — github.com/AdolfLecompte
pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick

// User choices that have to survive a shell restart. Everything runtime-only
// (panel visibility, current tab...) belongs in Panels, Session or BarGeometry instead.
Singleton {
    id: root

    // Clock
    property bool clockSeconds: true
    property bool clock24h: false
    // Weather: the API only ever returns celsius, so this is display-only
    // ("C" | "F" | "K") and every consumer goes through Weather.tempString().
    property string uiFont: "Geist"           // UI text face; icons and terminal readouts keep their own
    property string tempUnit: "C"
    // Legacy single weather location ("lat|lon|City"). Kept only so old prefs.json
    // still parses and Weather can migrate it into weatherLocs once. Do not write.
    property string weatherLoc: ""
    // Saved weather locations, packed into ONE field because JsonAdapter drops
    // sibling writes made in the same tick. Line 0 = active index, then one
    // "lat|lon|City" per line. Empty -> Weather geolocates by IP.
    property string weatherLocs: ""

    // FileView loads async: without gating on this, singletons that read a pref in
    // Component.onCompleted (Weather) see "" and clobber the saved value. Consumers
    // wait for loaded before acting on persisted state.
    property bool loaded: false

    // Night light (blue-light filter, driven by wlsunset via the NightLight
    // service). `Scheduled` makes it warm the screen only between From and To;
    // otherwise it holds Temp constant while enabled. Temp in kelvin (lower=warmer).
    property bool nightLightEnabled: false
    property bool nightLightScheduled: false
    property int nightLightTemp: 4000
    property string nightLightFrom: "19:00"
    property string nightLightTo: "07:00"

    // Which screen edge the bar lives on: "top", "bottom", "left" or "right".
    // Left/right make the bar vertical and every pill switches to its compact
    // stacked layout (see Sizes.barVertical).
    property string barPosition: "top"

    // "pills" | "island" | "solid" | "docked"
    property string barStyle: "pills"
    // Hung from the edge: square where it meets the screen, flared out into
    // it. Only solid and island take it (Sizes.wantedStyle).
    property bool barHang: false
    // How much of its edge the bar takes, as a percentage. 100 is the whole
    // side; anything less pulls both ends in and leaves the corners to the
    // windows. The framed style ignores it: its plate IS the screen border.
    property int barLength: 100

    // Bar hides itself and comes back on hover; while hidden it reserves no room.
    property bool barAutohide: false

    // Audio visualiser. Off stops cava itself, not just the drawing.
    property bool visualizer: true
    // Black rounded corners drawn over the screen's own corners.
    property bool screenCorners: false

    // The sung line on the media card. Kept because it is a thing you turn
    // off for a while (someone is reading over your shoulder, the words are
    // wrong) and want to find still off next time.
    property bool mediaLyrics: true
    // The words opened beside the full music widget on the desktop.
    property bool mediaWidgetLyrics: false

    // Light or dark. Applies to the seven fixed schemes and to what matugen is
    // asked for when the palette comes from the wallpaper.
    property string themeMode: "dark"

    // Interface language, as an i18n/*.json name ("en", "es", "ru", "de").
    // Empty or unknown reads as English. Read through Services.I18n, never
    // straight from here: it is the one that knows which files ship.
    property string language: "en"

    // How panels open. "morph": they come out of the capsule you pressed and
    // transform into the panel. "plain": they simply appear, like a window.
    property string panelStyle: "morph"
    // What a panel is made of: "solid" plate, or "blur" glass over a blurred backdrop.
    property string surfaceStyle: "blur"

    // Subtle gradient on active/interactive accents (buttons, pills) when on.
    // Backgrounds never use it. See Colors.accentGradient.
    property bool useGradients: false


    // Quick toggles that a shell restart used to reset. Session still owns the
    // live value every consumer reads; these two are only the seed it restores
    // from and writes back to.
    property bool doNotDisturb: false
    // Three answers, not two. `off` is the machine deciding; `locks` keeps the
    // screen alight but still locks the session, which is the one you want when
    // something is downloading and you are not in the room; `full` is nothing
    // happens at all, for a film or a presentation.
    property string keepAwakeMode: "off"

    // LEGACY, read once at load to seed the first arrangement and never written
    // again: being somewhere on the bar IS being visible now.
    property string hiddenPills: ""


    // ── Bar layout ──────────────────────────────────────────────────────
    // "v2|left;centre;right;parked", ids comma separated. ONE packed string:
    // the adapter drops writes made in the same tick. The 4th part (dragged off
    // the bar) tells a pill nobody has seen from one that was thrown away.
    // Only trust it behind the "v2|" mark: older layouts had a 4th part too,
    // holding the utility pill's tools.
    property string barLayout: ""


    // ── Monitor layout ──────────────────────────────────────────────────
    // Settings > Display, keyed by monitor DESCRIPTION so it survives a port
    // swap. JSON in one string for the same reason barLayout is packed, and
    // because the record per monitor has eight fields. Read through
    // Services.Displays, never parsed by hand. Empty = never arranged, so
    // whatever Hyprland worked out on its own stands.
    property string displayLayout: ""

    // ── The four programs the keybinds open ─────────────────────────────
    // Empty means "whatever this machine already prefers": the browser is the
    // system default, the rest are the first of their kind that is installed.
    // Naming one here is an override, not a requirement. Read and written
    // through Services.Apps, which is what hands them to `ashen-app`.
    property string appTerminal: ""
    property string appBrowser: ""
    property string appFiles: ""
    property string appEditor: ""

    // And which keys open them. Empty means the shipped combo; anything else is
    // written back out as a Hyprland bind, because a keybind cannot be changed
    // from inside the shell any other way.
    // Which keys do what, for the ones that have been changed: JSON in one
    // string, same reason as the widget layout. Read through Services.Shortcuts.
    property string keyOverrides: ""

    // ── Desktop widgets ─────────────────────────────────────────────────
    // Which widgets sit on the wallpaper and where. JSON in one string, same
    // reason as displayLayout: the adapter drops sibling writes made in one
    // tick, and a widget is four fields. Read through Services.Desktop.
    property string desktopLayout: ""


    // How many workspace chips the bar shows at once. A quantity, not a way of
    // drawing itself, so it is not one of the pill's looks.
    property int workspaceCount: 5
    // Drop chips of empty workspaces you are not standing on.
    property bool workspaceHideEmpty: false
    // One tick per window under each workspace, whatever the style.
    property bool workspaceTicks: false

    // WHAT a pill shows, and HOW it is drawn, are two questions: a pill can be
    // compact and made of glass at the same time. Two packed strings, beside the
    // order and for the same reason it is packed -- the adapter drops sibling
    // writes made in the same tick.
    //
    // barContent  id:full|compact|icon   (only what differs from full)
    property string barContent: ""

    // Outline is ONE switch for the whole bar, not one per capsule. Fifteen of
    // them was fifteen chances to end up with a bar that is half glass and half
    // plate, which reads as a mistake rather than as a choice -- and nobody
    // opened that panel wanting to outline the battery but not the clock.
    property bool barOutline: false

    // The same idea for the panels, and DELIBERATELY a second switch: the bar
    // is a strip you look past all day and a panel is a room you opened on
    // purpose. Wanting one drawn and the other filled is a real preference,
    // and one flag for both would have made it unsayable.
    property bool panelOutline: false

    // And the widgets, which are the third surface: they sit ON the wallpaper
    // rather than over it, so wanting them drawn while the bar stays filled is
    // its own choice again.
    property bool widgetOutline: false


    // Dock pins, in the user's order, by .desktop id. One packed string for the
    // same reason barLayout is one: the adapter drops sibling writes made in the
    // same tick.
    property string dockPins: ""
    // Daily limits per app, "class=minutes" comma separated (Services.Usage).
    property string usageLimits: ""
    // Timer panel, each packed into one string like the fields above: saved
    // countdown lengths in minutes ("1,5,10,25"); pomodoro "focus,short,long,auto"
    // (auto = 1 starts the next phase by itself); focus done today "day|blocks|secs".
    property string timerPresets: ""
    property string pomodoroSetup: ""
    property string pomodoroToday: ""

    // Which edge the dock takes, and whether it stays out of the way.
    property string dockEdge: "bottom"
    // Always out by default: a dock that hides is one a new user never finds.
    property bool dockAutohide: false
    // Off entirely. Not the same as having no pins: a dock with nothing in it
    // still shows the windows you have open, and that is a thing to be able to
    // say no to.
    property bool dockEnabled: true
    // Frosted rather than a solid plate, the same choice the bar's pills have.
    property bool dockGlass: false
    // "float" (its own plate, off the edge) | "hang" (flush, flared into the
    // edge) | "docked" (the whole edge, concave corners). Same shapes as the bar.
    property string dockStyle: "float"
    // With autohide: stay out on an empty workspace, hide once windows arrive.
    property bool dockSmart: false
    // The icon box. Clamped where it is read, so a hand-edited file cannot
    // produce a dock with no room for an icon.
    property int dockIconSize: 44
    // What the dock carries past the applications, read through DockItems:
    // bar pills by id, drawn as icons; and shortcuts, JSON -- a shell action
    // ({a}) or a command of your own ({l, c, g}).
    // The launcher rides the dock from the start, since the bar no longer has it.
    property string dockPills: "launcher"
    property string dockLinks: ""
    // Which side of the applications each group stands on: "before" | "after".
    property string dockPillsSide: "before"
    property string dockLinksSide: "after"

    // The framed style became "docked" in 3.6: a profile or file from before still
    // names it.
    // "hang" used to be a style of its own; it is now solid plus barHang.
    function migrateStyle(s) { return s === "framed" ? "docked" : s === "hang" ? "solid" : s }


    // Screen recording. An empty dir means "wherever Paths.recordings points".
    property bool recordAudio: true
    property string recordDir: ""

    // Where the picker looks for wallpapers. Empty means Paths.wallpapers.
    property string wallpaperDir: ""


    // Workspace chips show a glyph for whatever is open on them instead of the
    // number. Empty workspaces always keep their number.
    // What a workspace chip shows: the app's icon, its number, or a dot. Was a
    // bool (icons on/off); a third answer needed a third value, not a second
    // switch beside the first.
    //   "icons"   the running app's glyph, falling back to the number
    //   "numbers" the number, always
    //   "dots"    no reading at all -- a dot, and the one you are on is a bar
    property string workspaceStyle: "icons"
    // Lines and windows were retired; a saved one shows as its nearest kin.
    readonly property string workspaceLook: workspaceStyle === "lines" ? "dots"
        : workspaceStyle === "windows" ? "icons"
        : workspaceStyle === "count" ? "numbers" : workspaceStyle
    // Kept so a saved `false` still means numbers on the first run after this.

    // Idle timeouts in seconds, 0 = never. The Idle service turns these into
    // hypridle.conf; nothing else may write that file.
    property int idleLockSecs: 300
    property int idleScreenOffSecs: 600
    property int idleSuspendSecs: 900
    // Closing the lid: "suspend" (logind's own), "lock" or "nothing".
    property string lidAction: "suspend"

    // Ask GitHub now and then for a newer release and say so, once per version.
    property bool updateNotify: true
    // One look for every wallpaper: switching wallpaper leaves the shell as it is,
    // and the saved per-wallpaper profiles are kept untouched for when it is off.
    property bool lookForAll: false
    // Which transitions a wallpaper change may use, comma separated; one at random
    // when several. The ids are awww's own, plus "spread", "waterup" and "waterdown" (drawn by the shell).
    property string wallStyles: "left,right,top,bottom,wipe,wave,grow,center,any,outer"
    // Seconds of silence on the login before the lock returns to the clock. 0 = never.
    property int lockIdleBack: 30

    // Toasts: how long a normal one stays on screen (seconds) and how many may
    // stack before the rest collapse into the "+N" row. System toasts keep their
    // own short dwell — they are an acknowledgement, not a message.
    // A sound when something arrives. Empty file = the shipped default.
    property bool notifySound: false
    property string notifySoundFile: ""
    // Urgency 2 only, for people who want the room quiet otherwise.
    property bool notifySoundCriticalOnly: false
    // 0..1, applied to everything the shell plays.
    property real soundVolume: 0.5

    property int toastSeconds: 6
    property int maxToasts: 5
    // Toast card width, px, and how long the volume/brightness OSD stays up, ms.
    property int toastWidth: 360
    property int osdMs: 1400
    // How the lock screen arrives: "padlock" intro, plain "fade", or "none".
    property string lockIntro: "padlock"
    // Which windows alt-tab offers: "all", this "output", or this "workspace".
    property string switcherScope: "all"
    // How workspaces 1-10 spread over the screens: "manual" (Settings > Display),
    // "blocks" 1-5 / 6-10, "blocksRev", "alt" evens on the main screen, "altRev".
    property string workspaceMode: "manual"

    // Active keyboard layout, by code ("latam"). switchxkblayout is runtime-only
    // and only the ORDER of kb_layout decides what login starts on. Storing the
    // pick here lets the list order stay put -- the cards must not jump around
    // under the cursor -- and the shell re-applies the choice on startup.
    property string keyboardLayout: ""

    // Every clock in the shell (bar, calendar, lock) formats through these, so
    // the three can't drift apart.
    readonly property string hourToken: clock24h ? "HH" : "hh"
    readonly property string ampmToken: clock24h ? "" : " AP"
    readonly property string timeFormat: hourToken + ":mm" + (clockSeconds ? ":ss" : "") + ampmToken

    readonly property string configDir: Paths.config

    // ── Persistence ──────────────────────────────────────────────────────
    // Every key that outlives a restart, named once. This list is what the 62
    // `property alias` lines of a JsonAdapter used to be -- and with them goes
    // the trap that made half of these prefs packed strings in the first place:
    // the adapter wrote on EVERY change, so two settings moved in the same tick
    // raced and one of them was quietly lost. Nothing writes per change now.
    readonly property var keys: [
        "uiFont", "clockSeconds", "clock24h", "tempUnit", "weatherLoc", "weatherLocs",
        "keyboardLayout", "useGradients", "panelStyle", "surfaceStyle", "themeMode",
        "language", "doNotDisturb", "keepAwakeMode", "notifySound",
        "notifySoundFile", "notifySoundCriticalOnly", "soundVolume",
        "toastSeconds", "maxToasts", "toastWidth", "osdMs", "lockIntro", "switcherScope", "workspaceMode", "hiddenPills", "barLayout", "barContent",
        "barOutline", "panelOutline", "widgetOutline", "dockPins", "usageLimits", "timerPresets", "pomodoroSetup", "pomodoroToday", "dockEdge",
        "dockAutohide", "dockSmart", "dockEnabled", "dockGlass", "dockStyle", "dockIconSize", "dockPills", "dockLinks", "dockPillsSide", "dockLinksSide",
        "workspaceCount", "workspaceHideEmpty", "workspaceTicks", "displayLayout", "desktopLayout", "appTerminal",
        "appBrowser", "appFiles", "appEditor", "keyOverrides", "recordAudio",
        "recordDir", "wallpaperDir", "lockIdleBack", "updateNotify", "lookForAll", "wallStyles",
        "workspaceStyle", "idleLockSecs",
        "screenCorners", "idleScreenOffSecs", "idleSuspendSecs", "lidAction", "barPosition", "barStyle", "barHang",
        "barLength", "barAutohide", "visualizer", "mediaLyrics", "mediaWidgetLyrics",
        "nightLightEnabled", "nightLightScheduled", "nightLightTemp",
        "nightLightFrom", "nightLightTo"
    ]

    // All of them read at once. A binding and not a function: it re-runs ONCE
    // per tick however many of them moved, which is exactly the coalescing the
    // adapter could not do. Same idiom as Looks.live.
    readonly property var snapshot: {
        let o = ({})
        for (let i = 0; i < root.keys.length; i++) o[root.keys[i]] = root[root.keys[i]]
        return o
    }
    onSnapshotChanged: if (root.loaded) saveTimer.restart()

    Timer {
        id: saveTimer
        // Long enough to swallow a burst -- a Settings card whose three
        // switches move together -- and short enough that a crash cannot eat a
        // change you actually watched land.
        interval: 250
        onTriggered: root.save()
    }

    // Atomic and in order: a temp file renamed over the old one, so a crash
    // mid-write never leaves it empty, and the last save is the one that lands.
    function save() {
        prefsFile.setText(JSON.stringify(root.snapshot, null, 4) + "\n")
    }

    // A key the file does not carry keeps the code default. Assigning
    // `undefined` would blank a string, and the next save would write the blank
    // down as if you had asked for it.
    function restore(text) {
        let obj
        try { obj = JSON.parse(text) } catch (e) { return false }
        if (!obj || typeof obj !== "object") return false
        for (let i = 0; i < root.keys.length; i++) {
            const k = root.keys[i]
            if (obj[k] !== undefined) root[k] = obj[k]
        }
        // Before 3.0.0 the workspace chips were a bool. Honour it once, here,
        // for a file written by that version -- and then never again: the key
        // is not in the manifest, so the next save is the last time it exists.
        if (obj.workspaceStyle === undefined && obj.workspaceIcons !== undefined)
            root.workspaceStyle = obj.workspaceIcons ? "icons" : "numbers"
        // Keep Awake was a bool until 3.1: on meant nothing may happen at all.
        if (obj.keepAwakeMode === undefined && obj.keepAwake !== undefined)
            root.keepAwakeMode = obj.keepAwake ? "full" : "off"
        return true
    }

    // Assign first, rebuild the two derived lists, and only then say loaded --
    // syncBarLayout reads hiddenPills and barLayout, and `loaded` is the gate
    // that opens the write path.
    function settle() {
        if (root.barStyle === "hang") root.barHang = true
        root.barStyle = root.migrateStyle(root.barStyle)
        BarLayout.syncHidden()
        BarLayout.sync()
        root.loaded = true
        // The legacy list is folded into the v2 layout once and then dropped,
        // so an empty barLayout always means the factory arrangement.
        if (root.hiddenPills !== "") {
            if (root.barLayout === "") BarLayout.write()
            root.hiddenPills = ""
            BarLayout.hiddenPillList = []
        }
    }

    FileView {
        id: prefsFile
        path: root.configDir + "/prefs.json"
        atomicWrites: true
        // Deliberately NOT watchChanges: nothing writes this but us, and
        // re-reading our own write lands the old values back on the new ones.
        //
        // A file that fails to PARSE is settled but deliberately NOT saved: the
        // defaults stand for this session, and the unreadable file is left
        // alone rather than overwritten by them. Only a real change writes.
        onLoaded: { root.restore(prefsFile.text()); root.settle() }
        // No file yet. Seed it, rather than leaving a failed read in every log.
        onLoadFailed: { root.settle(); root.save() }
    }
}
