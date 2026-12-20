// The first view: every pane as an icon with its name, by category, like the System Preferences of Mac OS X. The search
// of the header dims the panes that do not match; Return opens the first one that does.
import QtQuick
import Fili.Settings
import Fili.UI

Flickable {
    id: grid
    // [{ id, label, icon, category, keywords }]
    required property var entries
    required property var categories
    property string query: ""
    signal opened(string pane)
    readonly property real cell: 104
    readonly property int perRow: Math.max(1, Math.floor((width - 2 * FiliTheme.margin) / cell))
    contentWidth: width
    contentHeight: body.height + 2 * FiliTheme.space5
    clip: true
    boundsBehavior: Flickable.StopAtBounds

    function matches(p) {
        const q = query.trim().toLowerCase();
        return q === "" || (p.label + " " + p.keywords).toLowerCase().indexOf(q) >= 0;
    }
    function first() { const m = entries.filter(p => matches(p)); return m.length > 0 ? m[0].id : ""; }

    Column {
        id: body
        y: FiliTheme.space5
        x: FiliTheme.margin
        width: grid.width - 2 * FiliTheme.margin
        spacing: FiliTheme.space4
        Repeater {
            model: grid.categories
            Column {
                id: category
                required property var modelData
                required property int index
                readonly property var members: grid.entries.filter(p => p.category === modelData.id)
                visible: members.length > 0
                width: body.width
                spacing: FiliTheme.space2
                Rectangle { visible: category.index > 0; width: parent.width; height: FiliTheme.borderWidth; color: FiliTheme.divider }
                Text {
                    width: parent.width
                    elide: Text.ElideRight
                    text: category.modelData.label.toUpperCase()
                    font.family: FiliTheme.font
                    font.pixelSize: FiliTheme.sizeLabel
                    font.weight: FiliTheme.weightAccent
                    font.letterSpacing: 1.4
                    color: FiliTheme.muted
                }
                Grid {
                    columns: grid.perRow
                    Repeater {
                        model: category.members
                        Item {
                            id: tile
                            required property var modelData
                            readonly property bool lit: grid.matches(modelData)
                            width: grid.cell
                            height: 88
                            opacity: lit ? 1 : 0.25
                            Accessible.role: Accessible.Button
                            Accessible.name: modelData.label
                            Rectangle {
                                anchors { fill: parent; margins: FiliTheme.space1 }
                                radius: FiliTheme.radiusControl
                                color: area.pressed ? FiliTheme.selection : area.containsMouse ? FiliTheme.hoverFill : "transparent"
                            }
                            FiliIcon {
                                id: icon
                                anchors { horizontalCenter: parent.horizontalCenter; top: parent.top; topMargin: FiliTheme.space3 }
                                name: tile.modelData.icon
                                size: 32
                                color: tile.modelData.later ? FiliTheme.muted : FiliTheme.accentColor
                            }
                            Text {
                                anchors { top: icon.bottom; topMargin: FiliTheme.space2; left: parent.left; right: parent.right; leftMargin: FiliTheme.space1; rightMargin: FiliTheme.space1 }
                                horizontalAlignment: Text.AlignHCenter
                                wrapMode: Text.Wrap
                                maximumLineCount: 2
                                elide: Text.ElideRight
                                text: tile.modelData.label
                                font.family: FiliTheme.font
                                font.pixelSize: FiliTheme.sizeSmall
                                color: FiliTheme.text
                            }
                            MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; onClicked: grid.opened(tile.modelData.id) }
                        }
                    }
                }
            }
        }
    }
    KineticScroll {}
}
