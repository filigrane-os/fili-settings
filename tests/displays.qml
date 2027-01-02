    // Added to Main.qml by tests/displays.sh
    TestEvent { id: input }
    Timer {
        interval: 100
        repeat: true
        running: true
        property int step: 0
        property int tries: 0
        function item(name, from) {
            const at = from || win.contentItem;
            if (at.objectName === name)
                return at;
            for (const c of at.children) {
                const found = item(name, c);
                if (found)
                    return found;
            }
            return null;
        }
        function screen(name) {
            const v = win.valuesOf("displays");
            return v && v.screens ? v.screens.find(s => s.name === name) : null;
        }
        function press(name) {
            const i = item(name);
            input.mouseClick(i, i.width / 2, i.height / 2, Qt.LeftButton, Qt.NoModifier, -1);
        }
        // Each one is tried again until it returns true
        readonly property var steps: [
            () => screen("DP-3") && item("screen-DP-3") !== null && item("screen-eDP-1") !== null,
            () => { press("screen-DP-3"); return true; },
            () => ["display-map", "display-identify", "display-reset", "display-power", "display-resolution", "display-rate", "display-rotation"]
                .every(n => { const ok = item(n) !== null && item(n).visible; if (!ok) console.log("missing: " + n); return ok; }),
            // With the mouse: DP-3 from the right of eDP-1 to its left
            () => {
                const s = item("screen-DP-3"), y = s.height / 2, far = -s.width - item("screen-eDP-1").width;
                input.mousePress(s, 20, y, Qt.LeftButton, Qt.NoModifier, -1);
                const map = item("display-map"), at = s.mapToItem(map, 20, y);
                for (const f of [0.3, 0.7, 1])
                    input.mouseMove(map, at.x + far * f, at.y, -1, Qt.LeftButton, Qt.NoModifier);
                input.mouseRelease(map, at.x + far, at.y, Qt.LeftButton, Qt.NoModifier, -1);
                return true;
            },
            () => item("display-map").dirty && item("display-apply").visible && screen("DP-3").area.x === 1462,
            () => { press("display-apply"); return true; },
            () => !win.changing && screen("DP-3").area.x === -2560 && screen("eDP-1").area.x === 0,
            // With the keyboard, back to the right
            () => { item("screen-DP-3").forceActiveFocus(); input.keyClick(Qt.Key_Right, Qt.NoModifier, -1); return item("display-map").dirty; },
            () => { input.keyClick(Qt.Key_Return, Qt.NoModifier, -1); return true; },
            () => !win.changing && screen("DP-3").area.x === 1462,
            // A rotation is applied, asked about, and taken back
            () => { item("display-rotation").picked("90"); return true; },
            () => displayConfirm.visible && screen("DP-3").transform === "90",
            () => { displayConfirm.rejected(); return true; },
            () => !displayConfirm.visible && screen("DP-3").transform === "normal"
        ]
        onTriggered: {
            if (steps[step]()) {
                step++;
                tries = 0;
            } else if (++tries > 60) {
                console.log("displays: step " + step + " failed: " + steps[step]);
                Qt.quit();
                running = false;
            }
            if (step === steps.length) {
                console.log("displays: ok");
                running = false;
                Qt.quit();
            }
        }
    }
