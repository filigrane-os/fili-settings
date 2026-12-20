// Storage & Sync: a place kept for the synchronisation of files and settings with a cloud (docs/plan-fili-sync.md of the
// distribution). Nothing is set here yet.
import QtQuick
import Fili.Settings
import Fili.UI

Column {
    id: pane
    property var host
    width: parent ? parent.width : 0
    spacing: FiliTheme.space3
    PaneSection {
        title: Fili.tr("Storage & Sync")
        Text {
            width: parent.width
            wrapMode: Text.Wrap
            text: Fili.tr("Keeping files and settings in step with your other computers and a cloud storage will be set here.")
            font.family: FiliTheme.font
            font.pixelSize: FiliTheme.size
            color: FiliTheme.text
        }
        Text {
            width: parent.width
            wrapMode: Text.Wrap
            text: Fili.tr("Not available yet.")
            font.family: FiliTheme.font
            font.pixelSize: FiliTheme.sizeSmall
            color: FiliTheme.textSecondary
        }
    }
}
