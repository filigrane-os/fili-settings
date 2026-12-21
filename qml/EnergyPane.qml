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
        // The modes side by side, one card each with its sentence
        ChoiceCards {
            choices: pane.profile && pane.profile.available ? pane.modes.filter(m => pane.profile.profiles.indexOf(m.id) >= 0) : []
            current: pane.profile ? pane.profile.profile : ""
            enabledState: !pane.busy
            onPicked: id => pane.host.set("set-power-mode", id)
        }
        Text {
            width: parent.width
            // A profile that could not be read (fili-power-profile missing: the window says so above) is not "no modes"
            visible: pane.profile !== null && !pane.profile.available
            wrapMode: Text.Wrap
            text: Fili.tr("This computer offers no power modes.")
            font.family: FiliTheme.font
            font.pixelSize: FiliTheme.sizeSmall
            color: FiliTheme.textSecondary
        }
    }

    // The delays in a table: a line per action, a column per source (the battery one only on a computer that has one)
    PaneSection {
        id: idle
        readonly property bool battery: pane.v !== null && pane.v.battery === true
        readonly property var sources: battery
            ? [{ source: "ac", key: "ac", title: Fili.tr("On Power Adapter") }, { source: "battery", key: "on_battery", title: Fili.tr("On Battery") }]
            : [{ source: "ac", key: "ac", title: "" }]
        readonly property real labelWidth: Math.round(width * 0.42)
        readonly property real cellWidth: (width - labelWidth - (sources.length - 1) * FiliTheme.space2) / sources.length
        title: Fili.tr("When Not in Use")
        function change(source, field, seconds) {
            const t = Object.assign({}, pane.v[source.key]);
            t[field] = seconds;
            pane.host.set("set-idle", [source.source, t.lock, t.screen_off, t.sleep].join(" "));
        }
        Row {
            visible: idle.battery
            x: idle.labelWidth
            spacing: FiliTheme.space2
            Repeater {
                model: idle.sources
                Text {
                    required property var modelData
                    width: idle.cellWidth
                    elide: Text.ElideRight
                    text: modelData.title
                    font.family: FiliTheme.font
                    font.pixelSize: FiliTheme.sizeSmall
                    color: FiliTheme.textSecondary
                }
            }
        }
        Repeater {
            model: [
                { field: "lock", label: Fili.tr("Lock the screen after") },
                { field: "screen_off", label: Fili.tr("Turn the screen off after") },
                { field: "sleep", label: Fili.tr("Put the computer to sleep after") }
            ]
            Row {
                id: delay
                required property var modelData
                width: idle.width
                spacing: FiliTheme.space2
                Text {
                    width: idle.labelWidth - FiliTheme.space2
                    anchors.verticalCenter: parent.verticalCenter
                    elide: Text.ElideRight
                    text: delay.modelData.label
                    font.family: FiliTheme.font
                    font.pixelSize: FiliTheme.size
                    color: FiliTheme.text
                }
                Repeater {
                    model: idle.sources
                    FiliSelect {
                        id: pick
                        required property var modelData
                        readonly property var times: pane.v ? pane.v[modelData.key] : null
                        width: idle.cellWidth
                        model: pane.delays(times ? times[delay.modelData.field] : undefined)
                        current: times ? times[delay.modelData.field] : null
                        placeholder: "—"
                        enabledState: !pane.busy && times !== null
                        Accessible.name: delay.modelData.label + (modelData.title ? " (" + modelData.title + ")" : "")
                        onPicked: value => idle.change(pick.modelData, delay.modelData.field, value)
                    }
                }
            }
        }
    }
}
