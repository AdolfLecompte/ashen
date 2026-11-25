import QtQuick

import "root:/modules/widgets" as Widgets
import "root:/services" as Services
import "root:/modules/ui" as UI

// The shapes a widget can take, offered under it while the desktop is being
// arranged: one row for how much it shows, and a second for how it draws --
// for the widgets that have a second axis at all.
//
// It follows its widget rather than living inside it: Qt does not deliver mouse
// events to anything drawn outside its ancestors' bounds, and a row hanging off
// the bottom of a widget is exactly that.
Item {
    id: root

    required property string wid
    // The widget this row belongs to. Null while its loader is still empty.
    property Item target: null

    readonly property var styles: Services.Desktop.stylesOf(root.wid)
    readonly property var skins: Services.Desktop.skinsOf(root.wid)
    readonly property var faces: Services.Desktop.facesOf(root.wid)
    // One shape is not a choice.
    // Only ever opened by a right-click on its widget, and only while arranging.
    readonly property bool menu: Services.Desktop.menuFor === root.wid
    readonly property bool offered: root.target !== null && root.menu

    // Above every widget: two of them sitting close would otherwise bury one
    // another's row of shapes.
    z: 5
    visible: opacity > 0
    opacity: root.offered ? 1 : 0
    Behavior on opacity { UI.Anim { speed: Services.Sizes.msMicro } }

    implicitWidth: rows.width
    implicitHeight: rows.height
    width: implicitWidth
    height: implicitHeight

    x: root.target ? Math.max(8, Math.min(root.target.x + (root.target.width - width) / 2,
                                          (parent ? parent.width : 0) - width - 8)) : 0
    // Below the widget, or above it when the screen ends first.
    readonly property bool roomBelow: !root.target || !parent
        || root.target.y + root.target.height + 8 + height <= parent.height - 8
    y: !root.target ? 0 : root.roomBelow ? root.target.y + root.target.height + 8
                                         : root.target.y - height - 8

    // A row of chips in its own container pill, with the accent travelling to
    // the chosen one -- the same language as the wallpaper categories.
    component Bank: Rectangle {
        id: bank
        property var model_: []
        property string current: ""
        signal picked(string id)

        width: strip.width + 8
        height: strip.height + 8
        radius: Services.Sizes.pillR
        color: Services.Colors.surfacePill
        visible: bank.model_.length > 1

        Rectangle {
            // A child of the plate and of no Row: a Row lays out everything it
            // holds, and a marker in there takes a slot of its own.
            x: 4 + (strip.activeItem ? strip.activeItem.x : 0)
            y: 4
            width: strip.activeItem ? strip.activeItem.width : 0
            height: strip.height
            radius: Services.Sizes.innerR
            color: Services.Colors.ghost
            gradient: Services.Prefs.useGradients ? Services.Colors.accentGradient : null
            visible: strip.activeItem !== null
            Behavior on x { SmoothedAnimation { duration: Services.Sizes.msPronounced } }
            Behavior on width { SmoothedAnimation { duration: Services.Sizes.msPronounced } }
        }

        Row {
            id: strip
            x: 4
            y: 4
            spacing: 2
            property Item activeItem: null

            Repeater {
                model: bank.model_

                Item {
                    id: chip
                    required property var modelData
                    readonly property bool active: bank.current === chip.modelData.id

                    width: label.implicitWidth + 20
                    height: 26

                    // Letting go matters as much as taking hold: with nothing
                    // active the marker has to leave, or it keeps pointing at
                    // the shape you just stopped wearing.
                    onActiveChanged: {
                        if (chip.active) strip.activeItem = chip
                        else if (strip.activeItem === chip) strip.activeItem = null
                    }
                    Component.onCompleted: if (active) strip.activeItem = chip

                    Text {
                        textFormat: Text.PlainText
                        id: label
                        anchors.centerIn: parent
                        text: Services.I18n.tr("shape." + Services.I18n.slug(chip.modelData.label), chip.modelData.label)
                        // Hover brightens the word; the plate never changes.
                        color: chip.active ? Services.Colors.accentText
                             : hover.containsMouse ? Services.Colors.snow
                             : Services.Colors.mist
                        font.pixelSize: Services.Sizes.fsMeta
                        font.bold: true
                        font.family: Services.Sizes.font
                        Behavior on color { UI.ColorAnim { speed: Services.Sizes.msMicro } }
                    }

                    scale: Services.Sizes.hoverScale(hover.containsMouse, hover.pressed)
                    Behavior on scale { UI.Anim { speed: Services.Sizes.pillHoverMs } }

                    MouseArea {
                        id: hover
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: bank.picked(chip.modelData.id)
                    }
                }
            }
        }
    }

    Column {
        id: rows
        spacing: 6

        Bank {
            anchors.horizontalCenter: parent.horizontalCenter
            model_: root.styles
            // What it is wearing, not what was last picked: a frame pulled to
            // its own size wears none of these.
            current: Services.Desktop.activeStyle(root.wid)
            onPicked: id => {
                // A size picked while framing would resize the picture under
                // the hand still sliding it.
                if (Services.Desktop.cropping === root.wid) Services.Desktop.toggleCrop(root.wid)
                Services.Desktop.setStyle(root.wid, id)
            }
        }
        Bank {
            anchors.horizontalCenter: parent.horizontalCenter
            model_: root.skins
            current: Services.Desktop.entry(root.wid).skin
            onPicked: id => Services.Desktop.setSkin(root.wid, id)
        }
        Bank {
            anchors.horizontalCenter: parent.horizontalCenter
            // A dial writes no text, so there is no typeface to choose.
            model_: Services.Desktop.entry(root.wid).style === "analog" ? [] : root.faces
            current: Services.Desktop.entry(root.wid).face
            onPicked: id => Services.Desktop.setFace(root.wid, id)
        }

        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            visible: root.menu
            width: actions.width + 8
            height: actions.height + 8
            radius: Services.Sizes.pillR
            color: Services.Colors.surfacePill

            Row {
                id: actions
                x: 4
                y: 4
                spacing: 2
                ActionChip {
                    visible: !Services.Desktop.editMode
                    glyph: "\ue89f"      // open_with
                    label: Services.I18n.t("desktop.menu.move")
                    onPicked: Services.Desktop.editMode = true
                }
                ActionChip {
                    visible: Services.Desktop.screenKeys.length > 1
                    glyph: "\ue8d4"      // swap_horiz: to the other screen
                    label: Services.I18n.t("desktop.menu.screen")
                    onPicked: Services.Desktop.moveToNextScreen(root.wid)
                }
                ActionChip {
                    readonly property bool bare: Services.Desktop.entry(root.wid).bare
                    glyph: bare ? "\ue53b" : "\ue53c"      // layers / layers_clear
                    label: Services.I18n.t(bare ? "desktop.menu.plate" : "desktop.menu.bare")
                    onPicked: Services.Desktop.setBare(root.wid, !bare)
                }
                ActionChip {
                    glyph: "\ue872"      // delete
                    label: Services.I18n.t("desktop.menu.remove")
                    onPicked: Services.Desktop.takeAway(root.wid)
                }
            }
        }
    }

    component ActionChip: Item {
        id: act
        property string glyph: ""
        property string label: ""
        signal picked()

        width: actRow.width + 20
        height: 26
        scale: Services.Sizes.hoverScale(actHover.containsMouse, actHover.pressed)
        Behavior on scale { UI.Anim { speed: Services.Sizes.pillHoverMs } }

        Row {
            id: actRow
            anchors.centerIn: parent
            spacing: 6
            Text {
                textFormat: Text.PlainText
                anchors.verticalCenter: parent.verticalCenter
                text: act.glyph
                color: actHover.containsMouse ? Services.Colors.snow : Services.Colors.mist
                font.pixelSize: 15
                font.family: "Material Symbols Rounded"
            }
            Text {
                textFormat: Text.PlainText
                anchors.verticalCenter: parent.verticalCenter
                text: act.label
                color: actHover.containsMouse ? Services.Colors.snow : Services.Colors.mist
                font.pixelSize: Services.Sizes.fsMeta
                font.bold: true
                font.family: Services.Sizes.font
            }
        }
        MouseArea {
            id: actHover
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: act.picked()
        }
    }
}
