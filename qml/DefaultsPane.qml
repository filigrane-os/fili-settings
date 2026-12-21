// Default applications: the application that opens each kind of file or link, and the editors of "Edit with". Reads
// `fili-defaults list`, `candidates KIND`, `editors` and `apps`; a change runs `fili-defaults set KIND APP`,
// `editor-add APP` or `editor-rm APP`. A command of your own and "Other…" stay in the Settings of the shell.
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
}
