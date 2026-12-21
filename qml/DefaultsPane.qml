// Default applications: the application that opens each kind of file or link, and the editors of "Edit with". Reads
// `fili-defaults list`, `candidates KIND`, `editors` and `apps`; a change runs `fili-defaults set KIND APP`,
// `editor-add APP` or `editor-rm APP`. A program without a desktop entry is typed as a command (`fili-defaults add KIND
// COMMAND [NAME]`, `editor-add --command COMMAND [NAME]`), which creates its entry.
import QtQuick
import Fili.Settings
import Fili.UI

Column {
    id: pane
    property var host
    readonly property var v: host ? host.valuesOf("defaults") : null
    readonly property bool busy: host ? host.busy : true
    readonly property var kinds: v && v.kinds ? v.kinds : []
    readonly property var editors: v && v.editors ? v.editors : []
    readonly property var apps: v && v.apps ? v.apps : []
    width: parent ? parent.width : 0
    spacing: FiliTheme.space5

    component Note: Text {
        width: parent.width
        wrapMode: Text.Wrap
        font.family: FiliTheme.font
        font.pixelSize: FiliTheme.sizeSmall
        color: FiliTheme.textSecondary
    }

    Note {
        visible: pane.v !== null && pane.v.kinds === null
        text: Fili.tr("fili-defaults does not answer: the default applications cannot be set from here.")
        color: FiliTheme.warning
    }
    PaneSection {
        title: Fili.tr("Open With")
        Note { text: Fili.tr("The application that opens each kind of file or link, for every application that follows the system rules.") }
        Repeater {
            model: pane.kinds
            PaneRow {
                id: kind
                required property var modelData
                readonly property var choices: (modelData.candidates || []).map(c => ({ label: c.name, value: c.id }))
                label: modelData.name
                FiliSelect {
                    width: 220
                    // The application set may not be a candidate (a command of your own): shown by its name
                    model: kind.choices.some(c => c.value === kind.modelData.app) || kind.modelData.app === "" ? kind.choices
                         : kind.choices.concat([{ label: kind.modelData.app.replace(/\.desktop$/, ""), value: kind.modelData.app }])
                    current: kind.modelData.app
                    placeholder: Fili.tr("None")
                    enabledState: !pane.busy && kind.choices.length > 0
                    onPicked: value => pane.host.set("set-default-app", kind.modelData.id + " " + value)
                }
            }
        }
    }
    PaneSection {
        title: Fili.tr("Edit With")
        Note { text: Fili.tr("Your editors, in order. The file manager offers “Edit with” and starts the first one that handles the kind of file.") }
        Repeater {
            model: pane.editors
            PaneRow {
                id: editor
                required property var modelData
                label: modelData.name
                FiliButton {
                    label: Fili.tr("Remove")
                    enabledState: !pane.busy
                    onClicked: pane.host.set("set-editor-remove", editor.modelData.id)
                }
            }
        }
        Note {
            visible: pane.editors.length === 0
            text: Fili.tr("No editor yet")
            color: FiliTheme.muted
        }
        PaneRow {
            label: Fili.tr("Add an editor")
            FiliSelect {
                width: 220
                model: pane.apps.filter(a => !pane.editors.some(e => e.id === a.id)).map(a => ({ label: a.name, value: a.id }))
                current: null
                placeholder: Fili.tr("Choose an application")
                enabledState: !pane.busy && model.length > 0
                onPicked: value => pane.host.set("set-editor-add", value)
            }
        }
    }
    PaneSection {
        id: own
        title: Fili.tr("A Program of Your Own")
        // What the command is for: a kind of Open With, or an editor
        property string target: ""
        readonly property bool valid: command.text.trim() !== "" && !command.text.trim().startsWith("-") && target !== ""
                                      && !name.text.trim().startsWith("-")
        function add() {
            if (!valid || pane.busy)
                return;
            const n = name.text.trim();
            const why = target === "editor" ? pane.host.set("set-editor-command", command.text.trim() + (n ? "\t" + n : ""))
                                             : pane.host.set("set-default-command", target + "\t" + command.text.trim() + (n ? "\t" + n : ""));
            if (why === "") {
                command.text = "";
                name.text = "";
            }
        }
        Note { text: Fili.tr("A program that is not in the list of applications: type the command that starts it, it gets an entry of its own.") }
        PaneRow {
            label: Fili.tr("Command")
            FiliTextField { id: command; objectName: "own-command"; width: 220; placeholder: "hx"; enabledState: !pane.busy; tabNext: name; onAccepted: own.add() }
        }
        PaneRow {
            label: Fili.tr("Name")
            note: Fili.tr("Optional: the command when empty.")
            FiliTextField { id: name; objectName: "own-name"; width: 220; placeholder: "Helix"; enabledState: !pane.busy; onAccepted: own.add() }
        }
        PaneRow {
            label: Fili.tr("Use it for")
            Row {
                spacing: FiliTheme.space2
                FiliSelect {
                    objectName: "own-target"
                    width: 160
                    model: pane.kinds.map(k => ({ label: k.name, value: k.id })).concat([{ label: Fili.tr("Edit With"), value: "editor" }])
                    current: own.target
                    placeholder: Fili.tr("Choose")
                    enabledState: !pane.busy
                    onPicked: value => own.target = value
                }
                FiliButton {
                    objectName: "own-add"
                    anchors.verticalCenter: parent.verticalCenter
                    label: Fili.tr("Add")
                    enabledState: own.valid && !pane.busy
                    onClicked: own.add()
                }
            }
        }
    }
}
