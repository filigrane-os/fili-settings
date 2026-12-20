// A group of rows in a pane: a small capitals title, then the rows. The children of the section go under the title.
import QtQuick
import Fili.Settings
import Fili.UI

Column {
    id: section
    property string title
    width: parent ? parent.width : 0
    spacing: FiliTheme.space2
    Text {
        width: section.width
        visible: section.title !== ""
        elide: Text.ElideRight
        text: section.title.toUpperCase()
        font.family: FiliTheme.font
        font.pixelSize: FiliTheme.sizeLabel
        font.weight: FiliTheme.weightAccent
        font.letterSpacing: 1.4
        color: FiliTheme.muted
    }
}
