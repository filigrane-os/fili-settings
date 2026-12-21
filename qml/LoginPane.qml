// Login items: the programs started with the session. Reads `fili-login list --json`; a change runs
// `fili-login add NAME COMMAND`, `edit ID NAME COMMAND`, `remove ID` or `enable|disable ID`. A program turned off is kept
// and starts again once turned back on.
import QtQuick
import Fili.Settings
import Fili.UI

Column {
    id: pane
    property var host
    readonly property var v: host ? host.valuesOf("login") : null
    readonly property bool busy: host ? host.busy : true
    readonly property var items: Array.isArray(v) ? v : []
    // The item being edited ("" for none), "+" for a new one
    property string editing: ""
    width: parent ? parent.width : 0
    spacing: FiliTheme.space5

    readonly property var plain: /^[^"\\\t\n]+$/
    component Note: Text {
        width: parent.width
        wrapMode: Text.Wrap
        font.family: FiliTheme.font
        font.pixelSize: FiliTheme.sizeSmall
        color: FiliTheme.textSecondary
    }
    // A name and a command, saved or not
    component Editor: Column {
        id: editor
        property string itemId
        property string name
        property string command
        width: parent.width
        spacing: FiliTheme.space2
        readonly property bool valid: pane.plain.test(nameField.text.trim()) && pane.plain.test(commandField.text.trim())
        function save() {
            if (!valid || pane.busy)
                return;
            if (itemId === "+")
                pane.host.set("set-login-add", nameField.text.trim() + "\t" + commandField.text.trim());
            else
                pane.host.set("set-login-edit", itemId + "\t" + nameField.text.trim() + "\t" + commandField.text.trim());
            pane.editing = "";
        }
        FiliTextField { id: nameField; width: parent.width; text: editor.name; placeholder: Fili.tr("Name"); tabNext: commandField; onAccepted: editor.save() }
        FiliTextField { id: commandField; width: parent.width; text: editor.command; placeholder: Fili.tr("Command, as typed in a terminal"); onAccepted: editor.save() }
        Row {
            anchors.right: parent.right
            spacing: FiliTheme.space2
            FiliButton { label: Fili.tr("Cancel"); onClicked: pane.editing = "" }
            FiliButton { label: editor.itemId === "+" ? Fili.tr("Add") : Fili.tr("Save"); primary: true; enabledState: editor.valid && !pane.busy; onClicked: editor.save() }
        }
        Component.onCompleted: nameField.focusField()
    }

    Note {
        visible: pane.v !== null && !Array.isArray(pane.v)
        text: Fili.tr("fili-login does not answer: the login items cannot be set from here.")
        color: FiliTheme.warning
    }
    PaneSection {
        title: Fili.tr("Started at Login")
        Note { text: Fili.tr("Programs started with the session, in the background. A program turned off is kept for later.") }
        Repeater {
            model: pane.items
            Column {
                id: item
                required property var modelData
                width: parent.width
                spacing: FiliTheme.space2
                PaneRow {
                    visible: pane.editing !== item.modelData.id
                    label: item.modelData.name
                    note: item.modelData.command
                    active: item.modelData.enabled
                    Row {
                        spacing: FiliTheme.space2
                        FiliButton { anchors.verticalCenter: parent.verticalCenter; label: Fili.tr("Edit"); enabledState: !pane.busy; onClicked: pane.editing = item.modelData.id }
                        FiliButton { anchors.verticalCenter: parent.verticalCenter; label: Fili.tr("Remove"); enabledState: !pane.busy; onClicked: pane.host.set("set-login-remove", item.modelData.id) }
                        FiliSwitch {
                            anchors.verticalCenter: parent.verticalCenter
                            label: item.modelData.name
                            checked: item.modelData.enabled
                            switchable: !pane.busy
                            onToggled: pane.host.set("set-login-item", item.modelData.id + (item.modelData.enabled ? " off" : " on"))
                        }
                    }
                }
                Loader {
                    width: parent.width
                    active: pane.editing === item.modelData.id
                    sourceComponent: Editor { itemId: item.modelData.id; name: item.modelData.name; command: item.modelData.command }
                }
            }
        }
        Note {
            visible: Array.isArray(pane.v) && pane.items.length === 0 && pane.editing !== "+"
            text: Fili.tr("No login item")
            color: FiliTheme.muted
        }
        Loader {
            width: parent.width
            active: pane.editing === "+"
            sourceComponent: Editor { itemId: "+" }
        }
        FiliButton {
            visible: pane.editing !== "+"
            label: Fili.tr("Add a Program…")
            enabledState: !pane.busy && Array.isArray(pane.v)
            onClicked: pane.editing = "+"
        }
    }
}
