#!/bin/sh
# The Displays pane in a real window, without a screen, against the fake commands of tests/bin: every setting of a screen is
# there, a screen moves with the mouse and with the keyboard, a risky change asks to be confirmed.
# These settings were lost once without a test noticing. Usage: sh tests/displays.sh target/release/fili-settings
set -eu
bin=$(realpath "$1")
root=$(cd "$(dirname "$0")/.." && pwd)
dir=$(mktemp -d)
trap 'rm -rf "$dir"' EXIT
cp -r "$root/qml" "$dir/qml"
# The steps run inside the window: they are added at the end of Main.qml
python3 -I - "$dir/qml/Main.qml" "$root/tests/displays.qml" <<'P'
import sys
main, steps = sys.argv[1:]
text = open(main).read().rstrip()
assert text.endswith("}")
open(main, "w").write("import QtTest\n" + text[:-1] + open(steps).read() + "}\n")
P
mkdir "$dir/state"
export FAKE_STATE="$dir/state" PATH="$root/tests/bin:$PATH" FILI_LANG=en FILI_QML_DIR="$dir/qml" FILI_SETTINGS_DRM="$dir/none"
export FILI_SETTINGS_POWER_SUPPLY="$root/tests/power_supply" XDG_CONFIG_HOME="$dir/state" XDG_STATE_HOME="$dir/state"
export QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=software
timeout 60 "$bin" --pane displays > "$dir/log" 2>&1 || true
if ! grep -q "displays: ok" "$dir/log" || grep -qE "Displays?(Pane|Map).qml.*Error" "$dir/log"; then
    tail -n 30 "$dir/log"
    echo "tests/displays.sh: failed" >&2
    exit 1
fi
echo "tests/displays.sh: ok"
