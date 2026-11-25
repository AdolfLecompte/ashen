import Quickshell
import Quickshell.Wayland
import QtQuick
import "root:/services" as Services
import "root:/modules/widgets" as Widgets

// Stopwatch, countdown and pomodoro, apart from the clock. While it is open
// the toast under the bar steps aside (Panels.timerBoxOut).
PanelWindow {
    id: win
    anchors { top: true; left: true; right: true; bottom: true }
    screen: Services.Screens.active
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    mask: Widgets.ShellMask { winW: win.width; winH: win.height; keepRect: card.restRect }
    readonly property bool shown: Services.Panels.timerVisible
    WlrLayershell.keyboardFocus: shown ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
    visible: shown || closeDelay.running
    onShownChanged: if (!shown) closeDelay.restart()
    Timer { id: closeDelay; interval: card.closeMs }

    MouseArea {
        anchors.fill: parent
        z: -1
        enabled: Services.Panels.timerVisible
        onClicked: Services.Panels.timerVisible = false
    }

    Widgets.PanelHost {
        staged: true
        id: card
        shown: Services.Panels.timerVisible
        pillKey: "timer"
        restSide: "center"
        pillCX: Services.BarGeometry.timerPillCenterX
        pillCY: Services.BarGeometry.timerPillCenterY
        pillW: Services.BarGeometry.timerPillW
        pillH: Services.BarGeometry.timerPillH
        pillActive: false
        pillGlyph: Services.BarGeometry.pillGlyph("timer")
        pillLabel: Services.BarGeometry.pillLabel("timer")

        readonly property int pad: 22
        openW: 520 + pad * 2
        openH: 420 + pad * 2
        cardRadius: 22

        body: Component {
            Item {
                readonly property Item glyphTarget: null
                readonly property Item labelTarget: null

                Widgets.TimerCard {
                    x: card.pad
                    y: card.pad
                    stageFn: i => Services.Sizes.stageOf(card.contentAmt, i)
                    riseFn: i => Services.Sizes.riseOf(card.contentAmt, i)
                }
            }
        }
    }
}
