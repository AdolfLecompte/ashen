# Changelog

## 4.0.0

### Added
- **One typeface for all the text**: the shell reads in Geist now, where it
  used to be monospace everywhere. Numbers, plates, panels and Settings share
  it, so lists and buttons no longer sit on a code grid. Icons keep their own
  face. Geist, Manrope and Plus Jakarta Sans ship with Ashen, so nothing has to
  be installed; `uiFont` in `prefs.json` picks one.
- **A note for any day**: under the calendar there is always one line for the
  day picked (today until you pick another), empty or full; click a day above
  to see or change it, write in it and it is saved, empty it and it goes. Days
  with a note carry a dot, past ones too, so the calendar also says what there
  was. A note for a later day is said once, as a toast, the day before: when the shell starts or
  at 9:00 if the machine was already on. No alarms, no times, nothing repeats.
- **Same look on every wallpaper**: Settings -> Look. On, a new wallpaper
  changes the picture and nothing else; the looks saved per wallpaper are
  kept untouched and come back when it is turned off.
- **The sun turns into the moon**: the arch over the clock is one arch for the
  whole turn of the day. The dot is the sun until sunset, then a crescent moon
  that walks the same arch up to the next sunrise.
- **Wallpaper changes you choose**: Settings -> Look lists every transition as
  a card; turn one on and it is always that one, turn several and it is one of
  them at random. Three are new and drawn by the shell: **Spread** (the new
  picture spreads over the old in patches, its outline running ahead) and
  **Rising water** and **Falling water** (a level with a living surface and a
  line of foam).
- **Widgets in any size**: while arranging, pull a corner to make a widget
  bigger or smaller (from half to two and a half times); a chip above it puts
  it back to the size it came with. On screens under 1080 px tall they start a
  little smaller.
- **Lyrics from more places**: when the first source has nothing, a looser
  search and a second source are tried. Silent stretches read as dots.
- **Four new colour schemes**: Catppuccin, Gruvbox, Rosé Pine and Everforest,
  each dark and light. Nord is gone.

### Changed
- **Panels fill in and rise after they open**: the box arrives first and then
  each piece inside it fades in a beat after the last and rises into place.
  Now also the timer's three tools, the weather curve and figures, the music
  artist, album and transport buttons, the USB drives, the network tabs and
  the screen-time day.
- **Lock screen**: at rest it is the big clock alone. Touch it or type and the
  clock fades out and one plate arrives with your face, name and password
  field in the middle and the cards either side (clock, weather and machine
  on the left; music, system and notifications on the right), wider than
  before, with each card's content centred.
- The lock shows all its cards always; the five switches in Settings ->
  System -> Lock Screen are gone.
- A widget that shows nothing is playing dims its cover and words, never its
  plate (the lyrics widget used to fade the whole box).
- The installer asks at the end whether to reboot (y/N). Answering no restarts
  the running shell, so the new typeface shows at once instead of at the next
  login.
- **Covers are the right ones**: a cover is taken only when its title and
  artist match (Deezer, then iTunes); Spotify's own is used as it comes.
- **About** is reorganised: the mark with the version and the address beside
  it, three plates for what you can do, and the machine's names in bold.
- **Plates on plates**: the clock and the screen-time board sit on plates of
  their own instead of hairlines, plates are a little darker in blur style,
  and the player picker and the desktop menu arrive like every panel.
- A day's note now saves when you change day, press Enter or close the panel;
  the magnet works beside the bar; password dots are rounded squares; the tour
  lights the bar as it is drawn and stays inside the screen; the moon no
  longer shows the line through it.

## 3.9.0

### Added
- **A guided tour**: the welcome now asks whether you want to be shown
  around. If you do, it opens the real panels one by one (bar, launcher,
  dock, sound, clock, timer, widgets, wallpaper, settings) while a small card
  in the corner away from the bar says what each is for, and the rest of the
  screen dims so the part it talks about stands out. It takes no clicks.
  `ashen ipc welcome open` asks again; `ashen ipc tour start|next|stop`.
- **Animated GIFs** in picture widgets; they pause while a window covers the
  desktop.
- The clock widget's **lettering**: bold or thin, on the digital and stacked
  shapes (`ashen ipc widgets face clock thin`).
- **Timer panel, redesigned** on plates like the screen-time panel: the
  stopwatch lists its laps with the gap to the fastest and a bar for each;
  the countdown shows a wavy progress bar and the time it ends, keeps the
  lengths you save (+ to keep, right-click to forget) and nudges by 1 or 5
  minutes; the pomodoro has pressable phases, a round of four that fills as
  it runs, editable lengths, optional auto-start and how much you focused
  today.
- **Login screen redrawn**: six layers of mountains with mist and spruce
  groves, drawn in QML instead of a photo. One column on the left: the time
  with its colon in the accent, one plate with your round face, your name and
  the password field, the three ways out side by side and the session; the
  rest is the picture. It no longer follows the
  wallpaper: it wears one of five palettes (`preset=` in `theme.conf`: dusk,
  forest, midnight, amber or ash). A button beside the session changes it from the login itself and remembers the choice. The installer (and changing your photo in
  Settings) keeps a rounded copy of your face where the login can read it,
  which asks the `sddm` user to traverse your home and read one folder
  (`~/.cache/ashen-sddm`, an ACL); without it the login shows a glyph instead.
  Undo with `setfacl -x u:sddm ~ ~/.cache ~/.cache/ashen-sddm`.
- **The lock returns to the clock** after 30 s of silence on the login (any
  key or pointer movement restarts the count). Settings -> System -> Lock
  Screen: never / 15 s / 30 s / 60 s.

### Changed
- A fresh install starts with a lighter bar: notifications, workspaces,
  media, clock, tray, keyboard, network, volume, battery and power. USB,
  recording and Bluetooth are one drag away in Settings. A bar you never
  rearranged follows the new one.
- The dock no longer hides by default, carries the launcher, and puts its
  pills before the apps. Panels default to the blur surface.
- The clock panel and the desktop clock widget wear a new face: the hour big,
  the weekday in bold capitals with the date small under it, and a thin arch
  over the hour that follows the sun from sunrise to sunset. In the panel the
  hour is on one line (the minutes in the system's tone), and under it a row of
  ticks shows how far through the day it is; the whole reading is centred as
  one block.

- The lock screen's face, name and password field now share one plate, with
  the fill and corner of the widgets beside it. The plate and the two columns
  are centred on the same line of the screen, so they always stand level, and
  the clock steps up to sit just above them.
### Fixed
- Cards with no plate (the power menu) no longer keep a dark plate behind
  them in the morph style.
- A wallpaper with no saved look put the dock back to auto-hide.
- Widgets that say a remark (notifications, updates, media, lyrics) showed
  it in English in every other language until the next event; they now pick
  it again when the language's phrase bank loads.
- The privacy indicator no longer lights up as a screen share when alt-tab or
  the workspace preview opens (their window thumbnails are captures too).
- The profile photo in Settings no longer wobbles or turns jagged when it grows on
  hover: it is drawn at twice its size and scaled smoothly.

## 3.8.0

### Added
- **Timer panel**: stopwatch, countdown and **pomodoro** (25 min focus,
  5 break, 15 after every fourth), in one panel opened from the Timer pill
  (parked, offered in Settings > Bar), `SUPER+SHIFT+T`, or `ashen ipc`.
  The pomodoro runs on the countdown and moves to its next phase by itself.
- **Timer toast**: while something runs, a card heads the notification
  stack with its play and reset buttons. It steps aside while the panel is
  open, comes back when you close it, and can be sent away with its cross.
  When a run ends it leaves and the usual "done" toast takes its place.
- The timer widget has a Pomodoro shape.
- **No plate**, in a widget's right-click menu (and `ashen ipc widgets bare`):
  the plate and outline go, and a picture's inset fill too, so a transparent
  PNG stands on the wallpaper; a soft shadow keeps text readable.
- The dock has the bar's looks too: float, hang or docked.

### Changed
- Desktop widgets ease to a new shape in one motion and fade the new face in.
- The time and machine widgets, reworked: battery without the ring or the
  box in a box; calendar with the week number and no empty row; timer with
  a minute off; screen-time week as thick bars with their hours; a larger
  analog clock; weather as the hours ahead and the next three days; disks
  with what is free up front; notifications you can open, dismiss or clear,
  and the apps that send most; a shorter machine card; system large and
  medium that differ again.
- The daylight widget is now the Moon: tonight's phase, flat, with the
  month's phases under it and the sun's two times.
- The clock panel is only the clock: a big stacked clock, hour over minute,
  the date and the day's four figures two by two at its foot, beside the
  calendar and the weather. The sun curve is gone, and so are the tool tabs.
- The stopwatch, the countdown and the pomodoro left the clock panel for
  their own (above); nothing hangs under the bar any more.
- The lyrics widget goes translucent while nothing is playing, paused
  included.
- Hanging is now a toggle on the solid and island bar styles, not a style of
  its own (`ashen bar hang`); the old setting carries over. A hung island
  reaches the edge, square there, and flares into it.
- The window switcher (`ALT+Tab`) shows bigger windows: four go two by two,
  five or six three by two, and the chosen one grows gently.
- The music widget's full shape is a tall cover across the card, with the
  words on it as it blurs, so the widget keeps one size.
- The media panel wears the shell's own surface: the blurred cover behind
  it is gone (a video's thumbnail tinted the whole panel).
- Text is drawn with grey antialiasing, without the colour fringes it had
  over glass.

### Fixed
- The bare widget layer unmaps while arranging, and dragging a widget keeps
  to the limits it is drawn within; before, it could eat every drag and
  jump on release.
- Launcher entries whose command carries a whole argument with a field
  code (`%u`, `%F`) no longer pass the rest of that argument on.
- Two videos with the same name in different folders no longer share one
  optimized copy, and a transcode cut short is never played.
- Island bars no longer leave about 28 px of empty plate before the first
  icon.
- The dock hides by sliding out like the bar, and comes back reliably;
  before it vanished with no motion and often failed to return.
- A tooltip that does not fit its window is hidden instead of being cut
  into a dark sliver.
- Hyprland 0.57 warned about deprecated options: the animation's `dampening`
  (now `damping`) and the special workspaces' `on_created_empty` (now a
  `workspace.created` handler).

## 3.7.0

### Added
- **Hanging**, a bar style: one plate hung from the screen edge, square
  where it touches it, rounded towards the screen, with the edge curving out
  into both ends. It keeps the length setting.
- **Arranging windows from the keyboard.** `SUPER+SHIFT+arrows` moves a
  window (in and out of tab groups), `SUPER+J`/`SUPER+K` flip and swap a
  split, `SUPER+R` steps a window through 1/3, 1/2 and 2/3, and
  `SUPER+CTRL+P` pins it on every workspace.
- **Tab groups**: `SUPER+G` groups windows as tabs, `SUPER+Tab` and
  `SUPER+SHIFT+Tab` step through them. The tab bar wears the wallpaper's
  accent.
- **Columns**: `SUPER+SHIFT+L` switches the workspace between tiles and the
  scrolling layout, until Hyprland reloads.
- Floating windows snap to screen edges and to each other.
- **Tooltips** on icon-only buttons, after a short rest, and a ripple from
  where you press.
- **Privacy indicator**: a pill that shows the microphone, camera and
  screen while something uses them, and leaves when they are free.
- **Rounded screen corners**, in Settings > Display.
- `ashen rollback` returns to where the last `ashen update` started.
- **Daily limits** in the screen time panel: the hourglass on an app's row
  steps through 30 min, 1, 2 and 3 hours. A notice comes five minutes before
  and when the time is up.
- **Hooks**: an executable at `~/.config/ashen/hooks/<event>` runs on
  startup, wallpaper, lock, unlock, theme, power, battery-low, usb and game.
  See the README.
- **Keys in panels**: Escape closes them; the arrows change the volume, the
  day or the track, Space plays and pauses, M mutes, and `Ctrl+Tab` walks
  the Settings tabs.

### Changed
- `SUPER+SHIFT+F` floats a window centred at 60 % by 70 % of the screen,
  un-maximizing it first.
- The screen time panel speaks the clock panel's language: no plates,
  hairlines between sections, app rows like the widget, an hours curve
  scaled to the busiest hour. Changing day slides the way you moved, then
  the curve and the bars grow; a new week raises every bar, a new day only
  its own.
- The blur style is glassier: a thinner veil on the bar, panels, pills and
  widgets, and a compositor blur that no longer darkens what is behind it
  (windows included).
- Settings > Network is cards, like the rest of Settings; the password
  opens under its network instead of covering the page.
- The desktop edit bar is icons with the chosen mode named, and the widget
  tray is grouped, with a check instead of a full accent fill.
- The wallpaper picker opens in about half the time.
- The music progress is a wave that travels while it plays and settles
  flat when paused.
- Windows open and move on a settling spring; the special workspace dims
  what is behind it.
- Your keyboard layouts and the window border colour are kept in
  `~/.config/ashen/hypr/`, outside the checkout, and `user.lua` there takes
  your own Hyprland config, loaded last. Updates no longer meet them.
- The icons workspace style has no plates: the app's own icon, the one you
  are on in the accent, and an empty workspace is a dot.

### Fixed
- Application icons in the dock, Settings and the launcher are sharp; they
  were pixelated, and blurred further when the dock grew them on hover.
- A polkit agent starts with the session; apps asking for root had no one
  to ask.
- Docker's virtual ports no longer show in the Ethernet panel.
- The volume and brightness display was cut off with the bar on the
  right, and flickered as it left.
- Settings are written in one step; a crash while saving no longer leaves
  them empty.
- Weather for a city with an apostrophe in its name (L'Aquila).
- A window class or notification holding a quote could run commands
  through the dock or the notification's focus action.
- The camera indicator and the keyboard layout cost less while idle.

## 3.6.0

### Added
- **The dock carries more than applications.** Settings > Desktop > Dock
  puts bar pills in it as icons -- sound, battery, the clock, notifications
  and the rest, each doing what its pill does -- and shortcuts: lock,
  wallpapers, settings, processes, arranging widgets, game mode, night
  light, or a command of your own with a glyph. Each group goes before or
  after the apps. A right-click takes one
  off, the way it unpins an app.
- **Docked**, a bar style: flush with the whole edge, no air around it, and
  the screen curving into it at both ends.
- Small things to press on the widgets, on the desktop and the lock screen:
  the music card folds out the line being sung, the notification card
  unfolds for more (or for a little pixel drawing when there is nothing),
  and coming close to the machine card shows the battery and how long it
  has left. The full music widget opens its lyrics beside it.
- Settings search results carry their section's icon, and say where they
  live when two are called the same.
- **The `ashen` command**: `update`, `check`, `version`, `restart`, `doctor`,
  `logs`, `wallpaper next|prev|random|<file>`, `bar …` and `ipc …`, with zsh
  completion (`ashen help`).
- A toast says when the keyboard layout, the shell's language or the
  weather's city changes.

### Changed
- **Framed is gone**; Docked takes its place, and saved looks that used it
  load as Docked.
- Settings cards wear their icon and a title that leads the rows under it.
- The picture picker speaks the panels' language: icon tiles, places on a
  plate, folders as rows.
- The bar's sound wave is drawn behind windows and widgets, and reaches
  further into the screen.
- The visualizer's wave and the music widget's strip are denser.
- The dock with auto-hide makes room for itself like the bar.
- Weather location and keyboard layouts are lists now, with the Settings
  search box under them: what it finds unfolds inside the same box, Enter
  takes the first one, and a miss says so in place.
- Lighter at rest: album art is decoded at the size it is drawn instead of
  1000 px in every place it appears; the process panel reads temperature and
  traffic straight from the kernel instead of starting `sensors` and `awk`
  each sample; the recorder check slows down while nothing is recording; the
  battery history nobody drew any more is no longer read; and dead code,
  files and strings are gone.

### Fixed
- **The shell sat at a few percent of a core doing nothing.** It listened
  for power-profile changes with `powerprofilesctl monitor`, a command newer
  daemons dropped: it exited at once and was relaunched several times a
  second, forever. The profile is now read off the daemon directly, and idle
  is back to well under half a percent.
- **Update now updates.** The button ran the installer on the code already
  there and never fetched the new release; it runs `ashen update` now, which
  pulls first.
- Desktop widgets no longer vanish behind a maximised (not fullscreen)
  window.
- Dragging a pinned app in Settings > Desktop no longer leaves a broken row.
- The profile picture's hover no longer frays its round edge.
- The wallpaper at the top of Look no longer loads again on every visit.
- The wallpaper picker, Alt+Tab and the power menu no longer open and close
  behind a hard edge cutting across them; the picker's carousel fades out
  instead of vanishing in one frame.
- Reordering the dock's pins in Settings took two drags: the list kept the
  old order after the first one, and the next press grabbed the wrong row.
- Widgets that fold open (music, notifications, the machine) no longer
  shudder on the lock screen, nor shove the cards under them in steps: the
  plate eases once, to its final size. And the lock's columns no longer
  jump up and down while one of them unfolds: the height they stand on is
  only measured once the fold is still.

## 3.5.0

### Added
- **Touchpad gestures and a scratchpad** (ideas from RchrdAriza's PR #2).
  Three fingers sideways still switch workspaces; up opens the launcher, down
  shows the scratchpad; four fingers move the window. They live in
  `hypr/conf/gestures.lua` and Settings > Input lists them in a Gestures
  card. The scratchpad is a special workspace like the others: SUPER+S shows
  it, SUPER+ALT+S sends a window there (both rebindable), and its chip shows
  the icon of the app inside.

### Changed
- What's new shows the last three versions, each under its own number, not
  only the running one: a small release read as a cut-off page.

### Thanks
- **@RchrdAriza**, for the touchpad gestures, the scratchpad and its live
  icon (PR #2), which this release builds on.

## 3.4.0

### Added
- **Ashen tells you when a new release is out.** A minute into the session
  and every six hours after, it looks at the newest release on GitHub (never
  a commit) and, once per version, shows a toast -- the version, a line from
  the phrase bank -- with Update -- the same as Settings > About. It stays
  twice as long as other toasts and is kept in the notification history in
  case you missed it. Silent when offline, up to date or ahead. The switch
  is in Settings > About.
- **Choose which player the music card follows**, as in Caelestia: the
  player's name sits between the times, and a click lists every player with
  what it is playing; pick one and the card, its buttons, the bar and the
  widgets follow it (`qs -c ashen ipc call media source` steps to the next).
  Before, every surface took the first player and the other could not be
  paused. Two tabs of one browser are still one player: the browser
  publishes only the last one that played.
- **Lyrics is a widget of its own**, no longer a shape of the music one:
  reading the words cost the play button. Three shapes -- *Page* (the old
  one, with the cover), *Line* (the line being sung and the next, for a
  corner) and *Focus* (the line large in the middle, the ones around it dim).
  A desktop that wore the lyrics shape gets the lyrics widget in its place.
- The lock screen shows the music's wave along its top edge, at rest and
  while logging in -- the same one the bar draws.
- **The installer asks three things first**, with the arrow keys: the shell's
  language, the keyboard layout (it reaches the login screen too) and the
  system language (`locale-gen` + `localectl`; keeping the current one is the
  default). `ASHEN_LANG`, `ASHEN_KB` and `ASHEN_LOCALE` skip each question.
- The welcome and the release notes come in your language: Spanish, German
  and Russian notes live in `i18n/changelog.<lang>.md`, English otherwise.

### Changed
- **The USB panel, redone.** One card per drive with its partitions inside,
  instead of a card per partition with an eject button each. A partition has
  open-folder and mount/unmount, and a usage bar with what is free once
  mounted; the drive has Eject, which unmounts everything and powers it down.
  Every action waits for its answer and says it: "Ventoy can be removed", or
  that it is in use. External USB disks are listed too, not only sticks.
  `qs -c ashen ipc call usb toggle|state`.
- **Panels open in one movement out of their pill.** In the morph style a
  panel no longer falls from the bar on a strand of goo: it stretches out of
  its pill and stays on it, in the bar's own colour, so it reads as the bar
  growing. Closing lands soft back on the pill, which reappears as the box
  arrives. Works with the bar on any edge. `qs -c ashen ipc call panels style
  morph|plain` switches it.
- Pinned dock apps are put in order by dragging them (Settings > Desktop >
  Dock), and unpinned by dropping them on the zone that takes the search
  field's place while you drag. No more arrows.
- **System starts with you**: your picture large over your wallpaper,
  blurred, with your name and a button to change it.
- **Idle & Suspend** reads at a glance: a track per timer with its icon,
  never at the far left. New: what closing the lid does -- *Suspend*, *Lock
  only* or *Nothing*. The last two hold a lid inhibitor for as long as the
  shell runs.
- The music widget is the one with buttons: *Full* and *Compact*. Its *Wave*
  moved to the visualizer, which drew the same sound, and takes the place of
  the visualizer's *Bars*. A desktop that wore either gets the wave on the
  visualizer.
- **Workspaces.** Counting windows is now a switch for every style instead
  of a style of its own: Settings > Bar > Layout > Workspaces > *Count
  windows*, or `qs -c ashen ipc call bar ticks`. Dots leave it out, the ticks
  would sit on the dot.
- Special workspaces show their own icon (music, discord, notes, fav) in every
  style but kanji, so a dot or a number no longer hides which one is open. In
  Pac-Man they stand without a block behind them and the open one becomes
  Pac-Man.
- In the icons style an empty workspace shows an empty ring instead of its
  number.
- The screen time widget looks like the other widgets: each app's own icon
  on a badge, its time, and a bar for its share of the day.
- More of the shell speaks your language: the shortcut list in Settings >
  Input, the pill names, the widget tray, the widget shapes, the picker's
  folders and the default apps.

### Fixed
- Panels with no pill (launcher, Settings, clipboard, power menu) open the
  same way every time. They started their animation before their window was
  on screen, and lost a different slice of it depending on whether the
  window was new, already up or still closing.
- Panels with no pill of their own (Settings, launcher, clipboard, power
  menu, wallpapers) open in the same movement as the rest: a pill-sized
  capsule appears where it lives and stretches into it, then the contents
  together -- no unfolding, no rise, no
  pieces arriving one by one. The workspace preview grows out of its chip like
  the other panels, and its windows appear with the rest instead of dropping
  in one by one. It starts exactly on the chip, in its colour (the accent on
  the active one), while the chip steps aside like any pill: before, a dark
  square sat still on the chip for a moment and the chip's plate showed
  around it.
- **Panels no longer rearrange their pieces on the way.** The pill goes
  dark, the box stretches out of it, and the contents fade in where they
  belong; closing fades them out first. Flying pieces broke in the preview
  and elsewhere. And the part of a panel that grows over the bar takes
  clicks: the shell keeps the bar's strip for the pills, so buttons there
  (Wi-Fi/Ethernet tabs, the notification controls) could not be pressed.
- The workspace preview's caption is what the chip shows -- a kanji,
  Pac-Man's ghost, an app -- not always the number.
- Panels growing out of a pill keep their contents on the bar side: centred,
  they slid inside the box and showed cut in half on the way home (battery).
- Opening a panel no longer lights its pill up first: the accent fill is
  for the window style, where the pill stays on the bar. The USB pill only
  lights its glyph when something is mounted, like the rest.
- Wi-Fi, Bluetooth and the other panels on a plate start on the plate's edge,
  not a few pixels inside it. Notifications and processes grow out of their
  pills like the rest.
- The installer swaps an AUR qt6ct (qt6ct-kde and the like) for the repo's.
  It counted as installed, but it only matches the Qt it was built against:
  after the next Qt upgrade Qt dropped it in silence and the launcher and
  every Qt app lost their Papirus icons.
- The music panel's wave sat on the album name; the card is a little taller.
- The hidden dock no longer vanishes the moment the pointer overshoots its
  icons: it waits a moment, so coming back keeps it out. The empty band
  beside it stopped swallowing clicks meant for the windows under it.
  `qs -c ashen ipc call dock autohide` toggles hiding.
- AM and PM read the same in every language: Spanish wrote "p. m.", too
  wide for the bar and the sunrise line.
- **Two keyboards, two layouts.** Hyprland keeps a layout per keyboard, and
  one that appeared later (a wireless receiver waking up, a USB plug, the
  login) started on the first layout while the rest stayed on your pick.
  Every keyboard now follows the pick, and a late one is caught within a few
  seconds.
- The installer failed on the cursor: `bibata-cursor-theme` builds from source
  and needs another AUR package, so it installs `bibata-cursor-theme-bin` now.
  Its retry line no longer tells you to get AUR packages from pacman.
- Desktop widgets are out of the visualiser switch: with it off, the bar, the
  music panel and the lock screen go quiet, but the visualiser and music
  widgets keep moving -- cava keeps listening while one of them is out.
- The bar's music wave was switched off in the island style; it shows there
  now, between the plates, the way it does between pills.
- Pac-Man slides from workspace to workspace like the other styles'
  indicator, instead of blinking from one chip to the next.
- A ghost stands only where there really are windows: the workspace you had
  just left showed one for a moment.

## 3.3.0

### Added
- **Three more workspace styles.** Settings > Bar > Layout > Workspaces:
  *Pac-Man* (he is where you are, a ghost on every workspace with windows,
  pellets on the empty ones), *Count* (the number with one tick per window)
  and *Kanji* (needs a CJK font). Each choice shows a sample of what it draws.
  Special workspaces now follow every style instead of always drawing their
  icon.

### Changed
- The Ashen mark in About and the welcome takes your scheme: accent faces, the
  edges a step darker. fastfetch and the installer draw it in two colours too.
- Drop-down lists and the Wi-Fi password dialog are opaque (dense glass in the
  blur style). They float over the panel's own rows, which Hyprland's blur
  never reaches, so the text underneath showed through.

### Fixed
- The clock on a side bar showed the 24-hour hour next to AM/PM. It now
  follows the 12-hour setting, and the column reads as three blocks: the day
  in two letters like AM/PM (MO, TU... in your language) over its date, the time, then the weather with
  the unit under the number, all at one size.
- The release notes are set larger, at reading size.
- The welcome card's shortcuts list the wallpaper picker instead of the
  clipboard.
- The wallpaper banner in Settings had square dark corners at the bottom.
- The network and Bluetooth pills show a name at once, but a state word
  ("Searching", "Off") waits a moment: it flashed in before the network name
  had arrived, too fast to see it unroll.
- Screen time's calendar has arrows to walk month by month, and the day you
  picked is filled instead of outlined.
- A Wi-Fi password asked for in the scan stayed on screen after leaving the
  scan or closing the panel.
- Desktop widgets could only be grabbed by their rim while arranging: the
  calendar's day cells and other controls inside took the press. A press
  anywhere on a widget now drags it (the picture keeps its framing).
- Caps and num lock grow into the keyboard pill together with their glyph, on
  a side bar too, instead of opening an empty gap first.
- Pills next to one that resizes no longer trail and wobble behind it.
- The visualiser bars could freeze tall after the music stopped: a last
  buffered line from cava arrived after they had been set to rest.
- Installer: Ctrl-C now stops the install instead of carrying on; what a step
  prints no longer breaks the live step list; a failed step shows a cross
  instead of a tick; long notes are cut cleanly to the terminal width.

## 3.2.0

### Added
- **Screen time.** How long each application had you, and when. A panel of its
  own on `SUPER + SHIFT + U`: the day's total against the week's average with
  its hours drawn as a curve, the applications that filled it, the week as a
  bar chart and the month as the clock's calendar -- press a bar or a date, or
  walk back with the arrows, to look at another day. Only time in front of the
  machine counts: the clock stops after two idle minutes and on the lock
  screen, but a film playing full screen keeps it running. Everything stays in
  `~/.config/ashen/usage.json`, five weeks of it. There is also a pill to drag
  onto the bar from Settings > Bar > Layout, a desktop widget (the day's apps,
  its hours, or the week), and `qs ipc call usage today|week|toggle`.

- **Glass surfaces.** Settings > Look > Surface: *Solid* or *Blur*. Blur makes
  the bar, the pills, every panel, the launcher, the toasts, the dock and the
  desktop widgets glass like the terminal -- its background at the same
  opacity, with Hyprland's blur behind.
- **One switch for every outline.** Settings > Look > Outline: none, all, or
  part by part (bar, panels, widgets, dock), instead of four switches in four
  pages.
- **Right-click a desktop widget** for its menu: shapes, sizes, move, send it to
  the other screen, or remove it. The shape choices no longer cover every
  widget while arranging; they appear only on the one you right-click.
- **Search in Settings.** A field above the tabs finds any row in the current
  language and takes you to it, scrolled and marked. Arrow keys and Enter work.
- **Spread workspaces over your screens.** Settings > Screen > Workspaces: by
  hand, 1-5 / 6-10 (either way round), or evens on the main screen and odds on
  the other (either way round). Each bar shows only its own screen's
  workspaces, paged by the count you chose.
- **Desktop widgets per screen.** Every widget lives on one screen; if that
  screen is unplugged it waits on the main one until it comes back.
- **Alt+Tab filters**: all windows, this monitor's, or this workspace's -- the
  icons above the previews, or the up and down arrows.
- **Dock: Always, Hidden or Auto.** Auto stays out on an empty workspace and
  hides when windows arrive, without the windows resizing.
- **Full-size covers.** Browsers hand the system a 150 px thumbnail; the cover
  is now looked up on Deezer by artist and title, cached, and drawn at 1000 px.
  If it is not found, the thumbnail stays.
- **Lyrics behind the cover.** In the music panel the cover sinks into blur and
  the lines around the one being sung appear over it, sliding as the song
  moves on.
- **Show the password** from a switch in the lock screen's power menu.
- **How the lock screen arrives**: padlock, fade or nothing (Settings > System).
- **Toast width and how long the volume and brightness OSD stays**, in
  Settings > Panels > Notifications.
- **Ctrl+W and Ctrl+U** delete a word and the line in every text field.
- **Hide empty workspaces** on the bar (Settings > Bar, the Workspaces card).
- **A recording started outside the shell is picked up** by the recording pill,
  and its stop button ends it.
- **Sound themes**: the notification sound list offers every installed theme.
- **The launcher has wallpaper and settings buttons**, so nothing needs a
  keybind on a first day.

### Changed
- **The lyric widget fills its box.** With nothing to sing, the song takes the
  whole widget -- a cover the height of the box and a large name that wraps to
  two lines; with words, the cover becomes a header and the lines take the room.
  Every track arrives large and types whether it has lyrics before stepping
  aside for them, and a change of track is one sweep instead of two blinks.
- **A notification's sound lives under Sound**, in Settings, next to the rest of
  what the machine plays, instead of under Panels.
- **The bar's shape card reads in order**: its length, then auto-hide, then the
  outline.

- **The sound, battery and music panels were rebuilt** in the language of the
  screen-time panel: tinted plates, the same corner radius and type scale.
  Sound is the big reading, its tabs and a plate for each tab, with brightness
  at the foot. Battery is the level with its ticks, health, cycles and charge
  rate beside it, and the power profiles with game mode as a switch. Music puts
  the cover on top, with the track, the wave and the controls under it.
- **Panels stay within the bar's length.** On a bar that does not span the whole
  edge, a panel no longer sticks out past its end.
- **Window-style panels unroll from the bar's edge**: left to right on a bar on
  the left, and so on.
- **Toasts and the OSD open on the focused screen** and stay there while shown.
- **The login screen carries no name.** It is laid out like the lock screen --
  the time large, who, the password, the session and the ways out in the
  corners -- so it suits any desktop.
- **The installer upgrades the system first**, builds yay when there is no AUR
  helper, and asks the AUR for anything the official repos lack. Installed
  cleanly on Arch, Manjaro, CachyOS, EndeavourOS and Garuda.
- **The visualiser only listens while something plays**, and the bars fall to
  zero instead of freezing.
- **A new wallpaper with no design of its own wears the shell as it ships** --
  bar on top, with every pill a first day needs.
- AM/PM on a side bar is the size of the hour. Passive tray icons are hidden.
  Bluetooth and network panels use the same switch as Settings.

### Fixed
- **A wallpaper forgot part of its look.** The workspace count, the bar's
  auto-hide, the dock's auto-hide, glass and icon size, and the panel and widget
  outlines are now remembered with it, like the bar's style and each pill's mode
  already were. Wallpapers you had already set up keep the values you are using
  now.
- **A new wallpaper kept the last one's bar.** One nobody has designed for wears
  the standard look -- your saved default, or the shell as it ships, all of it --
  and remembers that.
- **Changing wallpaper made the bar and the widgets flicker.** The bar was rebuilt
  on screen one setting at a time while the widgets were already coming back. Now
  both leave together, the new look lands while they are away, and they return
  already in place.
- **Auto-hide took the visualiser away with the bar.** The wave stays at the
  screen edge while the bar slides out.
- **Keep Awake did what the previous choice should have.** Every mode wrote
  the idle rules of the one picked before it, so *nothing sleeps* still locked
  the session and *off* never turned the screen off or suspended. Each mode now
  writes its own.
- **A screen plugged in a second time ignored your arrangement.** The saved
  layout was applied at login and on a config reload, never when a monitor
  arrived, so Hyprland placed it however it liked -- mirrored, stacked or off
  to one side.
- **On a second monitor a panel could open to one side** until a couple of
  seconds had passed. The pill reported its place against the screen it had
  been on a moment before; it now measures against the one it is on.
- **The music widget said nothing when nothing was playing.** Its line was
  picked once, before the phrase bank had loaded at login, and never asked for
  again. Now the widget types it, as its headline, every time the music stops.
- **The lyrics ran half a second behind the song.** The position was asked for
  every half second and a new line slid in after that, so each line arrived
  once it was already being sung. It is asked four times a second now, and a
  line shows a third of a second before its stamp.
- **A list stayed open after closing Settings**, and after changing tab or
  scrolling its row away, floating over whatever was underneath.

- **Mirroring could not be undone.** A mirrored screen is no longer listed as
  live by Hyprland, so it vanished from Settings > Screen and there was nothing
  left to un-mirror. It stays in the grid now.
- **Hyprland's blur never reached the shell**: the rule named a layer that does
  not exist. Rounded corners no longer step either.
- **Covers came out wrong after changing track.** A lookup that finished after
  the next song had started was filed under it.
- **The weather showed an old forecast with no connection**; it now says it is
  offline, in the bar and in the clock panel.
- **The power menu grew a frame** in the blur style.
- Network and Bluetooth: the scanning line no longer covers a connection; it is
  written inside the middle circle.

## 3.1.0

### Added
- **Game mode.** Flat compositor, quiet shell, by hand only: `SUPER + SHIFT + G`,
  a chip under the power profiles, a switch in Settings, or
  `qs ipc call game toggle`. It turns off animations, blur, shadows, rounding
  and gaps, stops the visualiser, takes the desktop widgets down, holds
  notifications and keeps the machine awake. What Hyprland had is read first and
  put back exactly -- never with `hyprctl reload`, which would re-apply
  monitors.lua and throw away your screen layout. Restart the shell mid-game and
  it still knows how to leave.
- **A wallpaper per screen.** With a second monitor plugged in, the picker grows
  a screen selector; the pick lands on that screen alone. Videos too, one
  mpvpaper per screen, paused while covered. The palette follows the primary
  screen, and each screen gets its own wallpaper back at login.
- **The picker searches.** Type to filter by file name; Escape clears the search
  before it closes the picker. The card you are choosing is now as wide as its
  picture, so the wallpaper is shown whole instead of through a portrait slot,
  and its name sits in the corner.
- **Keep Awake has a third answer.** Off, *still locks* -- the screen stays on
  and the machine stays up, but the session still locks -- and *nothing sleeps*.
- **A capsule for the machine.** CPU and memory in the bar, dragged in from
  Settings > Bar > Layout like any other pill.
- **The monitor board answers the keyboard.** Arrows move the focus, Enter places
  the selected screen, Shift carries it.
- **The phrase bank doubled.** Every moment has at least four lines now, most six
  or seven, written per language.
- **Recording has a shortcut.** `SUPER + SHIFT + R` starts and stops it, and
  `qs ipc call record toggle|start|stop|status` drives it from a script. With
  the recording capsule taken off the bar there used to be no way to record.
- **Readings are rows of ticks.** Memory, drives, temperatures and the
  battery light up to their level; CPU, GPU and traffic draw each recent sample
  as its own tick, so a card shows the last minute instead of one number. The
  liquid that used to fill those cards is gone.
- **A wallpaper follows its own look by default.** A new one keeps the look you
  are wearing and remembers it; one you tell not to follow wears a standard look
  -- your saved default, or the shell as it ships. The dock is part of the look.
- **The desktop clock picks its own format**: like the bar, 12h or 24h, with or
  without seconds.
- **Send a window to a special workspace.** `SUPER + ALT + M / D / O / X` sends
  the focused window to music, discord, notes or fav, the way `SUPER + ALT` and
  a number sends it to a workspace. You stay where you are; the special's own
  key brings it back. Rebindable like every other shortcut.

### Changed
- **The shell idles at under half what it did.** cava kept sending sixty lines a
  second of silence, and the shell parsed every one before throwing it away:
  it now sleeps after two quiet seconds and wakes on the first note. Battery,
  charger, brightness, the lock LEDs, CPU and memory are read from the kernel
  in-process instead of through a shell every few seconds.
- **Settings are written once per change, not once per field**, so changing
  several at once can no longer lose one of them.
- **One switch decides whether anything moves.** Every animation in the shell
  goes through the same primitive, which is what lets game mode still them all.
- **Wallpaper thumbnails are sharper**, sized for the wide card that now shows
  them.
- **Fewer words everywhere.** Where a glyph already names something, the word
  beside it went: captions under icons, "CHARGING" over a bolt, "Paired" under
  paired devices, a device named twice. System notices have short, translated
  titles. Numbers and states you cannot guess stayed, and so did the card names
  in the process monitor.
- **A choice that can grow is a list.** Language, notification sound and the
  dynamic palette style are picked from a list rather than a row of buttons.
- **Every slider is 16 px thick**, the pill modes offer only what each pill
  actually draws, the workspace style lives with the other pill options, and
  bar styles run from least to most: Pills, Island, Solid, Framed.
- **The picture picker is fast.** Thumbnails are cached and made in parallel,
  so a folder opened before shows at once.
- **Panels without a capsule come from the top** when the bar is at the bottom,
  instead of sliding in from the side.
- **On a side bar a pill's name waits for you.** It shows once the pointer has
  rested on the pill, never on a pass over the bar, and never after a click or
  while its panel is open.
- **On a solid, island or framed bar the icons sit close.** The gap sized for
  separate capsules read as holes in a single plate.
- **A list that would spill past its card opens upward**, like the notification
  sound at the bottom of Settings.
- **The shortcut list in Settings reads as a list.** Its sections are named
  Shell, Mouse, Apps and so on instead of a line of whatever comment came last,
  app shortcuts say what they open, and the lid switch is no longer listed as a
  key.

### Fixed
- **An unplugged monitor stayed in the display board.** Hyprland keeps a pulled
  cable in its full list; the board now shows a screen only while it is lit, or
  while Ashen is the one keeping it off.
- **The blue-light filter did not come back after a restart**, and a stray
  wlsunset from an earlier session could fight the new one.
- **A pill reserved room for a label it did not have.** A disconnected Bluetooth
  chip kept 46 px of nothing.
- **The picker's toolbar was hard to see**: three thin plates over a photograph.
  It is one bar now, and the search icon no longer goes dark as you type.
- **A fresh machine without the AUR prompt theme got an error instead of a
  shell.**
- **A recording started with the capsule off the bar made the bar jump.** The
  capsule appeared at full size and its neighbours snapped aside on a frame of
  half-built pills. It now grows into place while they slide, and folds away
  before the gap closes.
- **On a side bar, desktop widgets sat under the pills**, and in dots the
  current workspace lay across the column. Widgets now keep clear of the bar,
  and the dot stretches along it.
- **Changing wallpaper kept the old bar length.** The length, outline, workspace
  style and pill modes are part of what a wallpaper remembers.
- **The picture picker slid twice** on every folder change; once now, and
  downwards.
- **Hovering the profile picture or the repo link cut them off** at the edge of
  their section. Wide things no longer grow under the pointer.
- **Settings rows had their buttons out of line** and some cards left dead
  space between sections.
- **The shell could crash on something you copied.** Text from outside -- the
  clipboard, notifications, track titles -- was left for Qt to guess whether it
  was HTML, and a copied `<img>` tag brought the whole shell down. Everything is
  plain text now, and notifications have their markup stripped.
- **A side bar went blank after being moved a few times**, leaving a wide empty
  plate where the capsules should be.
- **The machine widget still drew curves** for CPU and GPU; it draws ticks, and
  the option for the old look is gone.
- **The pill and the media panel showed the wrong cover**, or none. They ran the
  art through a cache and a web lookup that the lyrics widget never needed, and
  kept serving an old picture under the file name the player reuses. All three
  now read the same cover straight from the player.
- **The machine widget on the lock screen stood still.** Each screen's copy
  claimed the readings under one shared name, so the first one to go switched
  them off for the rest.
- **Panels opened from the wrong place.** With the bar on the right every panel
  flew in from past the edge of the screen; after a pill changed mode its
  neighbours' panels opened where they used to be and slid; and the clock and
  media panels flew out of a spot on no bar when their pill was off it.
- **The network and volume panels opened differently the first time** on a side
  bar, growing and sliding while they arrived.
- **The media pill broke in compact and icon.** Changing mode eased the box while
  its contents had already jumped, and the panel flew the title and buttons out
  of places a compact or icon pill does not have.

## 3.0.0

### Added
- **One line installs it.** `install/boot.sh` is the only thing that travels
  over curl: it checks this is Arch, fetches the repo into `~/ashen` and hands
  over to `install/run.sh`, which draws a TUI and installs **each package as its
  own transaction** -- one bad target used to abort the whole thing, which is
  why fresh machines came up with no Nerd Font and half the packages missing.
  It reports what it installed, what was already there and what failed, and
  `--dry-run` touches nothing at all. The directory is no longer yours to get
  wrong: the installer picks it, so `~/Ashen` and `~/ashen` can no longer
  disagree about where the scripts live.
- **The installer draws itself.** Five steps on screen at once -- packages,
  dotfiles, login screen, services, folders -- each rewritten in place as it
  goes, with a bar and the package being installed. It used to print one line
  per package: 64 of them, scrolling past faster than they could be read, with
  no way to tell what was left. A failure is printed above the surface so it
  survives the redraw. On a pipe or in a dry run it prints plain lines instead,
  because cursor movement into a log is noise.
- **A login screen that is the shell.** An SDDM theme drawn with Ashen's own
  bar -- session, clock and the four ways out as real pills at the numbers
  `services/Sizes.qml` uses -- the ASCII mark on its plate, and the workspace
  dot strip counting your keystrokes instead of asterisks. Installed by the
  installer, which also repoints `/etc/sddm.conf`: on SDDM the plain file
  outranks a drop-in, so a theme installed only through `sddm.conf.d` never
  appears.
- **A dock.** Pinned and open applications along an edge you choose, revealing
  the way the utility pill used to. A click launches, focuses, or hides to a
  special workspace, in that order. It can be turned off, outlined, resized and
  moved to any edge.
- **The system plate came apart.** Network, bluetooth, sound, battery and
  keyboard are five separate pills now, each one arrangeable anywhere on the
  bar rather than riding together on one tray.
- **Every pill says how much it says.** `full`, `compact` and `icon` per pill,
  plus an outline style -- two axes, because a pill can be compact AND outlined.
  A pill that has nothing to trim is not offered the choice.
- **Workspace dots**, a third style beside icons and numbers, and a count: how
  many workspaces the bar shows is yours to set.
- **About knows what it is.** The version, a door to what changed in it, and an
  update check against the repository's releases -- which understands that a
  checkout can be AHEAD of the newest tag, and does not offer that as an update.
- **A welcome worth reading.** One card, two faces: the mark, then the keys that
  matter, in a grid.
- **The shell speaks four languages.** English, Spanish, Russian and German,
  picked in Settings > System and applied on the spot -- nothing restarts, and
  no language is compiled in: each one is a JSON file next to the shell, so
  adding a fifth is writing a file. Everything a person reads goes through it:
  the seven Settings tabs, the welcome and what's-new screens, every panel, the
  bar, the desktop widgets and the lock screen. A string a translation has not
  answered falls back to English by KEY, not by file, so a half-finished
  language is still usable.
- **Its own voice, written four times over rather than translated.** The bank
  of remarks -- what the lock screen says while it checks, what an empty panel
  says instead of nothing, what About says about updates -- is written in each
  language's own dry register: a line carried across word for word stops being
  one.
- **Dates and times follow the language too**, and never the system's: the
  shell says one thing in one voice. Day and month names, the calendar's
  weekday row, "Today" over the forecast, and the am/pm the weather prints.
- **An island bar.** A fourth style beside pills, solid and framed: instead of
  one plate from edge to edge, each section of the bar gets its own, and what
  is between them is wallpaper you can click through to.
- **The bar need not span its edge.** A slider in Settings > Bar takes it from
  100 % of its side down to 50 %, pulling both ends in and keeping its middle,
  so the corners go back to the windows -- the input region follows, so they
  really do. The framed style ignores it: there the bar IS the border.
- **The dock is edited from Settings too.** Desktop > Dock lists what is
  pinned, in order, with a search that pins anything installed -- the half of
  pinning that right-clicking the dock cannot do, because an application that is
  not running is not there to click.
- **From a keybind**: `ipc call language set|get|list`, `ipc call bar style`,
  `ipc call bar length`, `ipc call dock toggle|edge|pin|unpin|list`.

### Changed
- **The system pills carry the wallpaper.** Their glyphs rest on the scheme's
  tone the way the clock's weather icon always has, and "on" rests one step
  below snow so that hover has somewhere to go.
- **Hover in Settings moves the word, not the box.** A button that swells
  inside a card full of rows shoves the rhythm of the rows around; the bar's
  pills grow because they float on a wallpaper with nothing to disturb.
- **Settings was audited and rebuilt around what you are looking at**: the panel
  is a reading measure rather than 1460 px of dead space, each pill's controls
  live in the pill's own card instead of at the far end of a row, and About
  leads with the mark rather than the word.
- **"Glass" is called "Outline"**, which is what it draws -- and it is now ONE
  switch for the whole bar rather than one per capsule. Fifteen of them was
  fifteen ways to end up with a bar that is half glass and half plate.
- **The outline belongs to the plate of the style in use.** In `solid` the whole
  bar becomes a frame, in `island` each island does, in `framed` the ring is
  drawn instead of filled; only in `pills` does a capsule outline itself. A
  drawn edge with a solid middle is not an outline, it is a button.
- **A capsule only fills itself when it IS a capsule on a wallpaper.** On a
  solid or island bar, or in outline, "on" is carried by the letters taking the
  accent -- a filled block inside a filled plate is a block inside a block. The
  reading rests brighter there too, or wifi and bluetooth read as switched off
  beside a battery that did not.
- **Settings was reorganised around what each word promises.** The bar moved out
  of Desktop into its own tab -- it was carrying the bar, the dock AND the
  wallpaper widgets under one name that answered for none of them -- Devices is
  called Sound, which is all it held, and the default applications moved to
  System, because which terminal opens is not something you type.
- **The profile picture moved** out of About and next to the lock screen it
  appears on.
- **The utility pill is gone.** Its three tools keep their keybinds, and the
  dock inherited the edge it used to peek from.
- **A widget's name yields to its figure** rather than running under it, and a
  weather cell's caption elides inside its quarter of the row. Both were drawn
  around English words and translations are longer.
- **A network you join from the scan flies into the middle.** Agreeing to a
  stranger sent the SCAN CHIP riding back to its slot, so the one piece that
  moved was the one you had not picked -- the network you chose simply appeared
  in the centre a second later. It travels there from the slot you picked it in
  now, the same journey a saved node makes, and the ring only goes back to the
  saved networks once it has landed.
- **A saved network can be forgotten from the graph.** Right-click the node and
  it asks; right-click again and it goes. It used to be Settings or nowhere,
  because the panel lost its "connected" card and the forget button with it. It
  asks rather than acts, since a stray click on a saved network is not something
  to be sorry about afterwards, and the question is drawn in the accent -- this
  shell does not say destructive in red.
- **The picture chooser says what it is choosing.** The same box answers two
  different questions -- the lock screen's face and a wallpaper widget's picture
  -- and it opened on a path and nothing else, so the only way to know which one
  had asked was to remember asking. It dims the desktop behind it now instead of
  floating over a lit window, its thumbnails fade in as they decode rather than
  filling a field of empty plates at random, the tiles share out the row instead
  of leaving a column of dead air at the right edge, a rule separates the places
  from the grid, and a folder still being read says so -- an empty grid and a
  folder with no pictures in it used to look exactly alike. Changing folder
  sweeps the way you walked -- out towards where you came from, in from where
  you went -- instead of nudging down and back on the same side, which says a
  list reloaded rather than that you moved. And hovering a tile grows it INTO
  its slot: it used to scale past it, overlapping its neighbours and being cut
  off by the grid's own clipping on the rows at the top and bottom of the view.
- **One package fewer.** `zenity` was still a hard dependency of a shell that
  stopped using it: choosing a picture and choosing a folder are both the
  shell's own dialogs now, and the only zenity left in the tree is a window rule
  naming its class. `xdg-utils` was listed twice over, as a dependency and as an
  optional one.

### Fixed
- **Two packages did not exist on Arch, and two were listed as if they did not.**
  `mpvpaper` and `zsh-theme-powerlevel10k` were in the official list and are not
  in the official repos -- this machine only had them because CachyOS ships them
  in its own -- while `awww` and `matugen` were listed as AUR after landing in
  `extra`. Found by installing into a clean Arch container, which is the only
  place where "it works here" stops being an argument.
- **Shortcuts could not be rebound at all.** Hyprland runs its own binds before
  the key reaches the client, so a chip waiting for SUPER+T opened a terminal
  and never heard the press. While Settings listens, the session now sits in an
  empty submap where every key falls through.
- **A toast could arrive with its title and nothing under it.** The phrase bank
  is read asynchronously and Keep Awake fired while restoring preferences, when
  the bank was still empty. The remark is a binding now: a binding re-runs when
  the bank lands, a signal handler never does.
- **Three Settings tabs could not be scrolled**, so anything past the fold was
  simply unreachable.
- **The dock did nothing at all when you clicked a running application.** It
  spoke to Hyprland in the classic dispatch syntax (`focuswindow class:^(x)$`),
  which a Lua config answers with a parse error and no window ever moved. The
  same mistake was in the generated `hypridle.conf`, where it meant **the screen
  never went dark on idle**, and in the shortcut editor.
- **The screen selection was drawn invisible.** The screenshot keybind asked
  slurp for a zero-width border on a transparent screen, so you dragged an
  unlit rectangle over an undimmed desktop. It now dims the screen and draws its
  edge in the shell's accent -- and the black line that used to appear along a
  capture is gone with it: grimblast disables the selection's animation itself,
  but it does so through `hyprctl keyword`, which a Lua config refuses, so the
  rule now lives in `windowrules.lua` where it holds.
- **The screenshot toast never said where the file went**, which is the one
  thing anybody wants to know afterwards. It names the folder now.
- **The recording timer disappeared while recording** on any bar style whose
  capsules do not fill: it was painted in the colour meant to be read ON the
  accent, with no accent behind it.
- **Workspace icons could not be turned off** -- the preference existed and was
  honoured, but nothing in Settings offered it.
- **`conf/appkeys.lua` bound the four app keys to `undefined`.** Nothing ever
  required the file; it only shipped and confused.
- **Sunrise and sunset were read out of the printed time.** The clock panel and
  the sun widget both parsed "6:12 PM" back into a number, which is fine until
  the printed time changes with the language. Weather now publishes the two as
  minutes past midnight, and nothing parses a string that is drawn on screen.
- **Every system capsule sat lit in the accent all day** on a solid, framed or
  outlined bar. Where a capsule cannot fill, "on" is carried by the letters --
  and the wifi, the bluetooth and the sound reading are *on* whenever their
  radio is, which is nearly always. Only an open panel accents them now; what
  the radio is doing is the glyph's job, which is what the battery beside them
  was already doing. The keyboard layout stops shouting too: it rested a step
  brighter than everything else for no reason of its own.
- **The media capsule came back empty** after the bar was moved to a side edge
  and back: a plate of the right width with no cover, no title and no transport
  inside it. Its row swapped four anchors at once to change axis, the four do
  not re-evaluate in a fixed order, and for one frame two of them contradicted
  each other -- Qt drops one of a conflicting pair, and what was left was the
  position the other edge had used, which the plate then clipped away. It is
  centred on both axes now and swaps nothing.
- **A side bar had three different gaps in it.** Two buttons stood 4 px apart,
  a button and a tall capsule 12, two tall capsules 20 -- because a tall one
  bought air on each of its sides and two of them in a row paid for it twice.
  One gap now, the same between any two neighbours: a 44 px button already
  reads as a different thing from a 190 px column without the space saying so.
- **The layout editor's plates could not grow past three rows.** They were
  written when there were eleven capsules to arrange; the day the system plate
  became five separate pills a section could hold more than fits, and the chips
  wrapped out through the bottom of a plate that has no clipping on purpose.
  Three rows is the floor now, and the three bar sections still draw as one
  height so the row keeps reading as three equal places.
- **The dock lost its plate whenever the bar was solid or framed**, leaving bare
  icons floating over the wallpaper. It was painted with the token that means
  "the bar is one plate, so its capsules do not paint a second one" -- a
  sentence about the bar, borrowed by a surface on another edge entirely.
- **The dock's position picker offered three sides and no explanation.** The
  missing one is whichever edge the bar is on, so the answer moved with the bar
  and looked like a feature that was not finished. All four are shown now, the
  bar's own greyed out with a line saying why. The dock also steps to the
  opposite edge by itself if the bar is later moved on top of it -- the picker
  could refuse the choice, but nothing stopped you making it the other way
  round.
- **The three power profiles were an unlabelled leaf, balance and rocket.** The
  battery panel's own comment says the word is what ends the guessing, and the
  word had gone missing: the model rows carried an id and a glyph and no label
  at all, so the shell printed "Unable to assign [undefined] to QString" three
  times on every single start and drew three anonymous icons. They say Saver,
  Balanced and Performance again, in whatever language you are running.
- **Half the surfaces never drew the panel outline.** Everything that reads the
  panel colour got thinner when the outline was switched on, but only three
  places drew the line itself -- the notifications, the tray menu, the OSD, the
  media and clock cards and the wallpaper's own editing surfaces went
  see-through and stayed edgeless. The width is one token now, next to the fill
  it belongs with, rather than a preference each surface had to remember to
  spell out.

## 2.2.0

### Added
- **A welcome screen, and a what's-new screen.** The first time the shell ever
  runs it says what it is and the four keys that make it usable; after an
  update it shows what changed, read straight out of this file rather than
  written twice. `ashen-welcome` brings either one back.
- **Settings is seven tabs instead of ten**, grouped by what you are trying to
  change: Look, Bar & Desktop, Panels, Screen, Devices, System, About. The
  weather no longer lives inside "Bar", the wallpaper sits with the palette it
  generates, and Wi-Fi and Bluetooth stopped being a switch inside a switch.
  Every old tab id still resolves, so keybinds and `ipc call settings tab …`
  keep working.
- **The Wi-Fi and Bluetooth rings page.** When more networks are in range than
  the ring can hold, one slot becomes `+N`: pressing it folds the ring into the
  hub and throws it back out with the next page, so a crowded café no longer
  means opening Settings.
- **The words stand beside the music.** The media panel's lyric drawer is gone;
  the lyrics are a column of the card itself, next to the cava, and the card
  measures itself so the panel grows with them. A track without words takes the
  column's width back. The chip on the card (or Settings) hides them, and it
  remembers.
- **`ashen-widgets`** — the desktop widgets from a terminal: the editor, the
  tray, what is out there and where, shapes, skins, snapping, copies.
- **The lock screen keeps its music and its notices** even with nothing playing
  and nothing waiting. Both cards already had a voice for silence; a column that
  loses a card between one unlock and the next reads as something missing.
- **The battery's last 24 hours draw themselves in** when the panel opens,
  oldest hour first.
- **The picture on the desktop is handled from outside itself.** The corners you
  pull now float just off the frame instead of sitting on top of the picture,
  and framing — sliding and zooming the picture inside its frame — is a button
  beside them rather than a control laid over the thing it frames. Both belong
  to the arrangement, not to the widget, so any widget can ask for them.

### Changed
- **Panels open in four beats instead of all at once.** The capsule's lit fill
  drains and what it says goes quiet; still pill-shaped, it leaves the bar and
  travels to where the panel lives; only once it has arrived does it become the
  card, its contents sliding out as the box opens; and what it carried lights up
  last, in place. Closing runs the beats backwards — the card becomes a pill
  again, goes home, and only there takes its colour back. Every capsule on the
  bar now opens the way the clock and the media panel always did, and no box
  bounces on arrival any more.
- **A card only travels between sizes in the transform style.** Choosing
  "window" asked for a panel that does not transform, and a card that resized
  itself as you walked between sections was doing exactly that.
- **Less text.** The battery panel stopped saying its own captions again in
  words, and stopped announcing "Fully charged" under "CHARGING". In Settings,
  seven paragraphs that explained what the control next to them already says are
  gone or down to a line.
- **The image picker's places carry one travelling accent** rather than each row
  lighting its own plate the instant you press it.
- **Cava is drawn in the accent**, in the panel and on the desktop both. Mixed
  into the plate it read as a picture of a visualiser; silence is said by the
  bars collapsing onto their axis, not by the colour fading.
- **The progress line breathes with the song**: its height follows the live
  level, what is still to come is a straight dim rule, and the playhead is a dot.

### Fixed
- **A desktop widget could not be resized.** The area that drags a widget around
  is declared after its contents, so while arranging it swallowed every press
  meant for something inside — including the corners that size a picture.
- **The piece carried out of a chip stayed in the bar** while the card travelled
  away from it, then fell on its own afterwards: it was pinned to the chip's
  place on screen rather than riding the card. It also arrived already lit, and
  was drawn with a colour that resolved to nothing (a warning on every open).
- **The installer was missing six packages** that features added since July need:
  cover art and lyrics (`curl`), wallpaper thumbnails (`imagemagick`), the
  pending-updates readout (`pacman-contrib`), the wallpaper script's monitor
  lookup (`python`), opening the app behind a notification (`gtk3`), and the
  palette Qt apps read (`qt6ct`). It also caches the wallpaper thumbnails on
  install now: the picker used to open on blank cards, and a video has no
  fallback to show meanwhile.
- **Nothing on the desktop could be clicked.** The wallpaper layer took no input
  at all unless you were arranging, so the music widget's transport was a row of
  buttons that did nothing. The layer now cuts a hole for the widgets that have
  something to press, and only those.
- **The workspace preview obeys the panel style.** It rolled its own morph, so
  it ignored the transform/window setting entirely and kept a bounce the rest of
  the shell had given up. It arrives like every other panel now, and the windows
  inside it drop in one at a time.
- **Panels that outlived what they were about.** Pulling the last USB stick left
  its card hanging off a pill that no longer existed, and so did the media panel
  when the music stopped. Both close themselves now.
- **The profile picture card was clipped on hover.** It grew by 6% — thirty-odd
  pixels on a card that wide — instead of the four the shell gives a big surface.
- **A group of notifications unrolls instead of appearing.** The rows came out
  of a Repeater, which has no transitions, so opening a run built them in one
  frame and closing destroyed them in another.
- **Every remark in the shell was a binding loop.** `Voice.pick()` reassigned its
  own "last line" map, and half the shell picks its line in a property
  initialiser — so each pick re-ran all of them. The map is written in place now.
- **The media pill was 14 px wider on one side than the other.** A `Grid` with
  more columns than items still charges one `spacing` for the empty one, and it
  landed past the last chip. Both grids count their cells.

## 2.1.1

### Changed
- **Accent folders are no longer a setting** — they are how Ashen looks, so the
  switch in Appearance is gone and `ashen-folders.sh` applies by default
  (`--off` still walks it back).
- **The system board wears the scheme's own colours** — the tones were the
  accent spun round the hue wheel, which produced colours the wallpaper never
  made. They come from the palette now, one to a card, and Thermals no longer
  turns red past 80°: a warm CPU is the panel doing its job.

### Fixed
- **The power menu arrives without a card around it.** A `DropCard` always
  landed on the panel surface, so the four tiles turned up inside a box when
  opened from the pill in transform style — and a plate that is only there
  while it travels is still a box you watch arrive. A plateless panel paints
  none at any point.
- **Fixed colour schemes repaint the folders.** They read the accent from
  `~/.cache/ashen_accent.txt`, which only the dynamic road ever wrote, so the
  folders kept whichever wallpaper wrote it last. A fixed scheme publishes its
  own accent now — which fixes the window border the same way.
- **The bar editor's drop preview stays inside its plate**, anchored to the gap
  instead of straddling it, and the chips step aside to open real room for it.

## 2.1.0

### Added
- **Caps Lock and Num Lock are back on the bar**, as two chips to the left of
  the keyboard layout — in the slot the brightness chip left free. They are not
  lit and unlit: a lock that is off is not a state worth a slot. They arrive in
  two beats — the slot opens, then the chip appears — and leave in the other
  order, so the strip is never seen shoving its neighbours aside.

### Changed
- **The lock state belongs to the keyboard now** — it was polled inside the
  notification service, with a second `hyprctl` of its own. `services/Keyboard.qml`
  reads it off the same call the layout already comes from, and the bar and the
  toasts share that one answer.

## 2.0.2

### Changed
- **The battery dial is a ring again** — the liquid inside it said what the rim
  already said, and left the reading sitting in a puddle.
- **Sliders lost their knob** — sound and every slider in Settings are just the
  bar now: the filled part already says where the value is. The grab area is
  unchanged, it never came from the dot.
- **The brightness panel is gone**, and so is its capsule in the bar — a whole
  card, and a chip of its own, for one number the keys already change. The
  slider moved to the foot of the sound panel, which is the panel you open to
  change a level anyway; Settings → Display still has its own.
- **The OSD fills with a vertical gradient**, down the bar rather than across
  it, and keeps up with a key held down: a reading asked for while the previous
  one was still in flight used to be dropped, and the fill animated over 260 ms
  when the next press was 80 ms away.

### Fixed
- **Updating from an older version actually updates.** `stow` ran all nine
  packages as one transaction, so a single link it did not consider its own —
  one made by hand, or with an absolute path — aborted the lot and the update
  changed nothing but a warning. Links that already point into the repo are
  dropped first and each package is stowed on its own.
- **The GTK palette is regenerated on every setup**, not only when it is
  missing: an update brings new templates, and a machine that already had a
  `gtk.css` kept the one the old templates wrote.
- **`papirus-folders` is no longer called by the installer** — it re-runs itself
  under sudo, which a hardened sudoers refuses, and it only knows the colours
  Papirus ships. The accent folder theme is built instead.

## 2.0.1

### Added
- **Accent folders** — `scripts/ashen-folders.sh` builds an icon theme that
  inherits Papirus and repaints only the folders with the accent of the moment,
  rebuilt whenever the wallpaper moves it. Switched on in Appearance → Folders.
  The four tones are chosen by the accent's luminance, so a light-mode accent
  (which is a dark colour) gets a light emblem instead of Papirus' dark one.

### Fixed
- **GTK apps dissolving into the wallpaper** — Hyprland already draws every
  window at `active_opacity 0.70` with blur behind it, and the generated CSS
  added a second `alpha()` on top. Over a light wallpaper that left the file
  names in Nemo and the portal's file chooser sitting on the picture with
  nothing behind them. The backgrounds are solid now, and the file managers and
  the portal dialog keep a near-opaque window rule of their own.
- **Light mode never reached the apps** — the GTK theme name and the
  colour-scheme preference were written once at install time and pinned to
  dark, so switching Ashen to light left our colours light and `adw-gtk3-dark`
  serving its own dark tones for everything else. `scripts/ashen-gtk-mode.sh`
  now owns both (and Nemo's Cinnamon namespace, which reads its own), and runs
  on every switch.
- **The fixed schemes wrote a different CSS** — the non-dynamic path painted
  windows nearly transparent, wrote only GTK3, and never restarted the portal.
  It now matches the matugen templates, writes GTK4 as well, and hands over to
  the mode script.
- **libadwaita fell back to dark** — every colour name GTK4 could not find used
  its dark default; the missing dozen (`dialog_*`, `shade_color`,
  `sidebar_backdrop_*`, `thumbnail_*`, …) are defined.
- **`xdg-desktop-portal-gtk` was never declared** in the installer or the
  package, though it serves the settings portal to GTK apps and Ashen already
  restarted it.
- **`wlsunset` missing from the package** — the night light had a switch that
  did nothing on a package install.

## 2.0.0

The shell was taken apart and put back together. Everything that used to be a
row of controls is now a panel that arrives, and everything that used to be a
number is now something you can read at a glance. Sixty-odd commits; the parts
that change how Ashen is used:

### Added
- **Multiple monitors** — a 3×3 board arranges the screens, workspaces belong to
  a monitor, and the bar, the panels and the lock screen all appear on every
  screen instead of only the primary one.
- **Panels instead of rows** — every readout opens as a panel that either grows
  out of its own capsule or unfolds where it lives (`Appearance → Panel style`
  picks which). Sound, brightness, battery, network, bluetooth, clock, power and
  the process board were all rebuilt on it.
- **Light mode** — seven light schemes, and text colour chosen by the luminance
  of whatever it sits on rather than by the name of the token.
- **Settings, in tabs** — nine sections with a rail, including a bar layout
  editor, per-app volume, night light (`wlsunset`) and a display arranger.
- **Liquid gauges** — sound, brightness, battery and the system board read as
  vessels filling up, with the swell following the reading.
- **Notifications with a history** — grouped by app, unread marks, working
  D-Bus actions, and a sound of its own.
- **Lock screen in two faces** — at rest it shows the clock, the weather, the
  battery and what is playing; touched, it asks for a password.
- **A package** — Ashen installs as a package (shell to `/etc/xdg/quickshell`)
  instead of only as a checkout.

### Changed
- **One accent, decided once** — `scripts/ashen-accent.sh` picks it by WCAG
  contrast and every consumer (shell, kitty, p10k, btop, Qt, cava, GTK) reads
  that one answer, so nothing disagrees after a wallpaper change.
- **One animation table** — every duration and curve comes from `Sizes`; the
  overshoot is capped and hover is always "grow and brighten", never a fill.
- **The clipboard** — text entries are a grid like the captures, and the
  categories moved to the top of the panel.
- **The utility pill** — a fixed set of tools on every free screen edge.
- The emoji picker, the glyph picker, the quick notes and the caps/num pill were
  retired; the design rules that replaced them are written down in
  `docs/DESIGN.md`.

### Fixed
- **Drop-down lists that could not be clicked** — a floating list drawn outside
  its ancestors is painted but never receives mouse events. The device picker
  now hands its list to the window instead.
- **Toast sweep** — dismissing them all no longer plays half an animation on
  cards that were never on screen, and a card rebuilt mid-exit resumes instead
  of jumping to its last frame.
- **Deleting notifications** — rows commit in their own batch, so a second
  delete no longer postpones the first, and a group's title leaves with its last
  row instead of hanging over nothing.
- **Installer** — `wlsunset` was missing, so the night light silently did
  nothing on a fresh install.

## 1.5.2

### Fixed
- **Installer resilience** — package install no longer aborts wholesale when a
  single package conflicts. `pacman -S` runs everything in one atomic
  transaction, so one bad target (a renamed package, an AUR `-git` variant, or
  a base package like PipeWire that CachyOS ships as a newer `-1.1` rebuild the
  plain repo would "downgrade") used to block every other package. Now the
  batch is tried first and, on failure, each package is installed individually
  so the good ones still land and only the genuine conflicts are skipped and
  reported.

## 1.5.1

### Fixed
- **Portability** — every path now resolves from `$HOME` at runtime instead of
  the hardcoded `/home/adolf`, and the install-time `sed` that rewrote the
  working tree is gone. `git pull` no longer dirties the tree or conflicts on
  each release, and paths that pointed at the repo checkout (glyph data,
  `general.lua`, `input.lua`) now use the stowed `~/.config` location, so they
  hold wherever the repo was cloned.

## 1.5.0

### Added
- **Audio device picker** — choose the output (speakers / headphones / HDMI)
  and input (microphone) from the volume panel and **Settings → System**, like
  Noctalia. Switching moves already-running streams, so it takes effect at once.
- **Cycle workspaces** with `SUPER + CTRL + ←/→` (next / previous, same
  monitor).
- Installer now adds the user to the `video` group so the webcam works out of
  the box.

### Changed
- The Bluetooth panel device list caps at 5 rows and scrolls past that instead
  of overflowing.

### Fixed
- Discord notifications now show the Discord icon instead of a generic Material
  glyph (icons resolve by app name when no `appIcon` is sent).
