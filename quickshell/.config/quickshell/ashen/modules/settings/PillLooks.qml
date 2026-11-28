import QtQuick
import QtQuick.Layouts

import "root:/services" as Services
import "root:/modules/ui" as UI

// How each capsule on the bar draws itself, as a list and its detail: the
// capsules that have something to decide on the left, what the picked one
// offers on the right. One thing is open at a time, so the page has no uneven
// grid of cards to scan and every control sits next to the name it belongs to.
ColumnLayout {
    id: root

    property string picked: ""

    // Only the capsules with something to decide: a card that asks nothing was
    // an empty box with a name in it.
    readonly property var pills: Services.Pills.arrangeable.filter(
        id => Services.BarLayout.barSectionOf(id) !== ""
              && (Services.Pills.hasContentChoice(id) || id === "workspaces"))
    // What is open: the pick, or the first one while nothing is picked or the
    // pick has left the bar.
    readonly property string shown: root.pills.indexOf(root.picked) !== -1 ? root.picked
                                  : root.pills.length > 0 ? root.pills[0] : ""

    // What a capsule is set to, in a word, for its row in the list.
    function valueOf(id) {
        if (id === "workspaces") {
            const k = Services.Prefs.workspaceLook
            return Services.I18n.t("settings.bar.ws" + k.charAt(0).toUpperCase() + k.slice(1))
        }
        return Services.I18n.t("settings.layout." + Services.BarLayout.contentOf(id))
    }

    spacing: 8

    UI.SectionLabel { text: Services.I18n.t("settings.layout.look") }

    RowLayout {
        Layout.fillWidth: true
        Layout.topMargin: 4
        spacing: 10

        Column {
            Layout.preferredWidth: 230
            Layout.alignment: Qt.AlignTop
            spacing: 4
            Repeater {
                model: root.pills
                delegate: UI.PlateRow {
                    id: row
                    required property var modelData
                    width: parent.width
                    glyph: Services.Pills.glyph(row.modelData)
                    label: Services.Pills.label(row.modelData)
                    value: root.valueOf(row.modelData)
                    selected: row.modelData === root.shown
                    onClicked: root.picked = row.modelData
                }
            }
        }

        Rectangle {
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignTop
            Layout.preferredHeight: detail.implicitHeight + 24
            radius: Services.Sizes.innerR
            color: Services.Colors.fillInset

            ColumnLayout {
                id: detail
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                anchors.leftMargin: 12
                anchors.rightMargin: 12
                spacing: 8

                // The capsule, named once, with the glyph of its row and of the
                // drag chips above so they read as one thing.
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8
                    UI.Label {
                        text: Services.Pills.glyph(root.shown)
                        color: Services.Colors.ghost
                        font.pixelSize: 15
                        font.family: "Material Symbols Rounded"
                    }
                    UI.Label {
                        Layout.fillWidth: true
                        text: Services.Pills.label(root.shown)
                        elide: Text.ElideRight
                        font.pixelSize: Services.Sizes.fsMeta
                        font.bold: true
                    }
                }

                // WHAT it shows: full, compact or icon.
                UI.Segmented {
                    visible: Services.Pills.hasContentChoice(root.shown)
                    Layout.fillWidth: true
                    cellHeight: 28
                    options: Services.Pills.contentsFor(root.shown).map(v => ({
                        id: v.id, icon: "", label: Services.I18n.t("settings.layout." + v.id)
                    }))
                    current: Services.BarLayout.contentOf(root.shown)
                    onPicked: id => Services.BarLayout.setContent(root.shown, id)
                }

                // Workspaces has no full / compact / icon: what its chips show is
                // this choice instead. Each cell shows a sample of what the bar
                // will draw, its name small below.
                UI.Segmented {
                    visible: root.shown === "workspaces"
                    Layout.fillWidth: true
                    cellHeight: 50
                    options: [
                        { id: "icons",   label: Services.I18n.t("settings.bar.wsIcons"),
                          sample: Services.Windows.glyphTerminal + " " + Services.Windows.glyphInternet,
                          font: "Material Symbols Rounded" },
                        { id: "numbers", label: Services.I18n.t("settings.bar.wsNumbers"), sample: "1 2 3" },
                        { id: "dots",    label: Services.I18n.t("settings.bar.wsDots"), sample: "\u25cf \u2501 \u25cf" },
                        { id: "pacman",  label: Services.I18n.t("settings.bar.wsPacman"),
                          sample: "\udb82\udfaf \u2022 \udb80\udea0" },
                        // Needs a CJK font; greyed out without one.
                        { id: "kanji",   label: Services.I18n.t("settings.bar.wsKanji"),
                          sample: "\u4e00 \u4e8c", font: "Noto Sans CJK JP",
                          available: Qt.fontFamilies().indexOf("Noto Sans CJK JP") !== -1 }
                    ]
                    cellFace: Component {
                        Column {
                            property var modelData
                            property bool active
                            spacing: 2
                            Text {
                                textFormat: Text.PlainText
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: parent.modelData ? parent.modelData.sample : ""
                                font.family: parent.modelData && parent.modelData.font
                                             ? parent.modelData.font : Services.Sizes.font
                                font.pixelSize: 14
                                font.bold: true
                                color: parent.active ? Services.Colors.accentText : Services.Colors.snow
                            }
                            Text {
                                textFormat: Text.PlainText
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: parent.modelData ? parent.modelData.label : ""
                                font.family: Services.Sizes.font
                                font.pixelSize: 10
                                color: parent.active ? Services.Colors.accentText : Services.Colors.mist
                            }
                        }
                    }
                    current: Services.Prefs.workspaceLook
                    onPicked: id => Services.Prefs.workspaceStyle = id
                }

                // Workspaces alone carries a quantity and two switches.
                UI.FieldRow {
                    visible: root.shown === "workspaces"
                    label: Services.I18n.t("settings.layout.wsCount")
                    UI.StepBtn {
                        glyph: ""      // remove
                        onClicked: Services.Prefs.workspaceCount = Math.max(2, Services.Prefs.workspaceCount - 1)
                    }
                    UI.Label {
                        Layout.preferredWidth: 22
                        horizontalAlignment: Text.AlignHCenter
                        text: Services.Prefs.workspaceCount
                        color: Services.Colors.ghost
                        font.pixelSize: Services.Sizes.fsInput
                        font.bold: true
                    }
                    UI.StepBtn {
                        glyph: ""      // add
                        onClicked: Services.Prefs.workspaceCount = Math.min(10, Services.Prefs.workspaceCount + 1)
                    }
                }
                UI.FieldRow {
                    visible: root.shown === "workspaces"
                    label: Services.I18n.t("settings.layout.wsHideEmpty")
                    UI.Toggle {
                        checked: Services.Prefs.workspaceHideEmpty
                        onToggled: Services.Prefs.workspaceHideEmpty = !Services.Prefs.workspaceHideEmpty
                    }
                }
                UI.FieldRow {
                    visible: root.shown === "workspaces"
                    label: Services.I18n.t("settings.layout.wsTicks")
                    UI.Toggle {
                        checked: Services.Prefs.workspaceTicks
                        onToggled: Services.Prefs.workspaceTicks = !Services.Prefs.workspaceTicks
                    }
                }
            }
        }
    }
}
