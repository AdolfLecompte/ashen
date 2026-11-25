import "root:/services" as Services
import "root:/modules/ui" as UI

// A transport button wearing the workspace strip's clothes: same square, same corner
// ratio, same two states. Used at three sizes -- bar pill, expanded card, and the copy
// that flies between them -- so every metric comes off `size`. A GlyphButton that
// becomes an edge on an outlined bar.
UI.GlyphButton {
    signal triggered()

    size: Services.Sizes.innerH
    glyphSize: 18
    edgeOnRings: true
    cornerRatio: 0.25
    onActivated: triggered()
}
