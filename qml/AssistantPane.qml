// Assistant: the agent that answers Lia (Mod+Shift+Y), its model and the options of each agent. Reads
// `fili-assistant status`; a change runs `fili-assistant set agent|model|agent-model VALUE` or `set args AGENT OPTIONS`.
// Installing an agent and signing in open a terminal: they stay in Lia (fili-ai). Filigrane works without any agent.
import QtQuick
import Fili.Settings
import Fili.UI

Column {
    id: pane
    property var host
    readonly property var v: host ? host.valuesOf("assistant") : null
    readonly property bool busy: host ? host.busy : true
    readonly property bool ready: v !== null && v.agents !== undefined
    readonly property var agents: ready ? v.agents : []
    readonly property string agent: ready ? v.agent : ""
    width: parent ? parent.width : 0
    spacing: FiliTheme.space5

    readonly property var modelChoices: {
        const first = { label: Fili.tr("Default of the agent"), value: "default" };
        if (agent === "claude")
            return [first, { label: "Sonnet", value: "sonnet" }, { label: "Opus", value: "opus" }, { label: "Haiku", value: "haiku" }];
        if (agent === "ollama")
            return [first].concat((ready ? v.models : []).map(m => ({ label: m, value: m })));
        return [first];
    }
    readonly property var quickChoices: [{ label: Fili.tr("Same as the model"), value: "default" }, { label: "Sonnet", value: "sonnet" }, { label: "Opus", value: "opus" }, { label: "Haiku", value: "haiku" }]
    readonly property var plainOptions: /^[A-Za-z0-9 ._:\/=~,@+-]*$/
    function stateOf(a) {
        if (a.id === "none")
            return "";
        if (!a.installed)
            return Fili.tr("Not installed");
        return a.id === "ollama" ? Fili.tr("Installed · runs on this computer") : a.signed_in ? Fili.tr("Installed · signed in") : Fili.tr("Installed · not signed in");
    }

    component Note: Text {
        width: parent.width
        wrapMode: Text.Wrap
        font.family: FiliTheme.font
        font.pixelSize: FiliTheme.sizeSmall
        color: FiliTheme.textSecondary
    }

    Note {
        visible: pane.v !== null && !pane.ready
        text: Fili.tr("fili-assistant does not answer: the assistant cannot be set from here.")
        color: FiliTheme.warning
    }
    PaneSection {
        title: Fili.tr("Default Agent")
        visible: pane.ready
        Note { text: Fili.tr("It answers Lia and the “Ask Lia…” of the applications. Install an agent and sign in from Lia.") }
        Repeater {
            model: pane.agents
            // The radio on the left, cut before the state of the agent on the right
            Item {
                id: row
                required property var modelData
                width: parent.width
                height: radio.implicitHeight
                FiliRadioButton {
                    id: radio
                    width: Math.min(implicitWidth, row.width - stateText.implicitWidth - FiliTheme.space3)
                    clip: true
                    label: row.modelData.id === "none" ? Fili.tr("No assistant") : row.modelData.desc
                    checked: row.modelData.id === pane.agent
                    enabledState: !pane.busy && (row.modelData.installed || row.modelData.id === "ollama")
                    onClicked: if (!checked) pane.host.set("set-assistant-agent", row.modelData.id)
                }
                Text {
                    id: stateText
                    anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                    text: pane.stateOf(row.modelData)
                    font.family: FiliTheme.font
                    font.pixelSize: FiliTheme.sizeSmall
                    color: row.modelData.installed ? FiliTheme.textSecondary : FiliTheme.muted
                }
            }
        }
    }
    PaneSection {
        title: Fili.tr("Model")
        visible: pane.ready && pane.agent !== "none"
        PaneRow {
            label: Fili.tr("Model")
            FiliSelect {
                width: 200
                model: pane.modelChoices
                current: pane.ready && pane.v.model !== "" ? pane.v.model : "default"
                enabledState: !pane.busy && pane.modelChoices.length > 1
                onPicked: value => pane.host.set("set-assistant-model", value)
            }
        }
        PaneRow {
            visible: pane.agent === "claude"
            label: Fili.tr("Quick requests")
            note: Fili.tr("The short questions asked from an application: a lighter model answers faster.")
            FiliSelect {
                width: 200
                model: pane.quickChoices
                current: pane.ready && pane.v.agent_model !== "" ? pane.v.agent_model : "default"
                enabledState: !pane.busy
                onPicked: value => pane.host.set("set-assistant-quick-model", value)
            }
        }
        Note {
            visible: pane.agent === "ollama" && pane.ready && pane.v.models.length === 0
            text: Fili.tr("No local model yet: run `ollama pull gpt-oss:20b` in a terminal (about 16 GB of memory).")
        }
    }
    PaneSection {
        title: Fili.tr("Options of Each Agent")
        visible: pane.ready
        Note { text: Fili.tr("Added to the command of the agent. Only plain options: letters, digits, spaces and . _ : / = ~ , @ + -") }
        Repeater {
            model: pane.agents.filter(a => a.id !== "none" && a.installed)
            PaneRow {
                id: opt
                required property var modelData
                label: modelData.desc
                note: pane.stateOf(modelData)
                Row {
                    spacing: FiliTheme.space2
                    FiliTextField {
                        id: field
                        width: 220
                        text: opt.modelData.args
                        placeholder: Fili.tr("Defaults of the agent")
                        error: !pane.plainOptions.test(text)
                        enabledState: !pane.busy
                        onAccepted: save.clicked()
                    }
                    FiliButton {
                        anchors.verticalCenter: parent.verticalCenter
                        id: save
                        label: Fili.tr("Apply")
                        enabledState: !pane.busy && field.text.trim() !== opt.modelData.args && pane.plainOptions.test(field.text)
                        onClicked: if (enabledState) pane.host.set("set-assistant-options", opt.modelData.id + " " + field.text.trim())
                    }
                }
            }
        }
    }
}
