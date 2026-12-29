// Displays: the screens side by side, each with its resolution and its scale, and whether this layout is kept for the next
// time these screens are plugged. Reads `niri msg -j outputs` and `display-save status`; a change of scale runs `niri msg
// output NAME scale X` (at once), `display-save` keeps the layout. Resolution, rotation, position and turning a screen off
// stay in the displays panel of the bar, which takes a change back after 15 seconds unless it is confirmed. The brightness
// of the built-in screen (`brightnessctl`) and the night light (`bar-toggle night get|off|auto|on`) are in their own section.
// Identify runs `fili-shell identify`, Side by Side `display-save reset`; the saved layouts are listed, and one written by
// display-save can be moved to the trash (`display-save remove FILE`, after asking).
import QtQuick
import Fili.Settings
import Fili.UI

Column {
    id: pane
    property var host
    readonly property var v: host ? host.valuesOf("displays") : null
    readonly property var profiles: v && v.profiles ? v.profiles : []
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
        title: Fili.tr("Brightness and Night Light")
        visible: pane.v !== null
        PaneRow {
            label: Fili.tr("Brightness")
            visible: pane.v !== null && pane.v.brightness !== null && pane.v.brightness !== undefined
            PercentSlider {
                percent: pane.v && pane.v.brightness ? pane.v.brightness : 0
                min: 1
                enabledState: !pane.busy
                changing: pane.host ? pane.host.changing : false
                accessibleName: Fili.tr("Brightness")
                onChosen: p => pane.host.set("set-brightness", String(p))
            }
        }
        PaneRow {
            id: nightRow
            label: Fili.tr("Night light")
            readonly property bool known: pane.v !== null && pane.v.night !== null && pane.v.night !== "old"
            note: pane.v && pane.v.night === "old" ? Fili.tr("This version of FILIGRANE cannot tell its state: update FILIGRANE (./bootstrap.sh).")
                                                   : Fili.tr("A warmer tint in the evening: by the sun, or all the time.")
            active: !pane.busy && known
            FiliSelect {
                width: 220
                model: [{ label: Fili.tr("Off"), value: "off" }, { label: Fili.tr("From sunset to sunrise"), value: "auto" }, { label: Fili.tr("Always on"), value: "on" }]
                current: pane.v && pane.v.night ? pane.v.night : "off"
                enabledState: !pane.busy && nightRow.known
                onPicked: value => { if (value !== current) pane.host.set("set-night-light", value); }
            }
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
        PaneRow {
            label: Fili.tr("Which screen is which")
            note: Fili.tr("Identify shows each screen's name on it; Side by Side lines them up from the left, the built-in one first.")
            Row {
                spacing: FiliTheme.space2
                FiliButton {
                    objectName: "display-identify"
                    anchors.verticalCenter: parent.verticalCenter
                    label: Fili.tr("Identify")
                    enabledState: !pane.busy
                    onClicked: pane.host.set("set-display", "identify")
                }
                FiliButton {
                    objectName: "display-reset"
                    anchors.verticalCenter: parent.verticalCenter
                    label: Fili.tr("Side by Side")
                    enabledState: !pane.busy
                    onClicked: pane.host.set("set-display", "reset")
                }
            }
        }
    }

    PaneSection {
        title: Fili.tr("Saved Layouts")
        visible: pane.profiles.length > 0
        Repeater {
            model: pane.profiles
            PaneRow {
                id: profile
                required property var modelData
                // The screens of a profile, each named once with how many there are ("Samsung S24H85x × 3")
                readonly property string screensText: {
                    const n = {};
                    for (const sc of modelData.screens || [])
                        n[sc] = (n[sc] || 0) + 1;
                    return Object.keys(n).map(k => n[k] > 1 ? k + " × " + n[k] : k).join(", ");
                }
                label: screensText || modelData.file
                note: modelData.manual ? Fili.tr("Written by hand (%1): edit that file to change it.").replace("%1", modelData.file)
                    : modelData.current ? Fili.tr("These screens, now.") : ""
                FiliButton {
                    visible: !profile.modelData.manual
                    label: Fili.tr("Remove…")
                    enabledState: !pane.busy
                    onClicked: pane.host.confirmAsk(Fili.tr("Remove this saved layout?"),
                                                    Fili.tr("The next time these screens are plugged in, they are placed as niri places them. The file goes to the trash."),
                                                    Fili.tr("Remove"), "set-display", "remove " + profile.modelData.file)
                }
            }
        }
    }
}
