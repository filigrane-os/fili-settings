#!/usr/bin/env python3
"""The icon in the header of Réglages (qml/Main.qml) is the icon of the open pane, the one its tile shows on the home grid
(qml/HomeGrid.qml), and the grid icon only on the home page. Every pane of paneList has an icon of the kit, distinct from the
grid icon. Usage: scripts/check-header-icon.py (from anywhere)."""
import pathlib, re, sys

root = pathlib.Path(__file__).resolve().parents[1]
main = (root / "qml/Main.qml").read_text()
grid = (root / "qml/HomeGrid.qml").read_text()
errors = []

header = re.search(r"FiliIconButton \{\s*id: showAll(.*?)\n            \}", main, re.S)
if not header:
    errors.append("Main.qml: the header button showAll is gone")
elif not re.search(r'^\s+name: win\.current \? win\.current\.icon : "grid"$', header.group(1), re.M):
    errors.append('Main.qml: the header icon must be `win.current ? win.current.icon : "grid"`')
if not re.search(r"readonly property var current: paneList\.find\(p => p\.id === pane\) \|\| null", main):
    errors.append("Main.qml: `current` must be the entry of paneList of the open pane")
# The grid draws the same field of the same entries
if "name: tile.modelData.icon" not in grid:
    errors.append("HomeGrid.qml: the tiles must draw modelData.icon of paneList")

panes = re.findall(r'\{ id: "([a-z]+)", label: [^,]+\), icon: "([a-z-]+)"', main)
if len(panes) < 10:
    errors.append(f"Main.qml: only {len(panes)} panes found in paneList")
for pid, icon in panes:
    if icon == "grid":
        errors.append(f"pane {pid}: its icon is the grid icon, the header could not tell it from the home page")
seen = {}
for pid, icon in panes:
    if icon in seen:
        errors.append(f"panes {seen[icon]} and {pid} share the icon {icon}")
    seen[icon] = pid

for e in errors:
    print("check-header-icon:", e, file=sys.stderr)
sys.exit(1 if errors else 0)
