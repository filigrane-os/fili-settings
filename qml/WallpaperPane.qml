// Wallpaper: the images of ~/.local/share/wallpapers (those of the distribution) and ~/Pictures/Wallpapers (your own).
// A choice runs `wallpaper IMAGE` (detached: it stays running as swaybg); the image chosen is kept in
// ~/.local/state/wallpaper for the next session.
import QtQuick
import Fili.Settings
import Fili.UI

Column {
    id: pane
    property var host
    readonly property var v: host ? host.valuesOf("wallpaper") : null
    readonly property bool busy: host ? host.busy : true
    readonly property string current: v ? v.current : ""
    width: parent ? parent.width : 0
    spacing: FiliTheme.space5

    component Note: Text {
        width: parent.width
        wrapMode: Text.Wrap
        font.family: FiliTheme.font
        font.pixelSize: FiliTheme.sizeSmall
        color: FiliTheme.textSecondary
    }
    // The images of one folder as thumbnails, as many columns as the width holds
    component Images: Flow {
        id: flow
        property var images: []
        readonly property int columns: Math.max(2, Math.floor((width + spacing) / (140 + spacing)))
        readonly property real cell: (width - (columns - 1) * spacing) / columns
        width: parent.width
        spacing: FiliTheme.space3
        Repeater {
            model: flow.images
            Item {
                id: tile
                required property string modelData
                readonly property bool selected: modelData === pane.current
                readonly property string name: modelData.slice(modelData.lastIndexOf("/") + 1).replace(/\.[^.]*$/, "")
                width: flow.cell
                height: Math.round(width * 10 / 16)
                activeFocusOnTab: true
                Accessible.role: Accessible.RadioButton
                Accessible.name: name
                Accessible.checked: selected
                function choose() { if (!pane.busy && !selected) pane.host.set("set-wallpaper", modelData); }
                Keys.onReturnPressed: choose()
                Keys.onSpacePressed: choose()
                Rectangle {
                    anchors.fill: parent
                    radius: FiliTheme.radiusControl
                    color: FiliTheme.surfaceActive
                    clip: true
                    Image {
                        anchors { fill: parent; margins: 2 }
                        source: "file://" + tile.modelData
                        sourceSize.width: 280
                        asynchronous: true
                        fillMode: Image.PreserveAspectCrop
                    }
                }
                Rectangle {
                    anchors.fill: parent
                    radius: FiliTheme.radiusControl
                    color: "transparent"
                    border.width: tile.selected ? 2 : FiliTheme.borderWidth
                    border.color: tile.selected ? FiliTheme.accentColor : area.containsMouse ? FiliTheme.text : FiliTheme.border
                }
                FocusRing { gap: 2 }
                MouseArea {
                    id: area
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: tile.choose()
                    onContainsMouseChanged: pane.host.hint(tile, containsMouse ? tile.name : "")
                }
            }
        }
    }

    PaneSection {
        title: Fili.tr("Filigrane")
        Images { images: pane.v ? pane.v.images : [] }
        Note {
            visible: pane.v !== null && pane.v.images.length === 0
            text: Fili.tr("No image in %1.").replace("%1", "~/.local/share/wallpapers")
        }
    }
    PaneSection {
        title: Fili.tr("Your Images")
        Images { images: pane.v ? pane.v.own : [] }
        Note { text: Fili.tr("Put your own images (PNG, JPEG, WebP, AVIF) in the folder %1: they appear here.").replace("%1", "~/Pictures/Wallpapers") }
        FiliButton {
            objectName: "wallpaper-folder"
            label: Fili.tr("Open Folder")
            onClicked: pane.host.openFolder("wallpapers")
        }
    }
}
