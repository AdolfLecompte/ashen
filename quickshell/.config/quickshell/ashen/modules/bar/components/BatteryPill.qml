import Quickshell
import QtQuick

import "root:/modules/widgets" as Widgets
import "root:/services" as Services

// The battery readout. Was a chip on the system plate until that plate was taken apart, so it
// could be arranged like every other pill on the bar.
ChipPill {
    id: root
    pillKey: "battery"
    active: Services.Battery.charging
    open: Services.AppState.batteryVisible
    glyph: Services.Battery.icon(Services.Battery.level, Services.Battery.charging)
    label: root.content === "icon" ? "" : (Services.Battery.level + "%")
    // Below a fifth it stops being a reading and starts being a warning --
    // and then it is the warning that colours BOTH the number and the
    // glyph, over the wallpaper's tone. Above it, the number rests at mist
    // so hover still has somewhere to go.
    idleColor: Services.Battery.level >= 20 ? Services.Colors.mist
                                            : Services.Colors.error_
    idleSolid: Services.Battery.level >= 20 ? Services.Colors.mist
                                            : Services.Colors.error_
    glyphTint: Services.Battery.level >= 20 ? Services.Colors.neutral
                                            : Services.Colors.error_
    onActivated: Services.AppState.togglePanel("batteryVisible")
}
