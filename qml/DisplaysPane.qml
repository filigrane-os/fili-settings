// Displays: where the screens sit (DisplayMap: drag them, then Apply), and for the chosen one its resolution, refresh rate,
// scale, rotation, variable refresh rate and whether it is on. Reads `niri msg -j outputs` and `display-save status`; the
// changes run `fili-settings display` (src/screens.rs). A resolution, a rotation or a screen turned off goes back after 15
// seconds unless the dialog of the window confirms it (displayConfirm in Main.qml). `display-save` keeps the layout for the
// next time these screens are plugged. The brightness of the built-in screen (`brightnessctl`) and the night light
// (`bar-toggle night get|off|auto|on`) are in their own section. Identify runs `fili-shell identify`, Side by Side
// `display-save reset`; the saved layouts are listed, and one written by display-save can be moved to the trash
// (`display-save remove FILE`, after asking).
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
    readonly property var lit: screens.filter(s => s.on)
    property string chosen
    readonly property var screen: screens.find(s => s.name === chosen) || lit[0] || screens[0] || null
    readonly property bool on: screen !== null && screen.on
    readonly property var resolution: on && screen.modes ? screen.modes.find(m => m.width === screen.width && m.height === screen.height) || null : null
    function title(s) {
        return [s.make, s.model].filter(x => x && x !== "Unknown").join(" ") + " (" + s.name + ")";
    }
    // The same refresh rate at another resolution when it has it, else its fastest
    function setResolution(size) {
        const m = screen.modes.find(x => x.width + "x" + x.height === size);
        const rate = m.rates.find(r => r.hz === screen.refresh) || m.rates[0];
        if (rate.mode !== screen.mode)
            host.set("set-display-mode", screen.name + " " + rate.mode);
    }
    // A screen plugged, or turned on or off from elsewhere
    Connections {
        target: Qt.application
        function onScreensChanged() { reread.restart(); }
    }
    Timer {
        id: reread
        interval: 500
        onTriggered: if (pane.host) pane.host.runAction("refresh")
    }

    PaneSection {
        title: Fili.tr("Screens")
        DisplayMap {
            id: map
            objectName: "display-map"
            width: parent.width
            visible: pane.lit.length > 0
            screens: pane.lit
            selected: pane.screen ? pane.screen.name : ""
            enabledState: !pane.busy
            onPicked: name => pane.chosen = name
            onApplied: places => pane.host.set("set-display-layout", places)
        }
        Item {
            width: parent.width
            height: actions.height
            visible: pane.lit.length > 0
            Text {
                anchors { left: parent.left; right: actions.left; rightMargin: FiliTheme.space3; verticalCenter: parent.verticalCenter }
                visible: pane.lit.length > 1
                wrapMode: Text.Wrap
                text: map.dirty ? Fili.tr("The screens move once you apply.") : Fili.tr("Drag a screen to move it, or use Tab and the arrow keys.")
                font.family: FiliTheme.font
                font.pixelSize: FiliTheme.sizeSmall
                color: FiliTheme.textSecondary
            }
            Row {
                id: actions
                anchors.right: parent.right
                spacing: FiliTheme.space2
                FiliButton {
                    objectName: "display-identify"
                    label: Fili.tr("Identify")
                    enabledState: !pane.busy
                    onClicked: pane.host.set("set-display", "identify")
                }
                FiliButton {
                    objectName: "display-reset"
                    visible: pane.lit.length > 1
                    label: Fili.tr("Side by Side")
                    enabledState: !pane.busy
                    onClicked: pane.host.set("set-display", "reset")
                }
                FiliButton {
                    // Without a move there is still something to apply when a screen touches no other one
                    visible: Object.keys(map.staged).length > 0
                    label: Fili.tr("Cancel")
                    enabledState: !pane.busy
                    onClicked: map.staged = ({})
                }
                FiliButton {
                    objectName: "display-apply"
                    visible: map.dirty
                    label: Fili.tr("Apply")
                    primary: true
                    enabledState: !pane.busy
                    onClicked: map.apply()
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
        title: Fili.tr("Chosen Screen")
        visible: pane.screen !== null
        PaneRow {
            label: pane.screen ? pane.title(pane.screen) : ""
            visible: pane.screens.length < 2
        }
        PaneRow {
            label: Fili.tr("Screen")
            visible: pane.screens.length > 1
            FiliSelect {
                width: 320
                model: pane.screens.map(s => ({ label: s.on ? pane.title(s) : pane.title(s) + " · " + Fili.tr("Off"), value: s.name }))
                current: pane.screen ? pane.screen.name : ""
                onPicked: value => pane.chosen = value
            }
        }
        PaneRow {
            id: power
            label: Fili.tr("On")
            visible: pane.screens.length > 1
            note: pane.screen && pane.screen.undetected ? Fili.tr("Plugged in, but the graphics card has nothing free to drive it: turn another screen off first.") : ""
            FiliSwitch {
                objectName: "display-power"
                label: power.label
                checked: pane.on
                // The last screen that is on stays on
                switchable: !pane.busy && pane.screen !== null && (!pane.on || pane.lit.length > 1)
                onToggled: pane.host.set("set-display-power", pane.screen.name + (checked ? " off" : " on"))
            }
        }
        PaneRow {
            label: Fili.tr("Resolution")
            visible: pane.resolution !== null
            FiliSelect {
                objectName: "display-resolution"
                width: 160
                model: pane.on ? pane.screen.modes.map(m => ({ label: m.width + " × " + m.height, value: m.width + "x" + m.height })) : []
                current: pane.on ? pane.screen.width + "x" + pane.screen.height : ""
                enabledState: !pane.busy
                onPicked: value => pane.setResolution(value)
            }
        }
        PaneRow {
            label: Fili.tr("Refresh rate")
            visible: pane.resolution !== null
            FiliSelect {
                objectName: "display-rate"
                width: 160
                model: pane.resolution ? pane.resolution.rates.map(r => ({ label: r.hz + " Hz", value: r.mode })) : []
                current: pane.on ? pane.screen.mode : ""
                enabledState: !pane.busy
                onPicked: value => { if (value !== current) pane.host.set("set-display-mode", pane.screen.name + " " + value); }
            }
        }
        PaneRow {
            label: Fili.tr("Scale")
            visible: pane.on
            note: pane.on ? Fili.tr("looks like %1 × %2").replace("%1", pane.screen.area.w).replace("%2", pane.screen.area.h) : ""
            FiliSelect {
                width: 160
                model: pane.on ? pane.scales(pane.screen.scale) : []
                current: pane.on ? pane.screen.scale : null
                enabledState: !pane.busy
                Accessible.name: pane.screen ? Fili.tr("Scale of %1").replace("%1", pane.screen.name) : ""
                onPicked: value => pane.host.set("set-display-scale", pane.screen.name + " " + value)
            }
        }
        PaneRow {
            label: Fili.tr("Rotation")
            visible: pane.on
            FiliSelect {
                objectName: "display-rotation"
                width: 160
                // A mirrored rotation is only listed when the screen has it (set from niri)
                model: [{ label: Fili.tr("None"), value: "normal" }, { label: "90°", value: "90" }, { label: "180°", value: "180" }, { label: "270°", value: "270" }]
                    .concat(pane.on && pane.screen.transform.startsWith("flipped") ? [{ label: pane.screen.transform, value: pane.screen.transform }] : [])
                current: pane.on ? pane.screen.transform : ""
                enabledState: !pane.busy
                onPicked: value => { if (value !== current) pane.host.set("set-display-rotation", pane.screen.name + " " + value); }
            }
        }
        PaneRow {
            id: vrr
            label: Fili.tr("Variable refresh rate")
            visible: pane.on && typeof pane.screen.vrr === "boolean"
            FiliSwitch {
                label: vrr.label
                checked: pane.on && pane.screen.vrr === true
                switchable: !pane.busy
                onToggled: pane.host.set("set-display-vrr", pane.screen.name + (checked ? " off" : " on"))
            }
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
