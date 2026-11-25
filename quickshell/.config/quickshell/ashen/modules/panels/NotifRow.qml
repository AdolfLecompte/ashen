import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import "root:/modules/widgets" as Widgets
import "root:/services" as Services
import "root:/modules/ui" as UI

// One notification in the panel's list. It asks for its own removal; the panel owns the list.
Item {
    id: row
    signal removeRequested(var id)
    property var entry: ({})
    // Its place in the sweep when everything is being cleared.
    property int clearDelay: 0
    property bool clearing: false

    // Is the pointer anywhere in this row, its buttons included. A child
    // MouseArea takes hover off the one underneath it, so the row cannot
    // ask its own MouseArea: a HoverHandler still sees the pointer while
    // it is over the × or an action button.
    readonly property alias pointed: rowPointer.hovered

    readonly property bool isSystem: entry.source === "system"
    readonly property bool unread: entry.read === false
    // The buttons the sender offered, minus the one the row itself is.
    readonly property var acts: (entry.actions || []).filter(a => a.id !== "default")
    // Only live while the notification behind them is: a stored button has
    // nothing left to press.
    readonly property bool hasActs: acts.length > 0
                                    && Services.Notifications.liveIds.indexOf(entry.id) !== -1

    readonly property int contentH: isSystem ? 38 : (bodyText.visible ? 84 : 62)
    height: contentH + (hasActs ? 38 : 0)
    Behavior on height { UI.Anim { speed: Services.Sizes.msMicro } }

    // The sweep: each row leaves towards the edge, in its own turn.
    onClearingChanged: if (clearing) sweepOut.start()
    SequentialAnimation {
        id: sweepOut
        PauseAnimation { duration: row.clearDelay }
        ParallelAnimation {
            UI.Anim { target: plate; property: "opacity"; to: 0; speed: Services.Sizes.msStandard; curve: Services.Sizes.easeIn }
            UI.Anim { target: rowSlide; property: "x"; to: -34; speed: 240; curve: Services.Sizes.easeIn }
        }
    }

    Rectangle {
        id: plate
        anchors.fill: parent
        radius: 12
        color: row.isSystem ? "transparent"
                            : Services.Colors.ghostAlpha(row.pointed ? 0.14 : 0.08)
        Behavior on color { UI.ColorAnim { speed: Services.Sizes.msMicro } }
        transform: Translate { id: rowSlide }
        clip: true

        // Clicking a row goes where the notification points, the same as
        // clicking its toast did. It only reported hover before, so a
        // notification you had already let expire was a dead end.
        HoverHandler { id: rowPointer }

        MouseArea {
            id: rowHover
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: row.isSystem ? Qt.ArrowCursor : Qt.PointingHandCursor
            onClicked: if (!row.isSystem) Services.Notifications.activateFromHistory(row.entry.id)
        }

        // Unread marker: a bar down the leading edge, no extra chrome.
        Rectangle {
            visible: row.unread && !row.isSystem
            anchors.left: parent.left
            anchors.top: parent.top
            anchors.topMargin: 14
            width: 3
            height: row.contentH - 28
            radius: 2
            color: Services.Colors.ghost
        }

        // ── System notices: subtle, one line, no icon ──
        RowLayout {
            visible: row.isSystem
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            height: row.contentH
            anchors.leftMargin: 12
            anchors.rightMargin: 12
            spacing: 8

            Text {
                textFormat: Text.PlainText
                text: row.entry.summary || ""
                color: Services.Colors.mist
                font.pixelSize: 11
                font.family: Services.Sizes.font
            }
            Text {
                textFormat: Text.PlainText
                text: row.entry.body || ""
                color: Services.Colors.ash
                font.pixelSize: 11
                font.family: Services.Sizes.font
                Layout.fillWidth: true
            }
            Text {
                textFormat: Text.PlainText
                text: Services.Notifications.relTime(row.entry.timestamp, Services.Notifications.clockTick)
                color: Services.Colors.ash
                font.pixelSize: 9
                font.family: Services.Sizes.font
            }
        }

        // ── App notices: art, who it is from, what it says ──
        Item {
            visible: !row.isSystem
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: 12
            height: row.contentH - 24

            ClippingRectangle {
                id: artBox
                width: 34; height: 34
                radius: 11
                anchors.top: parent.top
                color: Services.Colors.fillLine
                Image {
                    id: appIconImg
                    // The notice's own art fills the frame; a bare app icon
                    // is padded, because app icons are drawn to sit on one.
                    readonly property bool isArt: (row.entry.image || "") !== ""
                    anchors.fill: parent
                    anchors.margins: isArt ? 0 : 6
                    source: row.entry.image || row.entry.icon || ""
                    sourceSize.width: 64
                    sourceSize.height: 64
                    fillMode: isArt ? Image.PreserveAspectCrop : Image.PreserveAspectFit
                    visible: status === Image.Ready
                }
                Text {
                    textFormat: Text.PlainText
                    anchors.centerIn: parent
                    visible: appIconImg.status !== Image.Ready
                    text: "\uf727"
                    color: Services.Colors.ghost
                    font.pixelSize: 16
                    font.family: "Material Symbols Rounded"
                }
            }

            Column {
                anchors.left: artBox.right
                anchors.leftMargin: 10
                anchors.right: parent.right
                anchors.rightMargin: 26
                anchors.top: parent.top
                spacing: 2

                Row {
                    width: parent.width
                    spacing: 6
                    Text {
                        textFormat: Text.PlainText
                        width: Math.min(implicitWidth, parent.width - 60)
                        text: (row.entry.appName || Services.I18n.t("notify.unknownApp")).toUpperCase()
                        color: Services.Colors.ash
                        font.pixelSize: 8
                        font.family: Services.Sizes.font
                        font.letterSpacing: 1.2
                        elide: Text.ElideRight
                    }
                    Rectangle {
                        width: 2; height: 2; radius: 1
                        anchors.verticalCenter: parent.verticalCenter
                        color: Services.Colors.ash
                    }
                    Text {
                        textFormat: Text.PlainText
                        text: Services.Notifications.relTime(row.entry.timestamp, Services.Notifications.clockTick)
                        color: Services.Colors.ash
                        font.pixelSize: 8
                        font.family: Services.Sizes.font
                    }
                }
                Text {
                    textFormat: Text.PlainText
                    width: parent.width
                    text: row.entry.summary || row.entry.appName || ""
                    color: Services.Colors.snow
                    font.pixelSize: 12
                    font.bold: true
                    font.family: Services.Sizes.font
                    elide: Text.ElideRight
                    topPadding: 1
                }
                Text {
                    textFormat: Text.PlainText
                    id: bodyText
                    width: parent.width
                    visible: (row.entry.body || "") !== ""
                    text: row.entry.body || ""
                    color: Services.Colors.mist
                    font.pixelSize: 10
                    font.family: Services.Sizes.font
                    elide: Text.ElideRight
                    maximumLineCount: 2
                    wrapMode: Text.WordWrap
                }
            }
        }

        // Only under the pointer: a row of permanent × down the list turns
        // the history into a column of buttons.
        UI.IconButton {
            // A system row is a row like any other. With this off, a
            // screenshot toast could only be got rid of by clearing the
            // whole history -- there was no way to dismiss just the one.
            anchors.top: parent.top
            anchors.right: parent.right
            anchors.margins: 8
            size: 24
            glyph: "\ue5cd"
            // Its own hover counts too: the button sits ON TOP of the row's
            // MouseArea, so reaching for it took the hover off the row and
            // it faded out from under the pointer. That is what
            // IconButton.hovered is for.
            opacity: row.pointed ? 1 : 0
            // Faded out is not gone: at opacity 0 it still swallowed the
            // clicks in that corner, so the top-right of every row
            // dismissed the notice instead of opening it.
            visible: opacity > 0.01
            Behavior on opacity { UI.Anim { speed: Services.Sizes.msMicro } }
            onActivated: row.removeRequested(row.entry.id)
        }

        // Sender-supplied buttons, reachable at last: the server has always
        // advertised actionsSupported, but nothing ever drew them.
        Row {
            visible: row.hasActs
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.leftMargin: 56
            anchors.rightMargin: 12
            anchors.bottomMargin: 8
            spacing: 6

            Repeater {
                model: row.acts.slice(0, 3)
                delegate: Rectangle {
                    required property var modelData
                    height: 26
                    width: Math.min(130, rowActLabel.implicitWidth + 20)
                    radius: 8
                    color: Services.Colors.fillRest
                    Behavior on color { UI.ColorAnim { speed: Services.Sizes.msMicro } }
                    scale: Services.Sizes.hoverScale(rowActHover.containsMouse, rowActHover.pressed)
                    Behavior on scale { UI.Anim { speed: Services.Sizes.pillHoverMs; curve: Services.Sizes.easeOut } }

                    Text {
                        textFormat: Text.PlainText
                        id: rowActLabel
                        anchors.centerIn: parent
                        text: modelData.text || modelData.id
                        color: rowActHover.containsMouse ? Services.Colors.snow : Services.Colors.mist
                        font.pixelSize: 10
                        font.family: Services.Sizes.font
                        elide: Text.ElideRight
                        Behavior on color { UI.ColorAnim { speed: Services.Sizes.msMicro } }
                    }

                    MouseArea {
                        id: rowActHover
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: Services.Notifications.invokeAction(row.entry.id, modelData.id)
                    }
                }
            }
        }
    }
}
