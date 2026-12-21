// Appearance: the theme, light or dark, the accent colour and the parts of the windows. Reads `fili-theme list --json`,
// `get`, `accent`, `header|footer|attention`, `fonts`, `icons`; each change runs `fili-theme use|dark|light|accent|header…` (src/commands.rs).
// The folder of the user's themes and theme.toml open in the file manager and the editor; removing the changes of
// theme.toml (`fili-theme reset`) asks first.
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

    readonly property string accent: v && v.accent ? v.accent : "default"
    readonly property var accentNames: ({ "default": Fili.tr("Theme colour"), or: Fili.tr("Gold"), argent: Fili.tr("Silver"), cuivre: Fili.tr("Copper"), bleu: Fili.tr("Blue"), jaune: Fili.tr("Yellow"), voile: Fili.tr("Veil"), ardoise: Fili.tr("Slate"), sauge: Fili.tr("Sage"), sable: Fili.tr("Sand"), cendre: Fili.tr("Ash"), brume: Fili.tr("Mist") })

    function accentLabel(name) {
        return accentNames[name] || name.charAt(0).toUpperCase() + name.slice(1);
    }

    PaneSection {
        title: Fili.tr("Theme")
        // A card per theme, a miniature window in its own colours, as many in a row as the width holds
        Flow {
            id: grid
            width: parent.width
            spacing: FiliTheme.space2
            readonly property int cols: Math.max(1, Math.floor((width + spacing) / (132 + spacing)))
            readonly property real cell: (width - (cols - 1) * spacing) / cols
            Repeater {
                model: pane.themes
                Rectangle {
                    id: card
                    required property var modelData
                    readonly property bool on: modelData.current === true
                    readonly property var sw: (pane.v && pane.v.mode === "light" && modelData.light ? modelData.light : modelData.dark) || ({})
                    width: grid.cell
                    height: preview.height + name.implicitHeight + 2 * FiliTheme.space2 + FiliTheme.space1
                    radius: FiliTheme.radiusControl
                    color: on ? FiliTheme.selection : area.containsMouse ? FiliTheme.hoverFill : "transparent"
                    border.width: on ? 2 : 0
                    border.color: FiliTheme.accentColor
                    activeFocusOnTab: true
                    Accessible.role: Accessible.RadioButton
                    Accessible.name: modelData.name
                    Accessible.description: modelData.description || ""
                    Accessible.checked: on
                    Keys.onReturnPressed: { FiliHost.keyboard(); card.pick(); }
                    Keys.onSpacePressed: { FiliHost.keyboard(); card.pick(); }
                    function pick() {
                        if (!pane.busy && !on)
                            pane.host.set("set-theme", modelData.id);
                    }
                    FocusRing { gap: 2 }
                    Rectangle {
                        id: preview
                        anchors { top: parent.top; left: parent.left; right: parent.right; margins: FiliTheme.space2 }
                        height: Math.round(width * 0.62)
                        radius: FiliTheme.radiusControl
                        color: card.sw.background || FiliTheme.background
                        border.width: FiliTheme.borderWidth
                        border.color: card.sw.border || FiliTheme.border
                        clip: true
                        Rectangle {
                            anchors { top: parent.top; bottom: parent.bottom; left: parent.left; margins: 1 }
                            width: parent.width * 0.3
                            radius: FiliTheme.radiusControl - 1
                            color: card.sw.surface || FiliTheme.surface
                        }
                        Column {
                            x: parent.width * 0.3 + FiliTheme.space2
                            y: FiliTheme.space2
                            width: parent.width * 0.7 - 2 * FiliTheme.space2
                            spacing: FiliTheme.space1
                            Rectangle { width: parent.width * 0.8; height: 4; radius: 2; color: card.sw.text || FiliTheme.text }
                            Rectangle { width: parent.width * 0.55; height: 4; radius: 2; color: card.sw.text || FiliTheme.text; opacity: 0.55 }
                            Rectangle { width: parent.width; height: 8; radius: 2; color: card.sw.text || FiliTheme.text; opacity: 0.12 }
                        }
                        Rectangle {
                            anchors { right: parent.right; bottom: parent.bottom; margins: FiliTheme.space2 }
                            width: parent.width * 0.26
                            height: 9
                            radius: 4
                            color: card.sw.accent || FiliTheme.accentColor
                        }
                    }
                    Text {
                        id: name
                        anchors { top: preview.bottom; topMargin: FiliTheme.space1; left: parent.left; right: parent.right; leftMargin: FiliTheme.space2; rightMargin: FiliTheme.space2 }
                        elide: Text.ElideRight
                        text: card.modelData.name
                        font.family: FiliTheme.font
                        font.pixelSize: FiliTheme.sizeSmall
                        font.weight: card.on ? FiliTheme.weightAccent : Font.Normal
                        color: card.on ? FiliTheme.text : FiliTheme.textSecondary
                    }
                    MouseArea {
                        id: area
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onContainsMouseChanged: pane.host.hint(card, containsMouse ? card.modelData.description || "" : "")
                        onClicked: card.pick()
                    }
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
        }        PaneRow {
            label: Fili.tr("Your own themes")
            note: Fili.tr("A folder with a theme.toml in it is a theme; fili-theme new NAME starts one from the theme in use.")
            FiliButton {
                objectName: "theme-folder"
                label: Fili.tr("Open Folder")
                onClicked: pane.host.openFolder("themes")
            }
        }
        PaneRow {
            label: Fili.tr("Your changes")
            note: Fili.tr("The colours and fonts you set in theme.toml, over those of the theme.")
            Row {
                spacing: FiliTheme.space2
                FiliButton {
                    objectName: "theme-edit"
                    label: Fili.tr("Edit…")
                    onClicked: pane.host.openFolder("theme-file")
                }
                FiliButton {
                    objectName: "theme-reset"
                    label: Fili.tr("Remove…")
                    enabledState: !pane.busy
                    onClicked: pane.host.askResetTheme()
                }
            }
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
            note: pane.accentLabel(pane.accent) + " · " + Fili.tr("Choosing another theme brings back its own colour.")
            // A round swatch per accent of the theme, in its tone for the mode in use; ← → move, Return or Space choose
            Row {
                id: dots
                readonly property var names: pane.v && pane.v.accents ? pane.v.accents : []
                property int cursor: Math.max(0, names.indexOf(pane.accent))
                spacing: FiliTheme.space1
                opacity: pane.busy ? 0.4 : 1
                activeFocusOnTab: names.length > 0
                Accessible.role: Accessible.RadioButton
                Accessible.name: Fili.tr("Accent colour") + ": " + pane.accentLabel(names[cursor] || "default")
                Keys.onLeftPressed: { FiliHost.keyboard(); cursor = Math.max(0, cursor - 1); }
                Keys.onRightPressed: { FiliHost.keyboard(); cursor = Math.min(names.length - 1, cursor + 1); }
                Keys.onReturnPressed: { FiliHost.keyboard(); pick(names[cursor]); }
                Keys.onSpacePressed: { FiliHost.keyboard(); pick(names[cursor]); }
                function pick(n) {
                    if (!pane.busy && n !== undefined && n !== pane.accent)
                        pane.host.set("set-accent", n);
                }
                Repeater {
                    model: dots.names
                    Rectangle {
                        id: dot
                        required property string modelData
                        required property int index
                        readonly property bool on: modelData === pane.accent
                        readonly property var tones: pane.v && pane.v.tones ? pane.v.tones[modelData] : null
                        width: 26
                        height: 26
                        radius: width / 2
                        color: "transparent"
                        border.width: on ? 2 : 0
                        border.color: FiliTheme.text
                        Rectangle {
                            anchors.centerIn: parent
                            width: 16
                            height: 16
                            radius: 8
                            color: dot.tones ? dot.tones[pane.v.mode === "light" ? 2 : 0] : FiliTheme.muted
                        }
                        FocusRing { shown: dots.activeFocus && dots.cursor === dot.index; gap: 1 }
                        MouseArea {
                            id: dotArea
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onContainsMouseChanged: pane.host.hint(dot, containsMouse ? pane.accentLabel(dot.modelData) : "")
                            onClicked: dots.pick(dot.modelData)
                        }
                    }
                }
            }
        }
    }

    PaneSection {
        title: Fili.tr("Text and icons")
        PaneRow {
            label: Fili.tr("System font")
            note: Fili.tr("The shell, the fili-* applications and GTK windows.")
            active: !pane.busy && pane.v !== null && pane.v.fonts !== null
            // Families of `fili-theme fonts`; Jost is the default, the font in use is always in the list
            FiliSelect {
                readonly property string inUse: pane.v && pane.v.font ? pane.v.font : "Jost"
                width: 220
                model: {
                    const names = (pane.v && pane.v.fonts ? pane.v.fonts : []).slice();
                    for (const n of ["Jost", inUse])
                        if (!names.includes(n))
                            names.push(n);
                    names.sort((a, b) => a.localeCompare(b));
                    return names.map(n => ({ label: n === "Jost" ? n + " (" + Fili.tr("default") + ")" : n, value: n }));
                }
                current: inUse
                enabledState: !pane.busy && pane.v !== null && pane.v.fonts !== null
                onPicked: value => { if (value !== inUse) pane.host.set("set-font", value === "Jost" ? "default" : value); }
            }
        }
        PaneRow {
            label: Fili.tr("Application icons")
            active: !pane.busy && pane.v !== null && pane.v.icons !== null
            Row {
                spacing: FiliTheme.space4
                FiliRadioButton {
                    label: Fili.tr("Theme colours")
                    checked: pane.v !== null && pane.v.icons === "theme"
                    enabledState: !pane.busy && pane.v !== null && pane.v.icons !== null
                    onClicked: pane.host.set("set-app-icons", "theme")
                }
                FiliRadioButton {
                    label: Fili.tr("Original")
                    checked: pane.v !== null && pane.v.icons === "original"
                    enabledState: !pane.busy && pane.v !== null && pane.v.icons !== null
                    onClicked: pane.host.set("set-app-icons", "original")
                }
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
