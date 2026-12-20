// Appearance: the theme, light or dark, the accent colour and the parts of the windows. Reads `fili-theme list --json`,
// `get`, `accent`, `header|footer|attention`; each change runs `fili-theme use|dark|light|accent|header…` (src/commands.rs).
import QtQuick
import Fili.Settings
import Fili.UI

Column {
    id: pane
    property var host
    readonly property var v: host ? host.valuesOf("appearance") : null
    readonly property bool busy: host ? host.busy : true
    readonly property var themes: v && v.themes ? v.themes : []
    width: parent ? parent.width : 0
    spacing: FiliTheme.space5

    function accentLabel(name) {
        return name === "default" ? Fili.tr("Theme colour") : name.charAt(0).toUpperCase() + name.slice(1);
    }

    PaneSection {
        title: Fili.tr("Theme")
        Repeater {
            model: pane.themes
            Item {
                id: theme
                required property var modelData
                readonly property var colours: pane.v && pane.v.mode === "light" && modelData.light ? modelData.light : modelData.dark
                width: parent.width
                height: Math.max(swatch.height, names.implicitHeight) + FiliTheme.space2
                Accessible.role: Accessible.RadioButton
                Accessible.name: modelData.name
                Accessible.checked: modelData.current
                Rectangle {
                    anchors { fill: parent; leftMargin: -FiliTheme.space2; rightMargin: -FiliTheme.space2 }
                    radius: FiliTheme.radiusControl
                    color: theme.modelData.current ? FiliTheme.selection : area.containsMouse ? FiliTheme.hoverFill : "transparent"
                }
                Rectangle {
                    id: swatch
                    anchors.verticalCenter: parent.verticalCenter
                    width: 44
                    height: 30
                    radius: FiliTheme.radiusControl
                    color: theme.colours ? theme.colours.background : FiliTheme.surface
                    border.width: FiliTheme.borderWidth
                    border.color: FiliTheme.divider
                    Rectangle {
                        anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 5 }
                        height: 8
                        radius: 2
                        color: theme.colours ? theme.colours.surface : FiliTheme.surface
                    }
                    Rectangle {
                        x: 6; y: 6; width: 8; height: 8; radius: 4
                        color: theme.colours ? theme.colours.accent : FiliTheme.accentColor
                    }
                    Rectangle {
                        x: 18; y: 8; width: 18; height: 3; radius: 1
                        color: theme.colours ? theme.colours.text : FiliTheme.text
                    }
                }
                Column {
                    id: names
                    anchors { left: swatch.right; leftMargin: FiliTheme.space3; right: parent.right; verticalCenter: parent.verticalCenter }
                    Text {
                        width: parent.width
                        elide: Text.ElideRight
                        text: theme.modelData.name
                        font.family: FiliTheme.font
                        font.pixelSize: FiliTheme.size
                        font.weight: theme.modelData.current ? FiliTheme.weightAccent : Font.Normal
                        color: FiliTheme.text
                    }
                    Text {
                        width: parent.width
                        visible: text !== ""
                        wrapMode: Text.Wrap
                        text: theme.modelData.description || ""
                        font.family: FiliTheme.font
                        font.pixelSize: FiliTheme.sizeSmall
                        color: FiliTheme.textSecondary
                    }
                }
                MouseArea {
                    id: area
                    anchors.fill: parent
                    hoverEnabled: true
                    enabled: !pane.busy && !theme.modelData.current
                    onClicked: pane.host.set("set-theme", theme.modelData.id)
                }
            }
        }
        Text {
            width: parent.width
            visible: pane.v !== null && pane.themes.length === 0
            wrapMode: Text.Wrap
            text: Fili.tr("The themes could not be read (fili-theme list).")
            font.family: FiliTheme.font
            font.pixelSize: FiliTheme.sizeSmall
            color: FiliTheme.danger
        }
    }

    PaneSection {
        title: Fili.tr("Look")
        PaneRow {
            label: Fili.tr("Appearance")
            Row {
                spacing: FiliTheme.space4
                FiliRadioButton {
                    label: Fili.tr("Light")
                    checked: pane.v !== null && pane.v.mode === "light"
                    enabledState: !pane.busy
                    onClicked: pane.host.set("set-mode", "light")
                }
                FiliRadioButton {
                    label: Fili.tr("Dark")
                    checked: pane.v !== null && pane.v.mode === "dark"
                    enabledState: !pane.busy
                    onClicked: pane.host.set("set-mode", "dark")
                }
            }
        }
        PaneRow {
            label: Fili.tr("Accent colour")
            note: Fili.tr("Choosing another theme brings back its own colour.")
            FiliSelect {
                width: 170
                model: (pane.v && pane.v.accents ? pane.v.accents : ["default"]).map(a => ({ label: pane.accentLabel(a), value: a }))
                current: pane.v && pane.v.accent ? pane.v.accent : "default"
                enabledState: !pane.busy && pane.v !== null && pane.v.accents !== null
                onPicked: value => pane.host.set("set-accent", value)
            }
        }
    }

    PaneSection {
        title: Fili.tr("Windows")
        Repeater {
            model: [
                { part: "header", label: Fili.tr("Show the toolbar of the windows"), note: "" },
                { part: "footer", label: Fili.tr("Show the status bar of the windows"), note: Fili.tr("Hidden, it still shows when an application has something to say.") },
                { part: "attention", label: Fili.tr("Colour a window that needs you"), note: Fili.tr("Its toolbar and status bar take the accent colour.") }
            ]
            PaneRow {
                id: partRow
                required property var modelData
                readonly property bool on: pane.v !== null && pane.v[modelData.part] !== "off"
                label: modelData.label
                note: modelData.note
                active: !pane.busy && pane.v !== null && pane.v[modelData.part] !== null
                FiliSwitch {
                    label: partRow.label
                    checked: partRow.on
                    switchable: partRow.active
                    onToggled: pane.host.set("set-window-part", partRow.modelData.part + " " + (partRow.on ? "off" : "on"))
                }
            }
        }
    }
}
