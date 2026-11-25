import "root:/modules/ui" as UI

// The one button in Settings with a word inside it rather than a glyph: the end of a
// card, where something actually happens. A TextButton that says `go`.
UI.TextButton {
    signal go()
    onActivated: go()
}
