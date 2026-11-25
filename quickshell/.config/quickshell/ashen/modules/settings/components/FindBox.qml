import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import "root:/services" as Services
import "root:/modules/widgets" as Widgets
import "root:/modules/ui" as UI

// A search field in the Settings search box's dress, whose finds unfold inside
// the same box, under a hairline. The caller puts the finds in as children and
// says when there are any to show (open).
Rectangle {
    id: box
    property alias text: field.text
    property string placeholder: ""
    // A lookup is out: the clear cross turns into a spinner.
    property bool busy: false
    property bool open: false
    default property alias finds: list.data
    signal accepted()
    signal cleared()

    function focusField() { field.focusItem.forceActiveFocus() }
    function clear() { field.clear() }

    Layout.fillWidth: true
    implicitHeight: 38 + box.shownH
    property real shownH: box.open ? list.implicitHeight + 8 : 0
    Behavior on shownH { UI.Anim { speed: Services.Sizes.msPanel } }
    radius: Services.Sizes.innerR
    color: Services.Colors.fillInset
    border.width: 1
    border.color: field.focused ? Services.Colors.ghost : Services.Colors.fillLine
    Behavior on border.color { UI.ColorAnim { speed: Services.Sizes.msMicro } }
    clip: true

    // The field is the shared one, without its own plate: this box is the plate.
    UI.SearchField {
        id: field
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        height: 38
        bare: true
        placeholder: box.placeholder
        busy: box.busy
        onAccepted: box.accepted()
        onCleared: box.cleared()
    }

    Rectangle {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: field.bottom
        anchors.leftMargin: 6
        anchors.rightMargin: 6
        height: 1
        color: Services.Colors.fillLine
        opacity: list.opacity
    }
    Column {
        id: list
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: field.bottom
        anchors.topMargin: 3
        anchors.leftMargin: 6
        anchors.rightMargin: 6
        spacing: 2
        opacity: box.open ? 1 : 0
        Behavior on opacity { UI.Anim { speed: Services.Sizes.msMicro } }
    }
}
