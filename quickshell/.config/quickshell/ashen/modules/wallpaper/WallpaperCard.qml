import QtQuick
import Qt5Compat.GraphicalEffects

import "root:/services" as Services
import "root:/modules/ui" as UI

// One wallpaper in the carousel: a window onto its picture that widens, rises and
// pans by how near the middle it is. All of that comes off the LIVE scroll
// position of the list, so nothing here is a state that changes in steps.
Item {
    id: slot
    // The picker window (its sizes, selection and file helpers) and the list
    // this card sits in.
    required property var picker
    required property Item carousel
    required property int index
    property bool isCurrent: index === picker.currentIndex

    // Distance from the middle in cards, off the LIVE scroll position rather
    // than the index: index distance is a whole number, so the cards jumped a
    // step at a time however slowly you dragged.
    readonly property real dist:
        (slot.x + picker.cardW / 2 - carousel.contentX - carousel.width / 2) / picker.cardW
    // 1 dead centre, 0 two cards out. Falls off fast
    // on purpose: the one you are choosing has to be
    // obviously bigger than its neighbours.
    readonly property real prox: Math.max(0, 1 - Math.abs(slot.dist) / 2)
    // 1 only for the card in front, 0 a card out.
    readonly property real front: Math.max(0, 1 - Math.abs(slot.dist))
    // What the widening in the middle costs this card.
    // Each step out owes half of the extra width on
    // either side of it, and the fronts always sum to
    // 1, so the whole sum collapses to this clamp --
    // equal gaps at any scroll position.
    readonly property real shift:
        (picker.cardWide - picker.cardNarrow) / 2 * Math.max(-1, Math.min(1, slot.dist))

    width: picker.cardW
    height: carousel.height
    // The pitch is tighter than the widened card, so
    // the front one laps over its neighbours -- it has
    // to paint on top of them.
    z: slot.prox

    Item {
        id: cardRoot
        // The one you are choosing widens towards the
        // wallpaper's own shape; the pitch stays fixed,
        // so the extra width eats the gap, not the list.
        width: picker.cardNarrow + (picker.cardWide - picker.cardNarrow) * slot.front
        // Fixed frame: the card is a window, and a
        // window that also squashes hides the very
        // thing the picture sliding behind it shows.
        height: picker.cardH

        anchors.centerIn: parent
        anchors.horizontalCenterOffset: slot.shift

        // The nearer it is, the bigger it gets --
        // no Behaviors, because `prox` is already
        // continuous and smoothing it only adds lag.
        // Hover rides on top with its own easing.
        property real hoverBoost: cardHover.containsMouse ? 0.03 : 0
        Behavior on hoverBoost { UI.Anim { speed: Services.Sizes.msMicro } }

        // Gentler than before: the width already
        // carries most of "this is the one".
        scale: 0.88 + 0.12 * slot.prox + cardRoot.hoverBoost
        opacity: 0.34 + 0.66 * slot.prox

        transform: Matrix4x4 {
            matrix: Qt.matrix4x4(
                1, picker.skew, 0, 0,
                0, 1,        0, 0,
                0, 0,        1, 0,
                0, 0,        0, 1
            )
        }

        // The window: the frame travels, the picture
        // behind it does not, so a card off to the
        // side shows another part of its own image.
        Item {
            id: imgWrap
            anchors.fill: parent
            // Keeps the effect's capture to the frame;
            // the picture inside overflows on purpose.
            clip: true
            visible: false

            // How far off centre, over a card and a half.
            readonly property real off: Math.max(-1, Math.min(1, slot.dist / 1.5))
            // Only the cards around the middle pan; past
            // two out the picture is parked, so the far
            // ones stay quiet while the near ones run.
            readonly property real near: Math.max(0, Math.min(1, (2 - Math.abs(slot.dist)) / 0.5))
            // Zero dead centre: the front card frames
            // its wallpaper straight, nothing else does.
            readonly property real ovr: 0.3 * Math.abs(imgWrap.off) * imgWrap.near

            Image {
                id: img
                y: 0
                height: parent.height
                width: parent.width * (1 + 2 * imgWrap.ovr)
                x: -imgWrap.ovr * parent.width * (1 + imgWrap.off)

                readonly property string path: picker.wallpapers.length > index ? picker.wallpapers[index] : ""
                property bool fellBack: false
                source: img.path === "" ? "" : picker.previewFor(img.path)
                // The thumb may still be baking on the
                // first run; videos have no fallback.
                onStatusChanged: if (status === Image.Error && !fellBack) {
                    fellBack = true
                    source = picker.originalFor(img.path)
                }
                onPathChanged: fellBack = false
                // implicitSize is the decoded
                // thumb's, and the thumbs keep the
                // original's aspect.
                onImplicitHeightChanged:
                    if (implicitHeight > 0)
                        picker.noteRatio(img.path, implicitWidth / implicitHeight)

                // Width only (both would fit the thumb in
                // that box), and no wider than the front
                // card at 16:9: decoding the 1400 px thumb
                // on every open held the cards back.
                sourceSize.width: Math.round(picker.cardH * 1.8)
                fillMode: Image.PreserveAspectCrop
                smooth: true
                asynchronous: true
                cache: true
            }
        }

        // What the tilt has to rasterise is the MASK's
        // edge, and an edge sitting exactly on the item
        // bounds is cut hard -- stair steps down the
        // slanted sides. Inset by a pixel and a half the
        // alpha ramp lives inside the texture, so the
        // skew samples a soft edge instead of a cliff.
        Item {
            id: maskRect
            anchors.fill: parent
            visible: false
            Rectangle {
                anchors.fill: parent
                anchors.margins: 1.5
                radius: 18
                antialiasing: true
            }
        }

        OpacityMask {
            anchors.fill: parent
            source: imgWrap
            maskSource: maskRect
            visible: img.status === Image.Ready
            opacity: img.status === Image.Ready ? 1.0 : 0.0
            Behavior on opacity { UI.Anim { speed: Services.Sizes.msMicro } }
        }

        // Placeholder while decoding, avoids the black gap
        Rectangle {
            anchors.fill: parent
            radius: 18
            // Not a card background: a veil over a thumbnail
            // that has not decoded yet, deliberately see-through
            // so the tile does not flash solid and then fill in.
            // The only surfaceAlpha left in the tree.
            color: Services.Colors.surfaceAlpha(0.5)
            visible: img.status !== Image.Ready
        }

        // Name of the file, in the corner, only
        // legible on the card you are looking at.
        // It sits ON the picture now that the card
        // shows the whole of it, so it stays as
        // small as a label can be and gets out of
        // the way of the image.
        Rectangle {
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: 10
            height: 22
            width: Math.min(nameText.implicitWidth + 18, parent.width - 20)
            radius: 7
            color: Qt.rgba(0, 0, 0, 0.55)
            opacity: slot.prox
            visible: opacity > 0.02

            Text {
                textFormat: Text.PlainText
                id: nameText
                anchors.centerIn: parent
                width: parent.width - 14
                horizontalAlignment: Text.AlignHCenter
                elide: Text.ElideMiddle
                text: {
                    if (picker.wallpapers.length <= index) return ""
                    const n = picker.wallpapers[index].split("/").pop()
                    const dot = n.lastIndexOf(".")
                    return dot > 0 ? n.substring(0, dot) : n
                }
                color: Services.Colors.snow
                font.pixelSize: 10
                font.family: Services.Sizes.font
            }
        }

        // Marks what the card actually is, since a
        // video shows a still frame. Moved aside to
        // leave the right-hand corner to the name.
        Rectangle {
            visible: picker.wallpapers.length > index && picker.isAnimated(picker.wallpapers[index])
            anchors.left: parent.left
            anchors.top: parent.top
            anchors.margins: 10
            height: 20
            width: badgeRow.implicitWidth + 12
            radius: 6
            color: Qt.rgba(0, 0, 0, 0.62)

            Row {
                id: badgeRow
                anchors.centerIn: parent
                spacing: 4

                Text {
                    textFormat: Text.PlainText
                    text: ""
                    color: Services.Colors.snow
                    font.pixelSize: 11
                    font.family: "Material Symbols Rounded"
                    anchors.verticalCenter: parent.verticalCenter
                }
                Text {
                    textFormat: Text.PlainText
                    text: picker.wallpapers.length > index && picker.isVideo(picker.wallpapers[index]) ? "VIDEO" : "GIF"
                    color: Services.Colors.snow
                    font.pixelSize: 9
                    font.bold: true
                    font.family: Services.Sizes.font
                    anchors.verticalCenter: parent.verticalCenter
                }
            }
        }

        MouseArea {
            id: cardHover
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: {
                if (slot.isCurrent) picker.applyWallpaper(picker.wallpapers[picker.currentIndex])
                else picker.select(slot.index)
            }
        }
    }
}
