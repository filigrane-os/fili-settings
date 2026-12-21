// Notifications: do not disturb, the full-screen rule, the sounds and each application. Reads
// `fili-shell notification settings`; a change runs `fili-shell notification set KEY VALUE [APP]`. The shell keeps them,
// so they need the shell running.
import QtQuick
import Fili.Settings
import Fili.UI

Column {
    id: pane
    property var host
    readonly property var v: host ? host.valuesOf("notifications") : null
    readonly property bool busy: host ? host.busy : true
    readonly property bool ready: v !== null && v.apps !== undefined
    readonly property var sounds: ready ? v.sounds : []
    width: parent ? parent.width : 0
    spacing: FiliTheme.space5

    component Note: Text {
        width: parent.width
        wrapMode: Text.Wrap
        font.family: FiliTheme.font
        font.pixelSize: FiliTheme.sizeSmall
        color: FiliTheme.textSecondary
    }
    component Toggle: PaneRow {
        id: toggle
        property string setting
        property bool on: false
        active: pane.ready
        FiliSwitch {
            label: toggle.label
            checked: toggle.on
            switchable: !pane.busy && pane.ready
            onToggled: pane.host.set(toggle.setting, toggle.on ? "off" : "on")
        }
    }
    // The applications of one group: a sound and a switch each
    component Apps: Column {
        id: apps
        property string group
        readonly property var list: pane.ready ? pane.v.apps.filter(a => a.group === group) : []
        width: parent.width
        spacing: FiliTheme.space2
        Repeater {
            model: apps.list
            PaneRow {
                id: app
                required property var modelData
                label: modelData.title || modelData.name
                active: modelData.enabled
                Row {
                    spacing: FiliTheme.space3
                    FiliSelect {
                        width: 150
                        anchors.verticalCenter: parent.verticalCenter
                        model: [{ label: Fili.tr("Default"), value: "default" }, { label: Fili.tr("No sound"), value: "none" }].concat(pane.sounds)
                        current: app.modelData.sound || "default"
                        enabledState: !pane.busy && app.modelData.enabled
                        onPicked: value => pane.host.set("set-app-sound", value + "\t" + app.modelData.name)
                    }
                    FiliSwitch {
                        anchors.verticalCenter: parent.verticalCenter
                        label: app.label
                        checked: app.modelData.enabled
                        switchable: !pane.busy && !app.modelData.locked
                        onToggled: pane.host.set("set-app-notify", (app.modelData.enabled ? "off " : "on ") + app.modelData.name)
                    }
                }
            }
        }
    }

    Note {
        visible: pane.v !== null && !pane.ready
        text: Fili.tr("The shell does not answer: the notifications can be set once it runs.")
        color: FiliTheme.warning
    }
    PaneSection {
        title: Fili.tr("General")
        Toggle { label: Fili.tr("Do not disturb"); note: Fili.tr("No banner and no sound; notifications still go to the list."); setting: "set-dnd"; on: pane.ready && pane.v.dnd }
        Toggle { label: Fili.tr("Silent in full screen"); setting: "set-notify-fullscreen"; on: pane.ready && pane.v.fullscreen }
        Toggle { label: Fili.tr("Alert sound"); setting: "set-notify-sound"; on: pane.ready && pane.v.sound }
        Toggle { label: Fili.tr("Charger sound"); setting: "set-plug-sound"; on: pane.ready && pane.v.plug }
        PaneRow {
            label: Fili.tr("Default sound")
            active: pane.ready && pane.v.sound
            FiliSelect {
                width: 150
                model: pane.sounds
                current: pane.ready ? pane.v.default_sound : ""
                enabledState: !pane.busy && pane.ready && pane.v.sound
                onPicked: value => pane.host.set("set-default-sound", value)
            }
        }
        PaneRow {
            label: Fili.tr("Your own sounds")
            note: Fili.tr("Sounds (WAV, OGG, FLAC, MP3, Opus) put in %1 join the list.").replace("%1", "~/.config/filigrane/sounds")
            FiliButton {
                objectName: "sounds-folder"
                label: Fili.tr("Open Folder")
                onClicked: pane.host.openFolder("sounds")
            }
        }
    }
    PaneSection {
        title: Fili.tr("Applications")
        visible: pane.ready
        Note { text: Fili.tr("An application turned off shows no notification and plays no sound.") }
        Apps { group: "apps" }
    }
    PaneSection {
        title: Fili.tr("System")
        visible: pane.ready
        Apps { group: "system" }
    }
}
