// A pane declared by an application (shell/settings/<id>.toml, src/manifests.rs): its rows only, drawn here, so no code of
// the application runs in the window. Rows that follow one another under the same `section` go in one PaneSection. Each
// change is the setting `set:<pane>.<row>`; a list row's value is "ITEM on|off" or "ITEM ACTION".
import QtQuick
import Fili.Settings
import Fili.UI

Column {
    id: pane
    property var host
    readonly property var manifest: host && host.current ? host.current.manifest : null
    readonly property string paneId: host && host.current ? host.current.id : ""
    readonly property var v: host ? host.valuesOf(paneId) : null
    readonly property var rows: v && v.rows ? v.rows : ({})
    readonly property var items: v && v.items ? v.items : ({})
    readonly property bool busy: host ? host.busy : true
    width: parent ? parent.width : 0
    spacing: FiliTheme.space5

    // [{title, rows}]: consecutive rows of one section together
    readonly property var groups: {
        const out = [];
        for (const r of (manifest ? manifest.rows : [])) {
            const title = r.section || "";
            if (out.length === 0 || out[out.length - 1].title !== title)
                out.push({ title: title, rows: [] });
            out[out.length - 1].rows.push(r);
        }
        return out;
    }
    function setting(row) { return "set:" + paneId + "." + row.id; }
    function valueOf(row) { return rows[row.id] !== undefined ? rows[row.id] : null; }
    // A row that depends on a switch (`when`) is dimmed while that switch is off
    function live(row) { return !row.when || valueOf({ id: row.when }) === "on"; }
    function noteOf(row) {
        const c = (row.values || []).find(x => x.value === valueOf(row));
        return c && c.note ? c.note : (row.note || "");
    }

    component Note: Text {
        width: parent.width
        wrapMode: Text.Wrap
        font.family: FiliTheme.font
        font.pixelSize: FiliTheme.sizeSmall
        color: FiliTheme.textSecondary
    }

    Repeater {
        model: pane.groups
        PaneSection {
            id: group
            required property var modelData
            title: modelData.title
            Repeater {
                model: group.modelData.rows
                Column {
                    id: line
                    required property var modelData
                    readonly property var row: modelData
                    readonly property var value: pane.valueOf(row)
                    readonly property bool live: pane.live(row)
                    objectName: "row-" + row.id
                    x: row.when ? FiliTheme.space5 : 0
                    width: parent.width - x
                    spacing: FiliTheme.space2

                    // note: a sentence, or what its command printed (a warning when `warn`)
                    Note {
                        visible: line.row.kind === "note" && text !== ""
                        text: line.row.kind !== "note" ? "" : (line.row.warn ? (line.value || "") : [line.row.label, line.row.note, line.value].filter(t => t).join("\n"))
                        color: line.row.warn ? FiliTheme.warning : FiliTheme.textSecondary
                    }
                    PaneRow {
                        visible: line.row.kind === "switch"
                        label: line.row.label || ""
                        note: line.row.note || ""
                        active: line.live && line.value !== null
                        FiliSwitch {
                            objectName: "switch-" + line.row.id
                            label: line.row.label || ""
                            checked: line.value === "on"
                            switchable: !pane.busy && line.live && line.value !== null
                            onToggled: pane.host.set(pane.setting(line.row), line.value === "on" ? "off" : "on")
                        }
                    }
                    PaneRow {
                        visible: line.row.kind === "select"
                        label: line.row.label || ""
                        note: line.row.kind === "select" ? pane.noteOf(line.row) : ""
                        active: line.live && line.value !== null
                        FiliSelect {
                            objectName: "select-" + line.row.id
                            width: 170
                            model: line.row.values
                            current: line.value !== null ? line.value : ""
                            enabledState: !pane.busy && line.live && line.value !== null
                            onPicked: value => pane.host.set(pane.setting(line.row), value)
                        }
                    }
                    Note {
                        visible: line.row.kind === "radio" && (line.row.label || line.row.note)
                        text: [line.row.label, line.row.note].filter(t => t).join(" — ")
                    }
                    ChoiceCards {
                        visible: line.row.kind === "radio"
                        choices: line.row.kind === "radio" ? line.row.values.map(c => ({ id: c.value, label: c.label, text: c.note || "" })) : []
                        current: line.value !== null ? line.value : ""
                        enabledState: !pane.busy && line.live && line.value !== null
                        onPicked: id => pane.host.set(pane.setting(line.row), id)
                    }
                    PaneRow {
                        visible: line.row.kind === "button"
                        label: line.row.note || ""
                        active: line.live
                        FiliButton {
                            objectName: "button-" + line.row.id
                            label: line.row.label || ""
                            enabledState: !pane.busy && line.live
                            onClicked: pane.host.set(pane.setting(line.row), "")
                        }
                    }
                    // list: a switch per item and its buttons, items grouped by their `group`
                    Note {
                        visible: line.row.kind === "list" && text !== ""
                        text: line.row.kind === "list" ? [line.row.label, line.row.note].filter(t => t).join(" — ") : ""
                    }
                    Note {
                        visible: line.row.kind === "list" && pane.items[line.row.id] === null
                        text: Fili.tr("The list could not be read.")
                        color: FiliTheme.warning
                    }
                    Repeater {
                        model: line.row.kind === "list" && pane.items[line.row.id] ? pane.items[line.row.id] : []
                        Column {
                            id: entry
                            required property var modelData
                            required property int index
                            readonly property var list: pane.items[line.row.id]
                            readonly property bool first: index === 0 || list[index - 1].group !== modelData.group
                            width: parent.width
                            spacing: FiliTheme.space1
                            Text {
                                visible: entry.first && (entry.modelData.group || "") !== ""
                                topPadding: entry.index > 0 ? FiliTheme.space2 : 0
                                text: (entry.modelData.group || "").toUpperCase()
                                font.family: FiliTheme.font
                                font.pixelSize: FiliTheme.sizeLabel
                                font.letterSpacing: 1.4
                                color: FiliTheme.muted
                            }
                            PaneRow {
                                objectName: "item-" + entry.modelData.id
                                label: entry.modelData.label || entry.modelData.id
                                note: entry.modelData.note || ""
                                active: line.live && entry.modelData.on !== false
                                Row {
                                    spacing: FiliTheme.space1
                                    Repeater {
                                        model: line.row.actions
                                        FiliButton {
                                            required property var modelData
                                            objectName: modelData.id + "-" + entry.modelData.id
                                            anchors.verticalCenter: parent.verticalCenter
                                            label: modelData.label
                                            enabledState: !pane.busy && line.live
                                            onClicked: pane.host.set(pane.setting(line.row), entry.modelData.id + " " + modelData.id)
                                        }
                                    }
                                    FiliSwitch {
                                        visible: entry.modelData.on !== undefined
                                        objectName: "switch-" + entry.modelData.id
                                        anchors.verticalCenter: parent.verticalCenter
                                        label: entry.modelData.label || entry.modelData.id
                                        checked: entry.modelData.on === true
                                        switchable: !pane.busy && line.live
                                        onToggled: pane.host.set(pane.setting(line.row), entry.modelData.id + (entry.modelData.on ? " off" : " on"))
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    // What the pane does not show: the application's own settings
    FiliButton {
        visible: pane.manifest !== null && pane.manifest.open
        objectName: "manifest-open"
        label: pane.manifest && pane.manifest.openLabel ? pane.manifest.openLabel : Fili.tr("More Settings…")
        onClicked: pane.host.openManifest(pane.paneId)
    }
}
