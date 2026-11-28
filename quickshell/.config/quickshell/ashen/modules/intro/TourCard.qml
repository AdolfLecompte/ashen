import Quickshell
import Quickshell.Wayland
import QtQuick
import "root:/services" as Services
import "root:/modules/widgets" as Widgets
import "root:/modules/settings/components"
import "root:/modules/ui" as UI

// The small card the tour talks from. It is its own window, as big as itself,
// above every panel it opens, and parked in the corner AWAY from the bar:
// panels grow out of the bar, so that is the side they rarely reach.
PanelWindow {
    id: win
    screen: Services.Screens.active
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: Services.Tour.active ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

    readonly property bool shown: Services.Tour.active
    visible: shown || hold.running
    onShownChanged: if (!shown) hold.restart()
    // Mapped for as long as the card takes to leave.
    Timer { id: hold; interval: card.holdMs }

    readonly property bool atTop: Services.Prefs.barPosition === "bottom"
    // A corner, not the middle: the launcher and the pickers are tall and centred.
    readonly property bool atLeft: Services.Prefs.barPosition === "right"
    anchors { top: atTop; bottom: !atTop; left: atLeft; right: !atLeft }
    margins { top: 32; bottom: 32; left: 32; right: 32 }
    implicitWidth: 480
    // Its full size from the first frame: the box unfolds inside the window.
    implicitHeight: col.implicitHeight + 36

    // The step on screen follows the real one on the slide's commit, so the old
    // text leaves before the new arrives (same SlideSwap as every section change).
    property int shownStep: 0
    UI.SlideSwap {
        id: swap
        axis: "horizontal"
        travel: 24
        index: Services.Tour.index
        onCommit: win.shownStep = Services.Tour.index
    }
    readonly property var cur: Services.Tour.steps[win.shownStep]

    FocusScope {
        anchors.fill: parent
        focus: win.shown
        Keys.onEscapePressed: Services.Tour.stop()
        Keys.onRightPressed: Services.Tour.next()
        Keys.onReturnPressed: Services.Tour.next()
        Keys.onLeftPressed: Services.Tour.prev()
    }

    // The card is an ArriveCard: the box, its arrival in either panel style, its
    // fill and its edge come from there, and each piece arrives after the box.
    Widgets.ArriveCard {
        id: card
        shown: win.shown
        staged: true
        openW: win.implicitWidth
        openH: col.implicitHeight + 36
        openXOverride: 0
        openYOverride: 0
        cardRadius: Services.Sizes.panelR

        Column {
            id: col
            x: 20; y: 18
            width: parent.width - 40
            spacing: 12

            // What it is, and the way out.
            Item {
                width: parent.width
                height: 28
                opacity: card.stage(0)
                transform: Translate { y: card.riseOf(0) }
                Row {
                    spacing: 10
                    anchors.verticalCenter: parent.verticalCenter
                    opacity: swap.fade
                    transform: Translate { x: swap.offX }
                    Text {
                        textFormat: Text.PlainText
                        anchors.verticalCenter: parent.verticalCenter
                        text: win.cur.glyph
                        color: Services.Colors.ghost
                        font.family: "Material Symbols Rounded"
                        font.pixelSize: 22
                    }
                    Text {
                        textFormat: Text.PlainText
                        anchors.verticalCenter: parent.verticalCenter
                        text: Services.I18n.t("tour." + win.cur.id + ".title")
                        color: Services.Colors.snow
                        font.pixelSize: Services.Sizes.fsSectionTitle
                        font.bold: true
                        font.family: Services.Sizes.font
                    }
                }
                UI.CtlChip {
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    size: 26
                    glyph: ""
                    tip: Services.I18n.t("tour.close")
                    onTriggered: Services.Tour.stop()
                }
            }

            Text {
                textFormat: Text.PlainText
                width: parent.width
                wrapMode: Text.WordWrap
                text: Services.I18n.t("tour." + win.cur.id + ".body")
                color: Services.Colors.mist
                font.pixelSize: Services.Sizes.fsInput
                font.family: Services.Sizes.font
                lineHeight: 1.2
                opacity: swap.fade * card.stage(1)
                transform: [Translate { x: swap.offX }, Translate { y: card.riseOf(1) }]
            }

            // The real key for this step, when it has one.
            Rectangle {
                readonly property string txt: Services.Tour.keyText(win.cur.key)
                visible: txt !== ""
                width: chip.implicitWidth + 24
                height: 26
                radius: Services.Sizes.innerR
                color: Services.Colors.fillLine
                opacity: swap.fade * card.stage(2)
                transform: Translate { y: card.riseOf(2) }
                Text {
                    id: chip
                    textFormat: Text.PlainText
                    anchors.centerIn: parent
                    text: parent.txt
                    color: Services.Colors.ghost
                    font.pixelSize: Services.Sizes.fsMeta
                    font.bold: true
                    font.family: Services.Sizes.font
                }
            }

            // Where you are in it, and the two ways to move.
            Item {
                width: parent.width
                height: 34
                opacity: card.stage(3)
                transform: Translate { y: card.riseOf(3) }
                Row {
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 5
                    Repeater {
                        model: Services.Tour.steps.length
                        delegate: Rectangle {
                            required property int index
                            width: index === Services.Tour.index ? 18 : 6
                            height: 6
                            radius: 3
                            color: index === Services.Tour.index ? Services.Colors.ghost : Services.Colors.fillLine
                            Behavior on width { UI.Anim { speed: Services.Sizes.msMicro } }
                            Behavior on color { UI.ColorAnim { speed: Services.Sizes.msMicro } }
                        }
                    }
                }
                Row {
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 8
                    UI.CtlChip {
                        anchors.verticalCenter: parent.verticalCenter
                        size: 30
                        glyph: ""
                        tip: Services.I18n.t("tip.prev")
                        available: Services.Tour.index > 0
                        onTriggered: Services.Tour.prev()
                    }
                    UI.ActionBtn {
                        anchors.verticalCenter: parent.verticalCenter
                        accent: true
                        label: Services.I18n.t(Services.Tour.last ? "tour.done" : "tour.next")
                        onGo: Services.Tour.next()
                    }
                }
            }
        }
    }
}
