import Quickshell
import QtQuick

import "root:/modules/widgets" as Widgets
import "root:/services" as Services

// The network readout. Was a chip on the system plate until that plate was taken apart, so it
// could be arranged like every other pill on the bar.
ChipPill {
    id: root
    pillKey: "network"

    statusWord: (Services.Network.wifiSsid !== "" || Services.Network.ethConnection !== "") ? ""
        : Services.Network.wifiEnabled ? Services.I18n.t("net.searching") : Services.I18n.t("net.disabled")
    // A network name is whatever the router was called, so this one
    // gets a width band; the readings below do not need one.
    maxLabelW: 108
    // Lit whenever the radio is on, connected or not — the bluetooth
    // chip keys on its radio alone and these two have to agree.
    active: Services.Network.online || Services.Network.wifiEnabled
    open: Services.AppState.networkVisible
    glyph: Services.Network.wifiSsid !== "" ? (Services.Network.wifiSignal >= 75 ? "\ue1ba" : Services.Network.wifiSignal >= 50 ? "\uebe1" : Services.Network.wifiSignal >= 25 ? "\uebd6" : "\uebe4") : (Services.Network.ethConnection !== "" ? "\ueb2f" : (Services.Network.wifiEnabled ? "\ueb31" : "\ue1da"))
    // These say what the radio is DOING; "On"/"Off" only repeated what the
    // fill already shows. With the radio simply on, NetworkManager sweeps every
    // so often, so "Searching" is the intent, not a live state.
    label: root.content === "icon" ? ""
         : root.content === "compact" ? (Services.Network.wifiSsid !== "" ? Services.Network.wifiSignal + "%" : "")
         : Services.Network.wifiSsid !== "" ? Services.Network.wifiSsid
         : Services.Network.ethConnection !== "" ? Services.Network.ethDevice
         : root.shownStatus
    onActivated: {
        Services.AppState.networkTab = "wifi"
        Services.AppState.togglePanel("networkVisible")
    }
}
