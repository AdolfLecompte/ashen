import Quickshell
import QtQuick

import "root:/modules/widgets" as Widgets
import "root:/services" as Services

// The bluetooth readout. Was a chip on the system plate until that plate was taken apart, so it
// could be arranged like every other pill on the bar.
ChipPill {
    id: root
    pillKey: "bluetooth"

    statusWord: Services.Network.btDevice !== "" ? ""
        : Services.Network.btEnabled ? Services.I18n.t("net.scanning") : Services.I18n.t("net.disabled")
    maxLabelW: 108
    active: Services.Network.btEnabled
    open: Services.AppState.bluetoothVisible
    // Connected wears the linked mark, a live radio with nothing on it
    // the plain one, off the struck-through one. There was no connected
    // glyph before, so a paired headset and an idle adapter looked
    // exactly the same on the bar.
    glyph: Services.Network.btDevice !== "" ? "\ue1a8"
         : (Services.Network.btEnabled ? "\ue1a7" : "\ue1a9")
    label: root.content === "icon" ? ""
         : Services.Network.btDevice !== "" ? Services.Network.btDevice
         : root.shownStatus
    onActivated: Services.AppState.togglePanel("bluetoothVisible")
}
