import QtQuick
import QtQuick.Layouts
import "root:/services" as Services
import "root:/modules/widgets" as Widgets

// The box every settings section sits in: a titled, rounded panel that grows
// with its content. Children go straight inside it, no wrapper needed.
//
// A card with a lot in it (a dozen styles, a gallery of palettes) can fold to its
// title: `collapsible`, and `summary` says what it is set to while it is shut.
Rectangle {
    id: cardRoot
    default property alias content: body.data
    property string title: ""
    // The card's own glyph, in its tile beside the title (the panels' header).
    property string glyph: ""
    property bool collapsible: false
    property bool open: true
    property string summary: ""
    Layout.fillWidth: true
    radius: Services.Sizes.cardR
    color: Services.Colors.fillInset
    implicitHeight: cardInner.implicitHeight + 32
    ColumnLayout {
        id: cardInner
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: 16
        spacing: 12

        Item {
            id: headBox
            visible: cardRoot.title !== ""
            Layout.fillWidth: true
            Layout.bottomMargin: 4
            implicitHeight: headRow.implicitHeight

            RowLayout {
                id: headRow
                anchors.fill: parent
                spacing: 10
                Rectangle {
                    visible: cardRoot.glyph !== ""
                    Layout.preferredWidth: 30
                    Layout.preferredHeight: 30
                    radius: Services.Sizes.innerR
                    color: Services.Colors.fillLine
                    Text {
                        textFormat: Text.PlainText
                        anchors.centerIn: parent
                        text: cardRoot.glyph
                        color: Services.Colors.ghost
                        font.pixelSize: 18
                        font.family: "Material Symbols Rounded"
                    }
                }
                Text {
                    textFormat: Text.PlainText
                    Layout.fillWidth: true
                    text: cardRoot.title
                    // The card's name leads: larger than any row inside it.
                    color: Services.Colors.snow
                    font.pixelSize: Services.Sizes.fsCardTitle
                    font.bold: true
                    font.family: Services.Sizes.font
                    elide: Text.ElideRight
                }
                // What it is set to, while it is shut.
                Text {
                    textFormat: Text.PlainText
                    visible: cardRoot.collapsible && !cardRoot.open && cardRoot.summary !== ""
                    text: cardRoot.summary
                    color: Services.Colors.ash
                    font.pixelSize: Services.Sizes.fsBody
                    font.family: Services.Sizes.font
                }
                Text {
                    textFormat: Text.PlainText
                    visible: cardRoot.collapsible
                    text: ""
                    color: headHover.containsMouse ? Services.Colors.snow : Services.Colors.ash
                    font.pixelSize: 22
                    font.family: "Material Symbols Rounded"
                    rotation: cardRoot.open ? 180 : 0
                    Behavior on rotation { Widgets.Anim {} }
                    Behavior on color { Widgets.ColorAnim { speed: Services.Sizes.msMicro } }
                }
            }
            MouseArea {
                id: headHover
                anchors.fill: parent
                enabled: cardRoot.collapsible
                hoverEnabled: true
                cursorShape: cardRoot.collapsible ? Qt.PointingHandCursor : Qt.ArrowCursor
                onClicked: cardRoot.open = !cardRoot.open
            }
        }

        // What is inside. Folding eases its height to nothing; a shut card takes
        // no row, so the column's spacing does not pile up under its title.
        Item {
            id: foldBox
            readonly property bool shown: !cardRoot.collapsible || cardRoot.open
            Layout.fillWidth: true
            clip: cardRoot.collapsible
            visible: foldBox.shown || implicitHeight > 1
            implicitHeight: foldBox.shown ? body.implicitHeight : 0
            Behavior on implicitHeight { enabled: cardRoot.collapsible; Widgets.Anim {} }
            opacity: foldBox.shown ? 1 : 0
            Behavior on opacity { enabled: cardRoot.collapsible; Widgets.Anim { speed: Services.Sizes.msMicro } }

            ColumnLayout {
                id: body
                width: foldBox.width
                spacing: 12
            }
        }
    }
}
