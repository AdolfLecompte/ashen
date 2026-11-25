import QtQuick

import "root:/modules/widgets" as Widgets
import "root:/services" as Services
import "root:/modules/ui" as UI

// The picker's bar: the filter, the three kinds of wallpaper and the screen the
// pick is for, in ONE panel surface told apart by hairlines.
Item {
    id: tabsWrap
    // The picker window: its filter, category and the screen it targets.
    required property var picker
    anchors.top: parent.top
    anchors.horizontalCenter: parent.horizontalCenter
    width: toolbar.width
    height: toolbar.height
    z: 30
    property Item activeTab: null

    // How far the picker's entrance has brought this piece in (0..1).
    property real amt: 0
    opacity: amt
    transform: Translate { y: (1 - tabsWrap.amt) * -14 }

    // ONE bar, not a line of thin pills. Three separate
    // plates 34 high read as nothing over a photograph:
    // this is a panel surface with its own edge, and the
    // three jobs inside it are told apart by a hairline
    // rather than by a gap.
    Rectangle {
        id: toolbar
        anchors.centerIn: parent
        width: zones.width
        height: 46
        radius: 16
        color: Services.Colors.surfacePanel
        border.width: Services.Colors.panelEdgeW
        border.color: Services.Colors.panelEdgeColor

    Row {
        id: zones
        anchors.verticalCenter: parent.verticalCenter
        spacing: 0

    // Filters by file name. It is a readout, not a field:
    // the typing arrives from the window's key handler, see
    // the comment on Keys.onPressed there.
    Item {
        id: searchZone
        anchors.verticalCenter: parent.verticalCenter
        width: 236
        height: toolbar.height

        UI.SearchField {
            anchors.fill: parent
            bare: true
            readout: true
            placeholder: Services.I18n.t("wall.search")
            text: picker.query
            onCleared: picker.query = ""
        }
    }

    Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        width: 1
        height: 22
        color: Services.Colors.fillLine
    }

    // Both tabs share the bar's plate now, so only the
    // sliding indicator paints -- workspace style.
    Item {
        id: container
        anchors.verticalCenter: parent.verticalCenter
        width: tabs.width + 16
        height: toolbar.height

        // Sliding highlight behind the active tab (workspace-style)
        Rectangle {
            visible: tabsWrap.activeTab !== null
            x: 8 + (tabsWrap.activeTab ? tabsWrap.activeTab.x : 0)
            width: tabsWrap.activeTab ? tabsWrap.activeTab.width : 0
            height: 30
            anchors.verticalCenter: parent.verticalCenter
            radius: 11
            color: Services.Colors.ghost
            gradient: Services.Prefs.useGradients ? Services.Colors.accentGradient : null
            Behavior on x { UI.Glide { speed: Services.Sizes.msPronounced } }
            Behavior on width { UI.Glide { speed: Services.Sizes.msStandard } }
        }

        Row {
        id: tabs
        anchors.verticalCenter: parent.verticalCenter
        anchors.left: parent.left
        anchors.leftMargin: 8
        spacing: 8


    Repeater {
        model: [
            { id: "static",   label: Services.I18n.t("wall.static"),   icon: "\ue3f4" },
            { id: "animated", label: Services.I18n.t("wall.animated"), icon: "\ue02c" }
        ]

        delegate: Rectangle {
            required property var modelData
            readonly property bool active: picker.category === modelData.id
            readonly property int count: modelData.id === "animated" ? picker.animatedCount : picker.staticCount
            onActiveChanged: if (active) tabsWrap.activeTab = this
            Component.onCompleted: if (active) tabsWrap.activeTab = this

            height: 30
            width: tabRow.implicitWidth + 22
            radius: 11
            // Only the sliding indicator carries the active fill;
            // idle tabs are bare -- hover only brightens them,
            // it never paints a plate.
            color: "transparent"

            Behavior on color { UI.ColorAnim { speed: Services.Sizes.msMicro } }

            Row {
                id: tabRow
                anchors.centerIn: parent
                spacing: 6

                Text {
                    textFormat: Text.PlainText
                    text: parent.parent.modelData.icon
                    color: parent.parent.active ? Services.Colors.accentText
                         : tabHover.containsMouse ? Services.Colors.snow
                         : Services.Colors.mist
                    font.pixelSize: 15
                    font.family: "Material Symbols Rounded"
                    anchors.verticalCenter: parent.verticalCenter
                }
                Text {
                    textFormat: Text.PlainText
                    text: parent.parent.modelData.label + "  " + parent.parent.count
                    color: parent.parent.active ? Services.Colors.accentText
                         : tabHover.containsMouse ? Services.Colors.snow
                         : Services.Colors.mist
                    font.pixelSize: 12
                    font.bold: parent.parent.active
                    font.family: Services.Sizes.font
                    anchors.verticalCenter: parent.verticalCenter
                }
            }

            MouseArea {
                id: tabHover
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: picker.category = parent.modelData.id
            }
        }
    }
}
}

    Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        visible: screenZone.visible
        width: 1
        height: 22
        color: Services.Colors.fillLine
    }

    // Which screen the next pick lands on. It only exists
    // with a second monitor plugged in: on one screen there
    // is nothing to choose and the picker is the old one.
    Item {
        id: screenZone
        anchors.verticalCenter: parent.verticalCenter
        visible: Services.Displays.monitors.length > 1
        width: visible ? 218 : 0
        height: toolbar.height

        Widgets.DevicePicker {
            id: screenPick
            anchors.left: parent.left
            anchors.leftMargin: 8
            anchors.verticalCenter: parent.verticalCenter
            width: 202
            // Matches the pills beside it and borrows the
            // bar's own plate, so the toolbar stays one
            // surface instead of a control parked on it.
            rowH: 30
            headPlate: "transparent"
            overlay: true
            glyph: "\ue30c"
            current: picker.targetOutput
            devices: {
                const rows = [{ name: "", desc: Services.I18n.t("wall.allScreens") }]
                for (const m of Services.Displays.monitors)
                    rows.push({ name: m.name,
                                desc: m.description && m.description !== ""
                                      ? m.name + " · " + m.description : m.name })
                return rows
            }
            onPicked: name => picker.retarget(name)
        }
    }
}
}
}
