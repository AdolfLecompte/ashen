import QtQuick

import "root:/services" as Services

// One screen's wallpaper change: the old picture stays put and the new one
// spreads over it in patches (reveal.frag). Draws only; whoever owns the window
// decides when to start it and when to take it down.
Item {
    id: root

    // "spread" (patches), "waterup" or "waterdown".
    property string mode: "spread"
    property url oldSource
    property url newSource
    property real progress: 0
    // Moves the patches, so no two changes look alike.
    property real seed: 0
    property color lineColor: Services.Colors.ghost
    readonly property bool ready: oldImg.status === Image.Ready && newImg.status === Image.Ready

    // Each picture fills the window and is CROPPED to it, the way awww lays it
    // down. Left at their own size they were stretched to the window instead, and
    // any wallpaper that was not the screen's shape came out squashed.
    Image {
        id: oldImg
        anchors.fill: parent
        source: root.oldSource
        fillMode: Image.PreserveAspectCrop
        cache: false
        // Off the GUI thread: decoding a big picture here froze the whole shell.
        asynchronous: true
    }
    Image {
        id: newImg
        anchors.fill: parent
        source: root.newSource
        fillMode: Image.PreserveAspectCrop
        cache: false
        asynchronous: true
    }

    // What the shader reads is the picture AS LAID DOWN (cropped to the window),
    // not the image's own texture: Qt hands a shader the raw texture, and that
    // stretched every wallpaper that was not the screen's shape across the screen.
    // Rendered once when it is ready, not every frame.
    ShaderEffectSource {
        id: oldSrc
        sourceItem: oldImg
        hideSource: true
        live: false
        smooth: true
    }
    ShaderEffectSource {
        id: newSrc
        sourceItem: newImg
        hideSource: true
        live: false
        smooth: true
    }
    Connections {
        target: oldImg
        function onStatusChanged() { if (oldImg.status === Image.Ready) oldSrc.scheduleUpdate() }
    }
    Connections {
        target: newImg
        function onStatusChanged() { if (newImg.status === Image.Ready) newSrc.scheduleUpdate() }
    }

    ShaderEffect {
        anchors.fill: parent
        property variant oldTex: oldSrc
        property variant newTex: newSrc
        property real progress: root.progress
        property real seed: root.seed
        property real ratio: width / Math.max(1, height)
        property vector2d texel: Qt.vector2d(1 / Math.max(1, width), 1 / Math.max(1, height))
        property color lineColor: root.lineColor
        // Only the water reads these two.
        property real dir: root.mode === "waterdown" ? -1 : 1
        fragmentShader: Qt.resolvedUrl(root.mode === "spread" ? "reveal.frag.qsb" : "water.frag.qsb")
    }
}
