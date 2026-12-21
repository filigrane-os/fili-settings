// Firewall: Douane on or off and its mode, side by side as cards. Reads `fili-firewall-engine status --json`; a change
// runs `fili-firewall-engine on|off` or `mode light|medium|strict`. The rules of each program and the refused connections
// stay in Douane (fili-firewall), opened from here.
import QtQuick
import Fili.Settings
import Fili.UI

Column {
    id: pane
    property var host
    readonly property var v: host ? host.valuesOf("firewall") : null
    readonly property bool busy: host ? host.busy : true
    readonly property var status: v && v.status ? v.status : null
    readonly property bool on: status !== null && status.loaded === true && status.off !== true
    width: parent ? parent.width : 0
    spacing: FiliTheme.space5

    readonly property var modes: [
        { id: "light", label: Fili.tr("Light mode"), text: Fili.tr("Never asks; only your rules refuse.") },
        { id: "medium", label: Fili.tr("Medium mode"), text: Fili.tr("Announces the first connection of each program.") },
        { id: "strict", label: Fili.tr("Strict mode"), text: Fili.tr("Refuses a program without a rule, then asks.") }
    ]

    PaneSection {
        title: Fili.tr("Douane")
        PaneRow {
            label: pane.v !== null && !pane.v.installed ? Fili.tr("Douane is not installed.")
                 : pane.on ? Fili.tr("Douane is on") : Fili.tr("Douane is off")
            note: pane.status === null ? ""
                : pane.on ? Fili.tr("Each program reaches only what its rules allow (%1 rules).").replace("%1", pane.status.rules)
                : Fili.tr("Every program can reach the network.")
            active: pane.status !== null
            Row {
                spacing: FiliTheme.space3
                FiliButton {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: pane.v !== null && pane.v.app === true
                    label: Fili.tr("Open Douane…")
                    enabledState: !pane.busy
                    onClicked: pane.host.set("set-firewall", "open")
                }
                FiliSwitch {
                    anchors.verticalCenter: parent.verticalCenter
                    label: Fili.tr("Douane")
                    checked: pane.on
                    switchable: pane.status !== null && !pane.busy
                    onToggled: pane.host.set("set-firewall", pane.on ? "off" : "on")
                }
            }
        }
    }

    PaneSection {
        visible: pane.status !== null
        title: Fili.tr("Mode")
        opacity: pane.on ? 1 : 0.4
        ChoiceCards {
            choices: pane.modes
            current: pane.status ? pane.status.mode : ""
            enabledState: !pane.busy && pane.on
            onPicked: id => pane.host.set("set-firewall-mode", id)
        }
    }
}
