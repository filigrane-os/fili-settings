// One setting: its label on the left (wrapping, never under the control), the control on the right, an optional note
// under the label. The control is the child of the row.
import QtQuick
import Fili.Settings
import Fili.UI

Item {
    id: row
    property string label
    property string note
    property bool active: true
    default property alias control: slot.data
    width: parent ? parent.width : 0
    height: Math.max(texts.implicitHeight, slot.childrenRect.height) + FiliTheme.space1
    Column {
        id: texts
        anchors { left: parent.left; right: slot.left; rightMargin: FiliTheme.space3; verticalCenter: parent.verticalCenter }
        opacity: row.active ? 1 : 0.4
        Text {
            width: parent.width
            wrapMode: Text.Wrap
            text: row.label
            font.family: FiliTheme.font
            font.pixelSize: FiliTheme.size
            color: FiliTheme.text
        }
        Text {
            width: parent.width
            visible: row.note !== ""
            wrapMode: Text.Wrap
            text: row.note
            font.family: FiliTheme.font
            font.pixelSize: FiliTheme.sizeSmall
            color: FiliTheme.textSecondary
        }
    }
    Item {
        id: slot
        anchors { right: parent.right; verticalCenter: parent.verticalCenter }
        width: childrenRect.width
        height: childrenRect.height
    }
}
