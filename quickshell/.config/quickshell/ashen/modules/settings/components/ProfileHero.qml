import QtQuick
import QtQuick.Layouts
import Qt5Compat.GraphicalEffects
import Quickshell.Widgets
import "root:/services" as Services
import "root:/modules/widgets" as Widgets
import "root:/modules/ui" as UI

// You, at the top of System: the face large over your own wallpaper, blurred
// and darkened -- the wallpaper hero's family, a size smaller.
Rectangle {
    id: hero

    // The button's word, which doubles as the progress report.
    property string action: Services.I18n.t("common.change")
    signal triggered()

    Layout.fillWidth: true
    implicitHeight: 152
    radius: Services.Sizes.cardR
    color: Services.Colors.fillLine
    clip: true

    // The wallpaper, blurred: decoded small (the blur throws the detail away
    // anyway), blurred, then cut to the card's corners.
    Item {
        id: back
        anchors.fill: parent
        visible: wall.status === Image.Ready
        layer.enabled: true
        layer.smooth: true
        layer.effect: OpacityMask {
            maskSource: Rectangle {
                width: hero.width
                height: hero.height
                radius: hero.radius
            }
        }
        Image {
            id: wall
            anchors.fill: parent
            anchors.margins: -40
            source: Services.Wallpaper.stillUrl
            fillMode: Image.PreserveAspectCrop
            sourceSize.width: 360
            asynchronous: true
            layer.enabled: true
            layer.effect: FastBlur { radius: 64 }
        }
    }
    // Ground for the words. Hover lifts it rather than filling the card.
    Rectangle {
        anchors.fill: parent
        radius: hero.radius
        color: "black"
        visible: back.visible
        opacity: area.containsMouse ? 0.34 : 0.46
        Behavior on opacity { UI.Anim { speed: Services.Sizes.msMicro } }
    }

    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: hero.triggered()
    }

    RowLayout {
        anchors.fill: parent
        anchors.margins: 24
        spacing: 20

        // A fixed slot. The face is drawn once at twice its size into a texture and that texture is
        // scaled by the GPU (0.5 at rest, 0.53 on hover): scaling a live ClippingRectangle
        // pixelates its edge, and growing its real size re-lays it out every frame and steps in
        // whole pixels. Drawn at 2x, the scaled copy stays sharp and nothing is re-laid out.
        Item {
            Layout.preferredWidth: 104
            Layout.preferredHeight: 104

            Item {
                id: face
                width: 208
                height: 208
                anchors.centerIn: parent
                scale: 0.5 * Services.Sizes.hoverScale(area.containsMouse, area.pressed)
                Behavior on scale { UI.Anim { speed: Services.Sizes.msMicro } }
                layer.enabled: true
                layer.smooth: true
                layer.mipmap: true

                ClippingRectangle {
                    anchors.fill: parent
                    radius: width / 2
                    color: Services.Colors.fillInset

                Image {
                    id: faceImg
                    anchors.fill: parent
                    source: Services.Identity.facePath
                    fillMode: Image.PreserveAspectCrop
                    sourceSize.width: 208
                    asynchronous: true
                    cache: false
                    smooth: true
                    mipmap: true
                    visible: status === Image.Ready
                }
                Text {
                    textFormat: Text.PlainText
                    anchors.centerIn: parent
                    visible: faceImg.status !== Image.Ready
                    text: "\uf0d3"
                    color: Services.Colors.ghost
                    font.pixelSize: 96
                    font.family: "Material Symbols Rounded"
                }
                Rectangle {
                    anchors.fill: parent
                    radius: width / 2
                    color: "transparent"
                    border.width: 4
                    border.color: Services.Colors.ghost
                }
                }
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 4

            Text {
                textFormat: Text.PlainText
                text: Services.Identity.userName
                color: Services.Colors.snow
                font.pixelSize: 26
                font.bold: true
                font.family: Services.Sizes.font
                elide: Text.ElideRight
                Layout.fillWidth: true
            }
            Text {
                textFormat: Text.PlainText
                visible: Services.Identity.hostName !== ""
                text: "@" + Services.Identity.hostName
                color: Services.Colors.mist
                font.pixelSize: Services.Sizes.fsBody
                font.family: Services.Sizes.font
                elide: Text.ElideRight
                Layout.fillWidth: true
            }
        }

        UI.ActionBtn {
            label: hero.action
            accent: true
            onGo: hero.triggered()
        }
    }
}
