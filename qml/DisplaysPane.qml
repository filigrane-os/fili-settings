// Displays: the screens side by side, each with its resolution and its scale, and whether this layout is kept for the next
// time these screens are plugged. Reads `niri msg -j outputs` and `display-save status`; a change of scale runs `niri msg
// output NAME scale X` (at once), `display-save` keeps the layout. Resolution, rotation, position and turning a screen off
// stay in the displays panel of the bar, which takes a change back after 15 seconds unless it is confirmed.
import QtQuick
import Fili.Settings
import Fili.UI

Column {
    id: pane
    property var host
    readonly property var v: host ? host.valuesOf("displays") : null
    readonly property bool busy: host ? host.busy : true
    readonly property var screens: v && v.screens ? v.screens : []
    width: parent ? parent.width : 0
    spacing: FiliTheme.space5

    function scales(current) {
        const list = [1, 1.25, 1.5, 1.75, 2, 2.5, 3];
        if (current && list.indexOf(current) < 0)
            list.push(current);
        list.sort((a, b) => a - b);
        return list.map(s => ({ value: s, label: Math.round(s * 100) + " %" }));
    }
    function size(s) {
        if (!s.on)
            return Fili.tr("Off");
        const looks = s.width && s.scale ? Fili.tr("looks like %1 × %2").replace("%1", Math.round(s.width / s.scale)).replace("%2", Math.round(s.height / s.scale)) : "";
        return s.width + " × " + s.height + (s.refresh ? " · " + s.refresh + " Hz" : "") + (looks ? " · " + looks : "");
    }

    PaneSection {
        title: Fili.tr("Screens")
        Flow {
            width: parent.width
            spacing: FiliTheme.space2
            Repeater {
                model: pane.screens
                Rectangle {
                    id: screen
                    required property var modelData
                    width: pane.screens.length > 1 ? (pane.width - FiliTheme.space2) / 2 : pane.width
                    height: content.implicitHeight + 2 * FiliTheme.space3
                    radius: FiliTheme.radiusControl
                    color: FiliTheme.surface
                    border.width: FiliTheme.borderWidth
                    border.color: FiliTheme.border
                    Column {
                        id: content
                        x: FiliTheme.space3
                        y: FiliTheme.space3
                        width: screen.width - 2 * FiliTheme.space3
                        spacing: FiliTheme.space2
                        Row {
                            width: parent.width
                            spacing: FiliTheme.space2
                            FiliIcon {
                                id: glyph
                                anchors.verticalCenter: parent.verticalCenter
                                name: "monitor"
                                color: FiliTheme.textSecondary
                                size: 20
                            }
                            Column {
                                width: parent.width - glyph.width - FiliTheme.space2
                                Text {
                                    width: parent.width
                                    elide: Text.ElideRight
                                    text: [screen.modelData.make, screen.modelData.model].filter(x => x).join(" ") + " (" + screen.modelData.name + ")"
                                    font.family: FiliTheme.font
                                    font.pixelSize: FiliTheme.size
                                    color: FiliTheme.text
                                }
                                Text {
                                    width: parent.width
                                    elide: Text.ElideRight
                                    text: pane.size(screen.modelData)
                                    font.family: FiliTheme.font
                                    font.pixelSize: FiliTheme.sizeSmall
                                    color: FiliTheme.textSecondary
                                }
                            }
                        }
                        PaneRow {
                            label: Fili.tr("Scale")
                            active: screen.modelData.on
                            FiliSelect {
                                width: 110
                                model: pane.scales(screen.modelData.scale)
                                current: screen.modelData.scale
                                enabledState: !pane.busy && screen.modelData.on
                                Accessible.name: Fili.tr("Scale of %1").replace("%1", screen.modelData.name)
                                onPicked: value => pane.host.set("set-display-scale", screen.modelData.name + " " + value)
                            }
                        }
                    }
                }
            }
        }
        Text {
            width: parent.width
            visible: pane.v !== null && pane.screens.length === 0
            wrapMode: Text.Wrap
            text: Fili.tr("niri does not answer: the screens cannot be read.")
            font.family: FiliTheme.font
            font.pixelSize: FiliTheme.sizeSmall
            color: FiliTheme.textSecondary
        }
    }

    PaneSection {
        title: Fili.tr("Layout")
        visible: pane.screens.length > 0
        PaneRow {
            id: kept
            readonly property string saved: pane.v && pane.v.saved ? pane.v.saved : ""
            label: saved === "saved" ? Fili.tr("This layout is kept for these screens.")
                 : saved === "manual" ? Fili.tr("A profile written by hand places these screens.")
                 : saved === "changed" ? Fili.tr("The layout changed since it was kept.")
                 : Fili.tr("This layout is not kept yet.")
            note: Fili.tr("Resolution, rotation and position are in the displays panel of the bar.")
            Row {
                spacing: FiliTheme.space2
                FiliButton {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: kept.saved === "changed" || kept.saved === "unsaved"
                    label: Fili.tr("Keep")
                    primary: true
                    enabledState: !pane.busy
                    onClicked: pane.host.set("set-display", "save")
                }
                FiliButton {
                    anchors.verticalCenter: parent.verticalCenter
                    label: Fili.tr("Arrange…")
                    enabledState: !pane.busy
                    onClicked: pane.host.set("set-display", "arrange")
                }
            }
        }
    }
}
