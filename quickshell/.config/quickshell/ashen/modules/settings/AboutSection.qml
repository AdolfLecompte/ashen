import Quickshell
import Quickshell.Io
import QtQuick
import QtQuick.Layouts
import "root:/services" as Services
import "root:/modules/widgets" as Widgets
import "root:/modules/settings/components"
import "root:/modules/ui" as UI

// TabPage, like every other tab: on its own this was a bare ColumnLayout with
// no Flickable, so it was the one section in Settings that could not be
// scrolled and anything past the fold was simply unreachable.
Section {
    id: tab

    // The specs live in services/Machine.qml now: the desktop's Machine widget
    // asks the same questions, and two copies of eight processes is two copies
    // of the same answer.
    readonly property string osName: Services.Machine.osName
    readonly property string kernel: Services.Machine.kernel
    readonly property string hostname: Services.Machine.hostname
    readonly property string uptime: Services.Machine.uptime
    readonly property string product: Services.Machine.product
    readonly property string board: Services.Machine.board
    readonly property string cpuInfo: Services.Machine.cpuInfo
    readonly property string gpuInfo: Services.Machine.gpuInfo
    readonly property string memInfo: Services.Machine.memInfo
    readonly property string diskInfo: Services.Machine.diskInfo
    readonly property string pkgInfo: Services.Machine.pkgInfo
    readonly property string monitorInfo: Services.Machine.monitorInfo
    property bool copied: false

    // Uptime moves; the rest are settled by the time the tab is open.
    Component.onCompleted: Services.Machine.watch(true)
    Component.onDestruction: Services.Machine.watch(false)

    Process { id: copyProc; running: false }
    function copyInfo() {
        let info = "OS: " + tab.osName + "\\n" +
            "Kernel: " + tab.kernel + "\\n" +
            "Host: " + tab.hostname + "\\n" +
            "Product: " + tab.product + "\\n" +
            "Board: " + tab.board + "\\n" +
            "Uptime: " + tab.uptime + "\\n" +
            "CPU: " + tab.cpuInfo + "\\n" +
            "GPU: " + tab.gpuInfo + "\\n" +
            "Memory: " + tab.memInfo + "\\n" +
            "Disk: " + tab.diskInfo + "\\n" +
            "Packages: " + tab.pkgInfo + "\\n" +
            "Monitor: " + tab.monitorInfo
        copyProc.command = ["sh", "-c", "printf %s \"$1\" | wl-copy", "sh", info]
        copyProc.running = true
        tab.copied = true
        copiedTimer.restart()
    }
    Timer { id: copiedTimer; interval: 1500; onTriggered: tab.copied = false }

    RowLayout {
        Layout.fillWidth: true
        Text {
            textFormat: Text.PlainText
            visible: false   // the drawer header carries the section name
            text: Services.I18n.t("settings.tab.about")
            color: Services.Colors.snow
            font.pixelSize: Services.Sizes.fsPanelTitle
            font.bold: true
            font.family: Services.Sizes.font
            Layout.fillWidth: true
        }
        Rectangle {
            width: copyRow.implicitWidth + 18
            height: 32
            radius: Services.Sizes.innerR
            color: tab.copied ? Services.Colors.ghost : Services.Colors.fillLine
            gradient: Services.Prefs.useGradients && (tab.copied) ? Services.Colors.accentGradient : null
            Behavior on color { UI.ColorAnim { speed: Services.Sizes.msMicro } }
            RowLayout {
                id: copyRow
                anchors.centerIn: parent
                spacing: 6
                Text {
                    textFormat: Text.PlainText
                    text: tab.copied ? "" : ""
                    font.family: "Material Symbols Rounded"
                    font.pixelSize: 14
                    color: tab.copied ? Services.Colors.accentText : Services.Colors.ghost
                }
                Text {
                    textFormat: Text.PlainText
                    text: tab.copied ? Services.I18n.t("settings.about.copied") : Services.I18n.t("settings.about.copy")
                    color: tab.copied ? Services.Colors.accentText : Services.Colors.snow
                    font.pixelSize: Services.Sizes.fsBody
                    font.family: Services.Sizes.font
                }
            }
            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: tab.copyInfo()
            }
        }
    }


    // ── This build ───────────────────────────────────────────────────────
    // The mark on the left, and on the right what this build IS: its version,
    // its line, its address. Under them, three plates, one per thing you can do
    // about it.
    UI.Card {
        RowLayout {
            Layout.fillWidth: true
            spacing: 20

            // No title: the mark IS the name. Same rows the terminal and the
            // installer draw, at 12px because the smoke ramp is dithering and
            // larger it separates into dots.
            Widgets.AshenMark {
                pixelSize: 12
                Layout.alignment: Qt.AlignVCenter
            }

            Item { Layout.fillWidth: true }

            ColumnLayout {
                Layout.alignment: Qt.AlignVCenter
                spacing: 4

                UI.Label {
                    Layout.alignment: Qt.AlignRight
                    text: Services.Release.version === "" ? "\u2014" : Services.Release.version
                    color: Services.Colors.ghost
                    font.pixelSize: Services.Sizes.fsHero
                    font.bold: true
                }
                UI.Label {
                    Layout.alignment: Qt.AlignRight
                    Layout.maximumWidth: 260
                    horizontalAlignment: Text.AlignRight
                    wrapMode: Text.WordWrap
                    text: Services.I18n.t("app.tagline")
                    color: Services.Colors.ash
                    font.pixelSize: Services.Sizes.fsMeta
                }

                // The repo is part of what this build IS. The words only
                // brighten: growing them works for a short label, but a
                // 30-character address grew past the 12 px its box leaves on
                // each side and the letters were cut at the edges.
                Rectangle {
                    Layout.topMargin: 8
                    Layout.alignment: Qt.AlignRight
                    implicitWidth: repoRow.implicitWidth + 24
                    implicitHeight: 36
                    radius: Services.Sizes.innerR
                    color: Services.Colors.plate

                    RowLayout {
                        id: repoRow
                        anchors.centerIn: parent
                        spacing: 8
                        UI.Label {
                            text: "\ue157"
                            font.family: "Material Symbols Rounded"
                            font.pixelSize: 15
                            color: linkHover.containsMouse ? Services.Colors.snow : Services.Colors.ghost
                            Behavior on color { UI.ColorAnim {} }
                        }
                        UI.Label {
                            text: "github.com/AdolfLecompte/ashen"
                            color: linkHover.containsMouse ? Services.Colors.snow : Services.Colors.surfaceText
                            Behavior on color { UI.ColorAnim {} }
                        }
                        UI.Label {
                            text: "\ue89e"
                            font.family: "Material Symbols Rounded"
                            font.pixelSize: 13
                            color: Services.Colors.mist
                        }
                    }
                    MouseArea {
                        id: linkHover
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        hoverEnabled: true
                        onClicked: Quickshell.execDetached(["sh", "-c", "xdg-open https://github.com/AdolfLecompte/ashen"])
                    }
                }
            }
        }

        // A door, not a room: the notes screen already exists and reads the
        // CHANGELOG the repo ships.
        UI.PlateAction {
            glyph: "\ue8b2"
            title: Services.I18n.t("settings.about.whatsNew")
            subtitle: Services.Voice.pick("about.notes")
            UI.ActionBtn {
                label: Services.I18n.t("settings.about.read")
                onGo: {
                    Services.Panels.introMode = "notes"
                    Services.Panels.introVisible = true
                }
            }
        }

        // The state IS the report: there is nowhere else on this row to say the
        // network was away or that this build is ahead of the newest tag, which
        // a checkout often is. It comes from the phrase bank -- a remark, not a
        // label -- except when there is a version to name, which is information
        // and cannot be a joke.
        UI.PlateAction {
            glyph: "\ue8d7"
            title: Services.I18n.t("settings.about.updates")
            subtitle: Services.Release.checkState === "available"
                      ? Services.Release.statusLine + " \u2014 " + Services.Release.latest
                      : Services.Release.statusLine
            subtitleColor: Services.Release.checkState === "available" ? Services.Colors.ghost
                         : Services.Release.checkState === "failed" ? Services.Colors.error_
                         : Services.Colors.ash
            // Always "Update", never "Check": nobody opens this row wanting to
            // know, they open it wanting the newer one. Looking is the first
            // half of updating, so the button does that half first and the line
            // reports what it found.
            UI.ActionBtn {
                label: Services.I18n.t("settings.about.update")
                accent: Services.Release.checkState === "available"
                onGo: {
                    if (Services.Release.checkState !== "available") { Services.Release.check(); return }
                    // Running the installer again IS the update. The terminal is
                    // whichever one Settings was told to open, never a name.
                    Quickshell.execDetached(["sh", "-c", Services.Release.updateCmd])
                }
            }
        }

        // Whether the shell may look for a newer release by itself.
        UI.PlateAction {
            glyph: "\ue7f4"
            title: Services.I18n.t("settings.about.notify")
            UI.Toggle {
                checked: Services.Prefs.updateNotify
                onToggled: Services.Prefs.updateNotify = !Services.Prefs.updateNotify
            }
        }
    }

    // A box, not a rule: the panel says where one thing ends by
    // starting the next one, the way every other tab does.
    UI.Card {
        glyph: "\ue30a"
        title: Services.I18n.t("settings.about.machine")
        ColumnLayout {
            Layout.topMargin: 6
            spacing: 5

            Repeater {
                model: [
                    { label: Services.I18n.t("settings.about.os"), value: tab.osName },
                    { label: Services.I18n.t("settings.about.kernel"), value: tab.kernel },
                    { label: Services.I18n.t("settings.about.host"), value: tab.hostname },
                    { label: Services.I18n.t("settings.about.product"), value: tab.product },
                    { label: Services.I18n.t("settings.about.board"), value: tab.board },
                    { label: Services.I18n.t("settings.about.uptime"), value: tab.uptime },
                    { label: Services.I18n.t("settings.about.cpu"), value: tab.cpuInfo },
                    { label: Services.I18n.t("settings.about.gpu"), value: tab.gpuInfo },
                    { label: Services.I18n.t("settings.about.memory"), value: tab.memInfo },
                    { label: Services.I18n.t("settings.about.disk"), value: tab.diskInfo },
                    { label: Services.I18n.t("settings.about.packages"), value: tab.pkgInfo },
                    { label: Services.I18n.t("settings.about.monitor"), value: tab.monitorInfo },
                ]
                delegate: RowLayout {
                    required property var modelData
                    Layout.fillWidth: true
                    spacing: 10
                    Text {
                        textFormat: Text.PlainText
                        text: modelData.label
                        color: Services.Colors.mist
                        font.pixelSize: Services.Sizes.fsBody
                        font.bold: true
                        font.family: Services.Sizes.font
                        Layout.preferredWidth: 96
                    }
                    Text {
                        textFormat: Text.PlainText
                        text: modelData.value
                        color: Services.Colors.snow
                        font.pixelSize: Services.Sizes.fsBody
                        font.family: Services.Sizes.font
                        elide: Text.ElideRight
                        Layout.fillWidth: true
                    }
                }
            }
        }
    }

}
