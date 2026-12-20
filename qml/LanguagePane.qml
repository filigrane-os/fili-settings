// Language: the language of Filigrane and of its applications. Reads `fili-lang list`; a choice runs `fili-lang set CODE`.
// Applications already open keep their language until they are opened again.
import QtQuick
import Fili.Settings
import Fili.UI

Column {
    id: pane
    property var host
    readonly property var v: host ? host.valuesOf("language") : null
    readonly property bool busy: host ? host.busy : true
    readonly property var languages: v && v.languages ? v.languages : []
    width: parent ? parent.width : 0
    spacing: FiliTheme.space5

    PaneSection {
        title: Fili.tr("Language")
        Text {
            width: parent.width
            wrapMode: Text.Wrap
            text: Fili.tr("The language of the desktop and of the applications. Those already open change when they are opened again.")
            font.family: FiliTheme.font
            font.pixelSize: FiliTheme.sizeSmall
            color: FiliTheme.textSecondary
        }
        Repeater {
            model: pane.languages
            Column {
                id: language
                required property var modelData
                width: parent.width
                spacing: FiliTheme.space1
                FiliRadioButton {
                    label: language.modelData.name
                    checked: language.modelData.current
                    enabledState: !pane.busy && language.modelData.available
                    onClicked: pane.host.set("set-language", language.modelData.code)
                }
                Text {
                    visible: !language.modelData.available
                    width: parent.width
                    leftPadding: 16 + FiliTheme.space2
                    wrapMode: Text.Wrap
                    text: Fili.tr("Not installed on this computer (%1).").replace("%1", language.modelData.locale)
                    font.family: FiliTheme.font
                    font.pixelSize: FiliTheme.sizeSmall
                    color: FiliTheme.textSecondary
                }
            }
        }
        Text {
            width: parent.width
            visible: pane.v !== null && pane.languages.length === 0
            wrapMode: Text.Wrap
            text: Fili.tr("The languages could not be read (fili-lang list).")
            font.family: FiliTheme.font
            font.pixelSize: FiliTheme.sizeSmall
            color: FiliTheme.danger
        }
    }
    PaneSection {
        PaneRow {
            label: Fili.tr("Follow the language of the system")
            note: Fili.tr("The language set for the whole computer, when there is one.")
            FiliButton {
                label: Fili.tr("Use System Language")
                enabledState: !pane.busy && pane.v !== null
                onClicked: pane.host.set("set-language", "system")
            }
        }
    }
}
