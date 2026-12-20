// Energy: the power mode and when the screen locks, turns off and the computer sleeps, on the power adapter and on
// battery. Reads `fili-power-profile status` and `bar-toggle idle get ac|battery`; a change runs `fili-power-profile set`
// or `bar-toggle idle set SOURCE LOCK SCREEN_OFF SLEEP` (seconds, 0 = never), the same as the battery panel of the bar.
import QtQuick
import Fili.Settings
import Fili.UI

Column {
    id: pane
    property var host
    readonly property var v: host ? host.valuesOf("energy") : null
    readonly property bool busy: host ? host.busy : true
    readonly property var profile: v && v.profile ? v.profile : null
    width: parent ? parent.width : 0
    spacing: FiliTheme.space5

    readonly property var modes: [
        { id: "power-saver", label: Fili.tr("Power saver"), text: Fili.tr("Longer on battery, a little slower.") },
        { id: "balanced", label: Fili.tr("Balanced"), text: Fili.tr("Speed when it is needed, quiet otherwise.") },
        { id: "performance", label: Fili.tr("Performance"), text: Fili.tr("Always fast, warmer and louder.") }
    ]
    function minutes(n) { return n === 1 ? Fili.tr("1 minute") : Fili.tr("%1 minutes").replace("%1", n); }
    // The choices of a delay, with the current value when it is not one of them (set by hand in power.toml)
    function delays(current) {
        const list = [0, 60, 120, 300, 600, 900, 1800, 3600];
        if (current !== undefined && list.indexOf(current) < 0)
            list.push(current);
        list.sort((a, b) => a - b);
        return list.map(s => ({ value: s, label: s === 0 ? Fili.tr("Never") : s % 60 === 0 ? minutes(s / 60) : Fili.tr("%1 seconds").replace("%1", s) }));
    }

    PaneSection {
        title: Fili.tr("Power Mode")
        Repeater {
            model: pane.profile && pane.profile.available ? pane.modes.filter(m => pane.profile.profiles.indexOf(m.id) >= 0) : []
            Column {
                id: mode
                required property var modelData
                width: parent.width
                spacing: FiliTheme.space1
                FiliRadioButton {
                    label: mode.modelData.label
                    checked: pane.profile.profile === mode.modelData.id
                    enabledState: !pane.busy
                    onClicked: pane.host.set("set-power-mode", mode.modelData.id)
                }
                Text {
                    width: parent.width
                    leftPadding: 16 + FiliTheme.space2
                    wrapMode: Text.Wrap
                    text: mode.modelData.text
                    font.family: FiliTheme.font
                    font.pixelSize: FiliTheme.sizeSmall
                    color: FiliTheme.textSecondary
                }
            }
        }
        Text {
            width: parent.width
            visible: pane.v !== null && !(pane.profile && pane.profile.available)
            wrapMode: Text.Wrap
            text: Fili.tr("This computer offers no power modes.")
            font.family: FiliTheme.font
            font.pixelSize: FiliTheme.sizeSmall
            color: FiliTheme.textSecondary
        }
    }

    Repeater {
        model: [
            { source: "ac", key: "ac", title: Fili.tr("On Power Adapter") },
            { source: "battery", key: "on_battery", title: Fili.tr("On Battery") }
        ]
        PaneSection {
            id: idle
            required property var modelData
            readonly property var times: pane.v ? pane.v[modelData.key] : null
            visible: modelData.source === "ac" || (pane.v !== null && pane.v.battery)
            title: pane.v !== null && pane.v.battery ? modelData.title : Fili.tr("When Not in Use")
            function change(field, seconds) {
                const t = Object.assign({}, times);
                t[field] = seconds;
                pane.host.set("set-idle", [modelData.source, t.lock, t.screen_off, t.sleep].join(" "));
            }
            Repeater {
                model: [
                    { field: "lock", label: Fili.tr("Lock the screen after") },
                    { field: "screen_off", label: Fili.tr("Turn the screen off after") },
                    { field: "sleep", label: Fili.tr("Put the computer to sleep after") }
                ]
                PaneRow {
                    id: delay
                    required property var modelData
                    label: modelData.label
                    active: idle.times !== null
                    FiliSelect {
                        width: 150
                        model: pane.delays(idle.times ? idle.times[delay.modelData.field] : undefined)
                        current: idle.times ? idle.times[delay.modelData.field] : null
                        placeholder: "—"
                        enabledState: !pane.busy && idle.times !== null
                        onPicked: value => idle.change(delay.modelData.field, value)
                    }
                }
            }
        }
    }
}
