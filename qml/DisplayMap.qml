// The screens that are on, drawn to scale where each one sits. Drag one to move it, or Tab to it and use the arrow keys: it
// snaps against its neighbours, since the pointer cannot cross a gap. Nothing moves on the desk before `applied(places)`,
// where places is "OUTPUT X Y …" for every screen that is on. A click chooses the screen the rows below are about.
import QtQuick
import Fili.Settings
import Fili.UI

Rectangle {
    id: map
    // [{name, model, make, area: {x, y, w, h}}] (src/panes/displays.rs)
    property var screens: []
    property string selected
    property bool enabledState: true
    signal picked(string name)
    signal applied(string places)

    // Places chosen and not applied yet: name -> {x, y}; the one under the pointer: {name, x, y}
    property var staged: ({})
    property var ghost: null
    readonly property string now: JSON.stringify(screens.map(s => [s.name, s.area]))
    // Read again with other screens or other places (applied, plugged, moved from elsewhere): what was staged is over
    onNowChanged: { staged = ({}); ghost = null; }
    // Screens that touch no other one
    readonly property var apart: {
        if (screens.length < 2)
            return [];
        const rs = screens.map(s => rect(s));
        const touch = (a, b) => ((a.x + a.w === b.x || b.x + b.w === a.x) && a.y < b.y + b.h && b.y < a.y + a.h)
            || ((a.y + a.h === b.y || b.y + b.h === a.y) && a.x < b.x + b.w && b.x < a.x + a.w);
        return screens.filter((s, i) => !rs.some((r, j) => j !== i && touch(rs[i], r))).map(s => s.name);
    }
    readonly property bool dirty: Object.keys(staged).length > 0 || apart.length > 0

    function rect(s) {
        const at = ghost && ghost.name === s.name ? ghost : staged[s.name] || s.area;
        return { x: at.x, y: at.y, w: s.area.w, h: s.area.h };
    }
    // The nearest place against another screen that covers none, at least 100 px of edge shared; then the edges line up with
    // those of the others when they are within 40 px
    function snap(s, x, y) {
        const r = rect(s);
        const others = screens.filter(o => o.name !== s.name).map(o => rect(o));
        const clamp = (v, lo, hi) => Math.max(lo, Math.min(hi, v));
        const free = (px, py) => !others.some(o => px < o.x + o.w && px + r.w > o.x && py < o.y + o.h && py + r.h > o.y);
        let best = null, distance = Infinity;
        for (const o of others) {
            const mx = Math.min(100, r.w, o.w), my = Math.min(100, r.h, o.h);
            const cx = clamp(x, o.x - r.w + mx, o.x + o.w - mx), cy = clamp(y, o.y - r.h + my, o.y + o.h - my);
            for (const c of [{ x: o.x + o.w, y: cy, beside: true }, { x: o.x - r.w, y: cy, beside: true }, { x: cx, y: o.y + o.h }, { x: cx, y: o.y - r.h }]) {
                const d = Math.hypot(c.x - x, c.y - y);
                if (d < distance && free(c.x, c.y)) {
                    distance = d;
                    best = c;
                }
            }
        }
        if (!best)
            return { x: Math.round(x), y: Math.round(y) };
        let bx = best.x, by = best.y;
        for (const o of others) {
            if (best.beside) {
                for (const c of [o.y, o.y + o.h - r.h])
                    if (Math.abs(c - best.y) < 40 && free(bx, c))
                        by = c;
            } else {
                for (const c of [o.x, o.x + o.w - r.w])
                    if (Math.abs(c - best.x) < 40 && free(c, by))
                        bx = c;
            }
        }
        return { x: Math.round(bx), y: Math.round(by) };
    }
    function move(s, x, y) {
        const p = snap(s, x, y);
        const all = Object.assign({}, staged);
        if (p.x === s.area.x && p.y === s.area.y)
            delete all[s.name];
        else
            all[s.name] = p;
        staged = all;
    }
    // Keyboard: to that side of all the others, lined up with the one it then touches
    function send(s, side) {
        const others = screens.filter(o => o.name !== s.name).map(o => rect(o));
        if (others.length === 0)
            return;
        const reach = { left: o => -o.x, right: o => o.x + o.w, up: o => -o.y, down: o => o.y + o.h }[side];
        const o = others.reduce((a, b) => reach(b) > reach(a) ? b : a);
        const r = rect(s);
        move(s, side === "left" ? o.x - r.w : side === "right" ? o.x + o.w : o.x, side === "up" ? o.y - r.h : side === "down" ? o.y + o.h : o.y);
    }
    function apply() {
        if (!dirty || !enabledState)
            return;
        for (const name of apart) {
            const s = screens.find(o => o.name === name);
            const r = rect(s);
            move(s, r.x, r.y);
        }
        applied(screens.map(s => s.name + " " + rect(s).x + " " + rect(s).y).join(" "));
    }

    implicitHeight: 200
    radius: FiliTheme.radiusControl
    color: FiliTheme.backgroundDeep
    border.width: FiliTheme.borderWidth
    border.color: FiliTheme.border
    clip: true

    // What is drawn, in logical pixels, with room to drag around it. It does not follow a drag: the drawing would move under
    // the pointer
    readonly property var box: {
        if (screens.length === 0)
            return { x: 0, y: 0, w: 1, h: 1 };
        const rs = screens.map(s => { const at = staged[s.name] || s.area; return { x: at.x, y: at.y, w: s.area.w, h: s.area.h }; });
        const x = Math.min(...rs.map(r => r.x)), y = Math.min(...rs.map(r => r.y));
        const w = Math.max(...rs.map(r => r.x + r.w)) - x, h = Math.max(...rs.map(r => r.y + r.h)) - y;
        const room = screens.length > 1 ? 0.4 * Math.max(...rs.map(r => r.h)) : 0.2 * h;
        return { x: x - room, y: y - room, w: w + 2 * room, h: h + 2 * room };
    }
    readonly property real k: Math.min(width / box.w, height / box.h)
    readonly property real offX: (width - box.w * k) / 2
    readonly property real offY: (height - box.h * k) / 2

    Repeater {
        model: map.screens
        Rectangle {
            id: tile
            required property var modelData
            readonly property var r: map.rect(modelData)
            readonly property bool chosen: modelData.name === map.selected
            objectName: "screen-" + modelData.name
            x: map.offX + (r.x - map.box.x) * map.k + 1
            y: map.offY + (r.y - map.box.y) * map.k + 1
            z: drag.pressed ? 1 : 0
            width: r.w * map.k - 2
            height: r.h * map.k - 2
            radius: FiliTheme.radiusMark
            color: chosen ? FiliTheme.surfaceActive : FiliTheme.surface
            border.width: FiliTheme.borderWidth
            border.color: chosen ? FiliTheme.accentColor : FiliTheme.border
            activeFocusOnTab: map.screens.length > 1
            onActiveFocusChanged: if (activeFocus) map.picked(modelData.name)
            Accessible.role: Accessible.Button
            Accessible.name: name.text + " (" + modelData.name + ")"
            function key(event, side) {
                if (event.modifiers & (Qt.ShiftModifier | Qt.AltModifier | Qt.ControlModifier) || !map.enabledState) {
                    event.accepted = false;
                    return;
                }
                Fili.keyNav = true;
                map.send(modelData, side);
            }
            Keys.onLeftPressed: e => key(e, "left")
            Keys.onRightPressed: e => key(e, "right")
            Keys.onUpPressed: e => key(e, "up")
            Keys.onDownPressed: e => key(e, "down")
            Keys.onReturnPressed: map.apply()
            Keys.onEnterPressed: map.apply()
            FocusRing {}
            Column {
                anchors.centerIn: parent
                width: parent.width - FiliTheme.space2
                Text {
                    id: name
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    elide: Text.ElideRight
                    text: [tile.modelData.model, tile.modelData.make].find(v => v && v !== "Unknown") || tile.modelData.name
                    font.family: FiliTheme.font
                    font.pixelSize: FiliTheme.sizeSmall
                    color: FiliTheme.text
                }
                Text {
                    width: parent.width
                    visible: text !== name.text && tile.height >= 2 * implicitHeight + FiliTheme.space1
                    horizontalAlignment: Text.AlignHCenter
                    elide: Text.ElideRight
                    text: tile.modelData.name
                    font.family: FiliTheme.font
                    font.pixelSize: FiliTheme.sizeSmall
                    color: FiliTheme.textSecondary
                }
            }
            MouseArea {
                id: drag
                anchors.fill: parent
                cursorShape: map.screens.length > 1 ? Qt.SizeAllCursor : Qt.ArrowCursor
                // The pane scrolls: without this it takes the drag
                preventStealing: true
                property point from
                property var start
                onPressed: m => {
                    map.picked(tile.modelData.name);
                    from = mapToItem(map, m.x, m.y);
                    start = map.rect(tile.modelData);
                }
                onPositionChanged: m => {
                    if (map.screens.length < 2 || !map.enabledState)
                        return;
                    const p = mapToItem(map, m.x, m.y);
                    const to = map.snap(tile.modelData, start.x + (p.x - from.x) / map.k, start.y + (p.y - from.y) / map.k);
                    map.ghost = { name: tile.modelData.name, x: to.x, y: to.y };
                }
                onReleased: {
                    const g = map.ghost;
                    map.ghost = null;
                    if (g)
                        map.move(tile.modelData, g.x, g.y);
                }
                onCanceled: map.ghost = null
            }
        }
    }
}
