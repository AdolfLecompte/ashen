import "root:/modules/ui" as UI

// On/off switch. Reports the tap and leaves the flip to the caller, so the state
// always lives in the service that owns it.
UI.ToggleSwitch {}
