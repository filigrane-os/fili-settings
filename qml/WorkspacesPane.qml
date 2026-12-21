// Workspaces: how the workspaces are numbered across the displays, and where each application opens. Reads
// `fili-app-output json` and the displays of `niri msg -j outputs`; a change runs `fili-app-output numbered [COUNT
// MONITOR]...`, `set APP MONITOR`, `set-workspace APP NAME`, `layout APP MODE` or `forget APP`. A display is named
// "make model serial", as niri matches it (the connector changes with the port).
import QtQuick
import Fili.Settings
import Fili.UI

Column {
    id: pane
    property var host
    readonly property var v: host ? host.valuesOf("workspaces") : null
    readonly property bool busy: host ? host.busy : true
    readonly property var conf: v && v.conf && v.conf.apps ? v.conf : null
    readonly property var outputs: v && v.outputs ? Object.values(v.outputs) : []
    readonly property var active: outputs.filter(o => o.logical).sort((a, b) => a.logical.x - b.logical.x || a.logical.y - b.logical.y)
    readonly property var numbered: conf ? conf.workspaces.filter(w => /^[0-9]+$/.test(w.name)) : []
    readonly property bool numberedOn: numbered.length > 0
    readonly property int defaultCount: Math.max(1, Math.min(3, Math.floor(9 / Math.max(1, active.length))))
    width: parent ? parent.width : 0
    spacing: FiliTheme.space5

    function monitorId(o) { return (o.make || "") + " " + (o.model || "") + " " + (o.serial || "Unknown"); }
    function modelLabel(o) { return ((o.make || "") + " " + (o.model || "")).trim() || o.name; }
    function displayLabel(m) {
        const o = outputs.find(x => monitorId(x) === m);
        return o ? modelLabel(o) : Fili.tr("%1 (not connected)").replace("%1", m.replace(/ [^ ]*$/, ""));
    }
    function countOf(o) { return numbered.filter(w => w.output === monitorId(o)).length; }
    function rangeOf(o) {
        const n = numbered.filter(w => w.output === monitorId(o)).map(w => parseInt(w.name)).sort((a, b) => a - b);
        return n.length === 0 ? "" : n.length === 1 ? String(n[0]) : n[0] + "–" + n[n.length - 1];
    }
    // COUNT<TAB>MONITOR for each display, left to right
    function numbering(counts) {
        return active.map(o => (counts[o.name] || defaultCount) + "\t" + monitorId(o)).join("\t");
    }
    function setCount(o, n) {
        const counts = {};
        for (const x of active)
            counts[x.name] = x.name === o.name ? n : countOf(x) || defaultCount;
        host.set("set-numbering", numbering(counts));
    }
    function targetOf(a) { return a.output !== undefined ? "o:" + a.output : a.workspace !== undefined ? "w:" + a.workspace : ""; }
    function targets(a) {
        const t = [];
        for (const w of (conf ? conf.workspaces : []))
            t.push({ label: Fili.tr("Workspace %1").replace("%1", w.name), value: "w:" + w.name });
        if (a && a.workspace !== undefined && !t.some(x => x.value === "w:" + a.workspace))
            t.push({ label: Fili.tr("Workspace %1").replace("%1", a.workspace), value: "w:" + a.workspace });
        const keep = a && a.output !== undefined ? "o:" + a.output : "";
        for (const o of active)
            if (!numberedOn || keep === "o:" + monitorId(o))
                t.push({ label: modelLabel(o), value: "o:" + monitorId(o) });
        if (keep !== "" && !t.some(x => x.value === keep))
            t.push({ label: displayLabel(a.output), value: keep });
        return t;
    }
    readonly property var layouts: [
        { label: Fili.tr("As it opens"), value: "none" },
        { label: Fili.tr("First column on the left"), value: "left" },
        { label: Fili.tr("Last column on the right"), value: "right" },
        { label: Fili.tr("Maximized"), value: "full" },
        { label: Fili.tr("Floating"), value: "float" }
    ]

    component Note: Text {
        width: parent.width
        wrapMode: Text.Wrap
        font.family: FiliTheme.font
        font.pixelSize: FiliTheme.sizeSmall
        color: FiliTheme.textSecondary
    }

    Note {
        visible: pane.v !== null && pane.conf === null
        text: Fili.tr("fili-app-output does not answer: the workspaces cannot be set from here.")
        color: FiliTheme.warning
    }
    PaneSection {
        title: Fili.tr("Numbering")
        visible: pane.conf !== null
        PaneRow {
            id: numberRow
            label: Fili.tr("Number the workspaces across the displays")
            note: Fili.tr("Workspace 1 on the first display from the left, the next numbers on the next one. Off: each display numbers its own from 1.")
            FiliSwitch {
                label: numberRow.label
                checked: pane.numberedOn
                switchable: !pane.busy && pane.active.length > 0
                onToggled: pane.host.set("set-numbering", pane.numberedOn ? "off" : pane.numbering({}))
            }
        }
        Column {
            x: FiliTheme.space5
            width: parent.width - x
            spacing: FiliTheme.space2
            visible: pane.numberedOn
            Repeater {
                model: pane.active
                PaneRow {
                    id: display
                    required property var modelData
                    label: pane.modelLabel(modelData)
                    note: pane.rangeOf(modelData) !== "" ? Fili.tr("Workspaces %1").replace("%1", pane.rangeOf(display.modelData)) : ""
                    FiliSelect {
                        width: 70
                        model: [1, 2, 3, 4, 5, 6, 7, 8, 9].map(n => ({ label: String(n), value: n }))
                        current: pane.countOf(display.modelData) || pane.defaultCount
                        enabledState: !pane.busy
                        onPicked: value => pane.setCount(display.modelData, value)
                    }
                }
            }
        }
    }
    PaneSection {
        title: Fili.tr("Applications")
        visible: pane.conf !== null
        Note { text: Fili.tr("Where each application opens its new windows, and how. The windows already open stay where they are.") }
        Repeater {
            model: pane.conf ? pane.conf.apps : []
            PaneRow {
                id: app
                required property var modelData
                label: modelData.app
                Row {
                    spacing: FiliTheme.space2
                    FiliSelect {
                        width: 160
                        model: pane.targets(app.modelData)
                        current: pane.targetOf(app.modelData)
                        placeholder: Fili.tr("Display that has the focus")
                        enabledState: !pane.busy
                        onPicked: value => pane.host.set("set-app-target", app.modelData.app + " " + value)
                    }
                    FiliSelect {
                        width: 150
                        model: pane.layouts
                        current: app.modelData.layout || "none"
                        enabledState: !pane.busy
                        onPicked: value => pane.host.set("set-app-layout", app.modelData.app + " " + value)
                    }
                    FiliButton {
                        anchors.verticalCenter: parent.verticalCenter
                        label: Fili.tr("Remove")
                        enabledState: !pane.busy
                        onClicked: pane.host.set("set-app-forget", app.modelData.app)
                    }
                }
            }
        }
        Note {
            visible: pane.conf !== null && pane.conf.apps.length === 0
            text: Fili.tr("No application yet: they open on the display that has the focus.")
            color: FiliTheme.muted
        }
        PaneRow {
            label: Fili.tr("Add an application")
            note: Fili.tr("Its app-id, as niri knows it (fili-im, google-chrome…).")
            Row {
                spacing: FiliTheme.space2
                readonly property bool valid: /^[A-Za-z0-9._+:][A-Za-z0-9._+:-]*$/.test(appField.text.trim())
                function add() {
                    const t = pane.targets(null);
                    if (!valid || pane.busy || t.length === 0)
                        return;
                    pane.host.set("set-app-target", appField.text.trim() + " " + t[0].value);
                    appField.text = "";
                }
                FiliTextField { id: appField; width: 180; placeholder: Fili.tr("app-id"); enabledState: !pane.busy; onAccepted: parent.add() }
                FiliButton { anchors.verticalCenter: parent.verticalCenter; label: Fili.tr("Add"); enabledState: parent.valid && !pane.busy; onClicked: parent.add() }
            }
        }
    }
}
