import Quickshell
import Quickshell.Wayland
import QtQuick
import "root:/services" as Services
import "root:/modules/widgets" as Widgets
import "root:/modules/ui" as UI

// Sound as one thing with two sides, not two stacked copies of the same three
// controls. The dial says what the level is; the categories under it say whose.
// Output and input share the layout, the slider and the device list, so moving
// between them moves nothing on screen except the reading.
PanelWindow {
    id: win
    property string quietLine: Services.Voice.pick("audio.noApps")
    anchors { top: true; left: true; right: true; bottom: true }
    screen: Services.Screens.active
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    // Everything but the bar's strip: a click on a pill has to reach it,
    // or changing panels costs two. See widgets/ShellMask.qml.
    mask: Widgets.ShellMask { winW: win.width; winH: win.height; keepRect: card.restRect }
    // stays mapped through the close animation, so the exit plays in reverse
    readonly property bool shown: Services.AppState.volumeVisible
    WlrLayershell.keyboardFocus: shown ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
    visible: shown || closeDelay.running
    // Opening resyncs the body with the tab: a cross-fade cut short by closing
    // used to leave the panel showing the side you were not on.
    onShownChanged: {
        if (win.shown) win.shownCat = win.cat
        else closeDelay.restart()
    }
    // Mapped until the drop is all the way home; see DropCard.closeMs.
    Timer { id: closeDelay; interval: card.closeMs }

    // `cat` is the tab you picked; `shownCat` is what the body shows. It turns
    // over at the bottom of the cross-fade so the contents never swap under a
    // fully opaque body.
    property string cat: "output"
    property string shownCat: "output"
    onCatChanged: if (!win.shown) win.shownCat = win.cat

    readonly property bool isOut: win.cat !== "input"
    readonly property int level: win.isOut ? Services.Audio.volume : Services.Audio.micVolume
    readonly property bool muted: win.isOut ? Services.Audio.muted : Services.Audio.micMuted
    // The output glyph is read off the bar chip, never rebuilt here: that set
    // has a headphones variant, and a second copy of the rule went out of step
    // with it the moment headphones were plugged in.
    readonly property string catGlyph: win.isOut
        ? Services.AppState.pillGlyph("volume")
        : (Services.Audio.micMuted ? "\ue02b" : "\ue31d")

    function setLevel(ratio) {
        ratio = Math.max(0, Math.min(1, ratio))
        const pct = Math.round(ratio * 100)
        if (win.isOut) {
            Services.Audio.setVolume(pct)
        } else {
            Services.Audio.setMicVolume(pct)
        }
    }
    function toggleMute() {
        if (win.isOut) Services.Audio.toggleMute()
        else Services.Audio.toggleMicMute()
    }

    MouseArea {
        anchors.fill: parent
        z: -1
        // Off while the panel is closing: the window stays mapped for the
        // animation, and a live dismiss layer ate the next click.
        enabled: Services.AppState.volumeVisible
        onClicked: Services.AppState.volumeVisible = false
    }

    // Falls out of its chip like a drop, the same opening as the clock.
    Widgets.PanelHost {
        staged: true
        id: card
        shown: Services.AppState.volumeVisible
        pillCX: Services.AppState.volumePillCenterX
        pillCY: Services.AppState.volumePillCenterY
        pillActive: !Services.Audio.muted && Services.Audio.volume > 0
        pillGlyph: Services.AppState.pillGlyph("volume")
        pillLabel: Services.AppState.pillLabel("volume")
        // The chip's speaker glyph lands on the dial's, its reading in the
        // middle of the dial: the same two things, moved.
        pillW: Services.AppState.volumePillW
        pillH: Services.AppState.volumePillH
        openW: 460
        openH: (card.bodyItem ? card.bodyItem.contentH : 0) + 32

        pillKey: "volume"
        restSide: "right"

        body: Component {
            Item {
                readonly property real contentH: col.implicitHeight
                readonly property Item glyphTarget: dial.glyphItem
                readonly property Item labelTarget: dial.labelItem



                UI.SlideSwap {
                    id: swap
                    axis: "horizontal"
                    index: win.cat === "apps" ? 2 : (win.cat === "input" ? 1 : 0)
                    onCommit: win.shownCat = win.cat
                }

                Column {
                    id: col
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.margins: 16
                    spacing: 14

                    // ── The reading and the bar ────────────────────────────
                    // A card holding the number and the slider. It used to be a
                    // vessel of liquid rising behind them, which said the level a
                    // second time -- the slider already is the level.
                    Rectangle {
                        id: dial
                        opacity: card.stage(0)
                        transform: Translate { y: card.riseOf(0) }
                        width: parent.width
                        height: 118
                        radius: Services.Sizes.cardLgR
                        color: Services.Colors.plate

                        readonly property Item glyphItem: volGlyph
                        readonly property Item labelItem: volLabel

                        // A tap on the card mutes. First child, so the slider's
                        // own handle wins over it.
                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: win.toggleMute()
                        }

                        // No device line above the number: the picker right under this
                        // card names it, and naming it twice was the panel reading
                        // itself out.
                        Row {
                            x: 18
                            y: 18
                            spacing: 8

                            Text {
                                textFormat: Text.PlainText
                                id: volGlyph
                                anchors.verticalCenter: parent.verticalCenter
                                text: win.catGlyph
                                visible: !card.morphingGlyph
                                color: Services.Colors.snow
                                font.pixelSize: 26
                                font.family: "Material Symbols Rounded"
                            }
                            Text {
                                textFormat: Text.PlainText
                                id: volLabel
                                anchors.verticalCenter: parent.verticalCenter
                                text: Math.round(levelBar.shown * 100) + "%"
                                visible: !card.morphingLabel
                                color: win.muted ? Services.Colors.mist : Services.Colors.snow
                                font.pixelSize: 34
                                font.bold: true
                                font.family: Services.Sizes.font
                            }
                        }

                        UI.SliderTrack {
                            id: levelBar
                            x: 18
                            width: parent.width - 36
                            anchors.bottom: parent.bottom
                            anchors.bottomMargin: 16
                            hitMargin: 10
                        dimmed: win.muted
                            fillColor: win.muted ? Services.Colors.mist : Services.Colors.ghost
                            value: (win.isOut ? Services.Audio.volume
                                              : Services.Audio.micVolume) / 100
                            onMoved: r => win.setLevel(r)
                        }
                    }

                    // ── Three sides ───────────────────────────────────────
                    // Output, input, and what each program is playing. One
                    // accent travels between them; the movement is what says
                    // which one you picked.
                    Item {
                        id: tabs
                        opacity: card.stage(1)
                        transform: Translate { y: card.riseOf(1) }
                        width: parent.width
                        height: 30

                        readonly property var ids: ["output", "input", "apps"]
                        readonly property real slotW: (width - 8) / 3

                        Rectangle {
                            width: tabs.slotW
                            height: parent.height
                            radius: Services.Sizes.innerR
                            x: (tabs.ids.indexOf(win.cat)) * (tabs.slotW + 4)
                            color: Services.Colors.ghost
                            gradient: Services.Prefs.useGradients ? Services.Colors.accentGradient : null
                            Behavior on x { SmoothedAnimation { duration: Services.Sizes.msPronounced } }
                        }

                        Row {
                            anchors.fill: parent
                            spacing: 4

                            Repeater {
                                model: [
                                    { id: "output", label: Services.I18n.t("volume.output"), glyph: "\ue050" },
                                    { id: "input",  label: Services.I18n.t("volume.input"),  glyph: "\ue31d" },
                                    { id: "apps",   label: Services.I18n.t("volume.apps"),   glyph: "\ue5c3" },
                                ]
                                delegate: Item {
                                    id: tab
                                    required property var modelData
                                    readonly property bool active: win.cat === modelData.id
                                    width: tabs.slotW
                                    height: tabs.height

                                    readonly property color fg: tab.active
                                        ? Services.Colors.accentText
                                        : (tabHover.containsMouse ? Services.Colors.snow
                                                                  : Services.Colors.mist)

                                    Row {
                                        anchors.centerIn: parent
                                        spacing: 5
                                        Text {
                                            textFormat: Text.PlainText
                                            anchors.verticalCenter: parent.verticalCenter
                                            text: tab.modelData.glyph
                                            color: tab.fg
                                            font.family: "Material Symbols Rounded"
                                            font.pixelSize: 14
                                            Behavior on color { UI.ColorAnim { speed: Services.Sizes.msMicro } }
                                        }
                                        Text {
                                            textFormat: Text.PlainText
                                            anchors.verticalCenter: parent.verticalCenter
                                            text: tab.modelData.label
                                            color: tab.fg
                                            font.pixelSize: Services.Sizes.fsMeta
                                            font.bold: true
                                            font.family: Services.Sizes.font
                                            Behavior on color { UI.ColorAnim { speed: Services.Sizes.msMicro } }
                                        }
                                    }

                                    MouseArea {
                                        id: tabHover
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: win.cat = tab.modelData.id
                                    }
                                }
                            }
                        }
                    }

                    // ── The side you picked, on its own plate ─────────────
                    Rectangle {
                        opacity: card.stage(2)
                        transform: Translate { y: card.riseOf(2) }
                        width: parent.width
                        height: body.height + 24
                        radius: Services.Sizes.cardLgR
                        color: Services.Colors.plate

                    Item {
                        id: body
                        x: 12
                        y: 12
                        width: parent.width - 24
                        height: shownItem ? shownItem.implicitHeight : 0
                        clip: true
                        opacity: swap.fade
                        transform: Translate { x: swap.offX; y: swap.offY }

                        readonly property bool onApps: win.shownCat === "apps"
                        readonly property bool out: win.shownCat === "output"
                        readonly property Item shownItem: body.onApps ? appCol : devPicker
                        // Not while the panel is still arriving: its layouts are first measured
                        // on the frame it maps, and animating that jump slid a panel centred on a
                        // side-bar pill. Only a real tab change travels.
                        Behavior on height {
                            enabled: card.contentAmt >= 1
                            NumberAnimation {
                                duration: Services.Sizes.msPronounced
                                easing.type: Services.Sizes.easeOut
                            }
                        }

                        Widgets.DevicePicker {
                            id: devPicker
                            width: parent.width
                            visible: !body.onApps
                            glyph: body.out ? "\ue050" : "\ue029"
                            devices: body.out ? Services.Audio.sinks : Services.Audio.sources
                            current: body.out ? Services.Audio.defaultSink
                                              : Services.Audio.defaultSource
                            onPicked: name => body.out ? Services.Audio.setSink(name)
                                                       : Services.Audio.setSource(name)
                        }

                        // One row per program that is making sound, each with
                        // its own bar. Nothing here when nothing is playing --
                        // an empty list is the honest answer.
                        Column {
                            id: appCol
                            width: parent.width
                            visible: body.onApps
                            spacing: 8

                            Text {
                                textFormat: Text.PlainText
                                visible: Services.Audio.streams.length === 0
                                width: parent.width
                                horizontalAlignment: Text.AlignHCenter
                                topPadding: 14
                                bottomPadding: 14
                                text: win.quietLine
                                color: Services.Colors.ash
                                font.pixelSize: Services.Sizes.fsBody
                                font.family: Services.Sizes.font
                            }

                            Repeater {
                                model: Services.Audio.streams

                                delegate: Rectangle {
                                    id: streamRow
                                    required property var modelData
                                    readonly property bool sMuted: modelData.audio ? modelData.audio.muted : false
                                    readonly property int sVol: modelData.audio ? Math.round(modelData.audio.volume * 100) : 0
                                    width: parent.width
                                    height: 48
                                    color: "transparent"

                                    Column {
                                        anchors.fill: parent
                                        anchors.leftMargin: 2
                                        anchors.rightMargin: 2
                                        anchors.topMargin: 6
                                        spacing: 6

                                        Row {
                                            width: parent.width
                                            spacing: 6

                                            Text {
                                                textFormat: Text.PlainText
                                                anchors.verticalCenter: parent.verticalCenter
                                                text: streamRow.sMuted ? "\ue04f" : "\ue050"
                                                color: streamRow.sMuted ? Services.Colors.mist
                                                                        : Services.Colors.ghost
                                                font.pixelSize: 14
                                                font.family: "Material Symbols Rounded"
                                                MouseArea {
                                                    anchors.fill: parent
                                                    anchors.margins: -6
                                                    cursorShape: Qt.PointingHandCursor
                                                    onClicked: Services.Audio.toggleStreamMute(modelData)
                                                }
                                            }
                                            Text {
                                                textFormat: Text.PlainText
                                                anchors.verticalCenter: parent.verticalCenter
                                                width: parent.width - 60
                                                text: Services.Audio.streamLabel(modelData)
                                                color: Services.Colors.snow
                                                font.pixelSize: Services.Sizes.fsBody
                                                font.bold: true
                                                font.family: Services.Sizes.font
                                                elide: Text.ElideRight
                                            }
                                            Text {
                                                textFormat: Text.PlainText
                                                anchors.verticalCenter: parent.verticalCenter
                                                text: streamRow.sVol + "%"
                                                color: Services.Colors.mist
                                                font.pixelSize: Services.Sizes.fsMeta
                                                font.family: Services.Sizes.font
                                            }
                                        }

                                        UI.SliderTrack {
                                            width: parent.width
                                            hitMargin: 10
                                            dimmed: streamRow.sMuted
                                            fillColor: streamRow.sMuted ? Services.Colors.mist
                                                                        : Services.Colors.ghost
                                            value: streamRow.sVol / 100
                                            onMoved: r => Services.Audio.setStreamVolume(modelData, r * 100)
                                        }
                                    }
                                }
                            }
                        }
                    }
                    }

                    // ── Brightness: its own plate at the foot ─────────────
                    Rectangle {
                        width: parent.width
                        height: brightRow.implicitHeight + 28
                        radius: Services.Sizes.cardLgR
                        color: Services.Colors.plate

                        UI.SliderRow {
                            id: brightRow
                            x: 14
                            width: parent.width - 28
                            anchors.verticalCenter: parent.verticalCenter
                            inline: true
                            glyph: Services.Brightness.icon(Services.Brightness.level)
                            value: Services.Brightness.level
                            onMoved: pct => Services.Brightness.setLevel(pct)
                        }
                    }
                }
            }
        }
    }

    // Escape closes it; the arrows act on what it shows.
    Widgets.PanelKeys {
        shown: Services.AppState.volumeVisible
        onCloseRequested: Services.AppState.volumeVisible = false
        onStepUp: Services.Audio.setVolume(Services.Audio.volume + 5)
        onStepDown: Services.Audio.setVolume(Services.Audio.volume - 5)
        onMutePressed: Services.Audio.toggleMute()
    }
}
