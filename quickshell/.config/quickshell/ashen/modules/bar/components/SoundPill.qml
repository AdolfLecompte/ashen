import Quickshell
import QtQuick

import "root:/modules/widgets" as Widgets
import "root:/services" as Services

// Sound, and brightness on its second face. Was a chip on the system plate until that plate was taken apart, so it
// could be arranged like every other pill on the bar.
ChipPill {
    id: root
    pillKey: "volume"

    // Icon-only is a SQUARE -- but this pill carries TWO glyphs, sound and
    // brightness, so it is two squares. One square for two icons crushed them
    // together and read as a single mangled symbol; the pill says what it holds
    // by being as wide as what it holds.
    readonly property bool twoUp: root.content === "icon"
                                  && Services.Brightness.icon(Services.Brightness.level) !== ""
    width: root.vertical ? Services.Sizes.pillH
         : root.content === "icon"
             ? (root.twoUp ? Services.Sizes.pillH * 2 - Services.Sizes.barGap
                           : Services.Sizes.pillH)
         : root.chipItem.width + 16
    active: !Services.Audio.muted && Services.Audio.volume > 0
    open: Services.AppState.volumeVisible
    glyph: Services.Audio.icon(Services.Audio.volume, Services.Audio.muted, Services.Audio.headphones)
    label: root.content === "icon" ? "" : (Services.Audio.muted ? Services.I18n.t("audio.mute") : Services.Audio.volume + "%")
    // Compact keeps the volume and drops the brightness half: the dual chip
    // exists to save a slot on the bar, and a pill asked to be compact is
    // saying it would rather have the room back.
    altGlyph: root.content === "compact" ? "" : Services.Brightness.icon(Services.Brightness.level)
    altLabel: (root.content === "icon" || root.content === "compact")
              ? "" : (Services.Brightness.level + "%")
    onActivated: Services.AppState.togglePanel("volumeVisible")
}
