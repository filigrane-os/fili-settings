// Updates: the update channel and the automatic updates of Arrivage (fili-update). Reads `fili-update channel get --json`
// and `auto status --json`; a change runs `fili-update channel set` or `fili-update auto …`. The system asks for the
// administrator password for a channel and for turning automatic updates on. Installing updates stays in Arrivage.
import QtQuick
import Fili.Settings
import Fili.UI

Column {
    id: pane
    property var host
    readonly property var v: host ? host.valuesOf("updates") : null
    readonly property bool busy: host ? host.busy : true
    readonly property var channel: v ? v.channel : null
    readonly property var auto: v ? v.auto : null
    readonly property bool autoOn: auto !== null && auto.on
    width: parent ? parent.width : 0
    spacing: FiliTheme.space5

    readonly property var channels: [
        { id: "stable", label: Fili.tr("Stable"), text: Fili.tr("Released versions, tested first on the other channels. Recommended.") },
        { id: "test", label: Fili.tr("Test"), text: Fili.tr("The next versions, a few days before stable, to try them and report problems.") },
        { id: "dev", label: Fili.tr("Development"), text: Fili.tr("Every change as soon as it is made. Things can break.") }
    ]
    component Note: Text {
        width: parent.width
        wrapMode: Text.Wrap
        font.family: FiliTheme.font
        font.pixelSize: FiliTheme.sizeSmall
        color: FiliTheme.textSecondary
    }

    Note {
        visible: pane.v !== null && !pane.v.installed
        text: Fili.tr("Arrivage (fili-update) is not installed: the updates cannot be set from here.")
        color: FiliTheme.warning
    }

    PaneSection {
        visible: pane.v === null || pane.v.installed
        title: Fili.tr("Update Channel")
        Note { text: Fili.tr("Which versions of Filigrane this computer receives. Changing it asks for an administrator password.") }
        Repeater {
            model: pane.channels
            Column {
                id: choice
                required property var modelData
                width: parent.width
                spacing: FiliTheme.space1
                FiliRadioButton {
                    label: choice.modelData.label
                    checked: pane.channel !== null && pane.channel.channel === choice.modelData.id
                    enabledState: !pane.busy && pane.channel !== null
                    onClicked: pane.host.set("set-update-channel", choice.modelData.id)
                }
                Note { leftPadding: 16 + FiliTheme.space2; text: choice.modelData.text }
            }
        }
        Note {
            visible: pane.channel !== null && pane.channel.mismatch !== null
            text: pane.channel !== null && pane.channel.mismatch !== null ? pane.channel.mismatch : ""
            color: FiliTheme.warning
        }
    }

    PaneSection {
        visible: pane.v === null || pane.v.installed
        title: Fili.tr("Automatic Updates")
        PaneRow {
            id: autoRow
            label: Fili.tr("Install updates automatically")
            note: Fili.tr("Turning this on asks for an administrator password once. The computer never restarts by itself.")
            active: pane.auto !== null
            FiliSwitch {
                label: autoRow.label
                checked: pane.autoOn
                switchable: !pane.busy && pane.auto !== null
                onToggled: pane.host.set("set-auto-update", pane.autoOn ? "off" : "on")
            }
        }
        PaneRow {
            label: Fili.tr("Frequency")
            active: pane.autoOn
            FiliSelect {
                width: 150
                model: [{ label: Fili.tr("Every day"), value: "daily" }, { label: Fili.tr("Every week"), value: "weekly" }]
                current: pane.auto !== null ? pane.auto.frequency : "daily"
                enabledState: !pane.busy && pane.autoOn
                onPicked: value => pane.host.set("set-auto-update-option", "frequency " + value)
            }
        }
        Repeater {
            model: [
                { key: "idle", label: Fili.tr("Only while the computer is not in use") },
                { key: "on_battery", label: Fili.tr("Also on battery") },
                { key: "notify", label: Fili.tr("Notify me of what was installed") }
            ]
            PaneRow {
                id: option
                required property var modelData
                readonly property bool on: pane.auto !== null && pane.auto[modelData.key] === true
                label: modelData.label
                active: pane.autoOn
                FiliSwitch {
                    label: option.label
                    checked: option.on
                    switchable: !pane.busy && pane.autoOn
                    onToggled: pane.host.set("set-auto-update-option", option.modelData.key + " " + (option.on ? "false" : "true"))
                }
            }
        }
    }
}
