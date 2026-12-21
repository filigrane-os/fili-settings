// A command of the distribution that a pane reads through is not installed (bootstrap not run since it came, a partial
// install). Says which one and how to get it, never what it would have read: a missing fili-sound is not "PipeWire is
// not running". `blocking`: the pane has nothing to show without it, so this note stands in its place.
import QtQuick
import Fili.Settings
import Fili.UI

Rectangle {
    id: note
    property var programs: []
    property bool blocking: false
    signal retry()
    height: content.height + 2 * FiliTheme.space3
    radius: FiliTheme.radiusControl
    color: FiliTheme.surface
    border.width: FiliTheme.borderWidth
    border.color: FiliTheme.border
    Accessible.role: Accessible.AlertMessage
    Accessible.name: title.text

    Column {
        id: content
        x: FiliTheme.space3
        y: FiliTheme.space3
        width: note.width - 2 * FiliTheme.space3 - again.width - FiliTheme.space3
        spacing: FiliTheme.space1
        Text {
            id: title
            width: parent.width
            wrapMode: Text.Wrap
            text: (note.programs.length > 1 ? Fili.tr("%1 are not installed.") : Fili.tr("%1 is not installed."))
                .replace("%1", note.programs.join(", "))
            font.family: FiliTheme.font
            font.pixelSize: FiliTheme.size
            font.weight: FiliTheme.weightAccent
            color: FiliTheme.text
        }
        Text {
            width: parent.width
            wrapMode: Text.Wrap
            text: (note.blocking ? Fili.tr("This pane reads and changes its settings through it.")
                                 : Fili.tr("Some settings of this pane cannot be shown without it."))
                + " " + Fili.tr("Run ./bootstrap.sh in the FILIGRANE folder (or update FILIGRANE), then try again.")
            font.family: FiliTheme.font
            font.pixelSize: FiliTheme.sizeSmall
            color: FiliTheme.textSecondary
        }
    }
    FiliButton {
        id: again
        anchors { right: parent.right; rightMargin: FiliTheme.space3; verticalCenter: parent.verticalCenter }
        label: Fili.tr("Try Again")
        onClicked: note.retry()
    }
}
