#!/bin/sh
# `fili-settings get` and `set` against the fake programs of tests/bin: each change runs the command that owns the
# setting, a bad value runs nothing, a refused change says why. Usage: sh tests/commands.sh BINARY
set -eu
bin=$(realpath "$1")
here=$(cd "$(dirname "$0")" && pwd)
FAKE_STATE=$(mktemp -d)
export FILI_SETTINGS_DRM="$FAKE_STATE/none" FILI_LANG=en
export FAKE_STATE PATH="$here/bin:$PATH" FILI_SETTINGS_POWER_SUPPLY="$here/power_supply"
# A home of its own: the wallpapers are read from its folders, the state of the wallpaper from its .local/state
export HOME="$FAKE_STATE/home" XDG_STATE_HOME="$FAKE_STATE/home/.local/state"
mkdir -p "$HOME/.local/share/wallpapers" "$HOME/Pictures/Wallpapers" "$XDG_STATE_HOME"
: > "$HOME/.local/share/wallpapers/filigrane.png"
: > "$HOME/Pictures/Wallpapers/mine.jpg"
: > "$HOME/Pictures/Wallpapers/notes.txt"
trap 'rm -rf "$FAKE_STATE"' EXIT
fail() { echo "tests/commands.sh: $*" >&2; exit 1; }
has() { case "$1" in *"$2"*) ;; *) fail "expected $2 in: $1" ;; esac; }

has "$("$bin" get appearance)" '"mode":"dark"'
has "$("$bin" get appearance)" '"accents":["default","ardoise"'
has "$("$bin" get appearance)" '"sauge":["#a3bfa8"'
has "$("$bin" get energy)" '"ac":{"lock":300,"screen_off":300,"sleep":0}'
has "$("$bin" get energy)" '"battery":true'
has "$("$bin" get updates)" '"channel":"stable"'

"$bin" set set-mode light
"$bin" set set-theme contraste
"$bin" set set-language fr
"$bin" set set-power-mode performance
"$bin" set set-idle battery 120 300 900
"$bin" set set-update-channel dev
"$bin" set set-auto-update on
"$bin" set set-auto-update-option frequency weekly
has "$("$bin" get appearance)" '"mode":"light"'
has "$("$bin" get appearance)" '"current":true,"dark":{"accent":"#ffd23f"'
has "$("$bin" get language)" '"available":true,"code":"fr","current":true'
has "$("$bin" get energy)" '"profile":"performance"'
has "$("$bin" get energy)" '"on_battery":{"lock":120,"screen_off":300,"sleep":900}'
has "$("$bin" get updates)" '"channel":"dev"'
has "$("$bin" get updates)" '"frequency":"weekly"'

# P3 panes: what they read
has "$("$bin" get region)" '"zone":"Europe/Paris"'
has "$("$bin" get region)" '"country":"AR","id":"America/Argentina/Buenos_Aires","place":"Buenos Aires (most areas)"'
has "$("$bin" get wallpaper)" "\"own\":[\"$HOME/Pictures/Wallpapers/mine.jpg\"]"
has "$("$bin" get notifications)" '"default_sound":"Verre"'
has "$("$bin" get defaults)" '"candidates":[{"id":"firefox.desktop","name":"Firefox"}'
has "$("$bin" get assistant)" '"agent":"claude"'
has "$("$bin" get lock)" '"sign":{"enabled":true,"set":true}'
has "$("$bin" get login)" '"id":"proton-bridge","name":"Proton Bridge"'
has "$("$bin" get workspaces)" '"output":"Apple Built-in Unknown"'
has "$("$bin" get workspaces)" '"make":"Apple"'
has "$("$bin" get about)" '"host":"demo"'

# P3 panes: each change runs its command
"$bin" set set-format fr_CH
"$bin" set set-timezone America/Argentina/Buenos_Aires
"$bin" set set-auto-timezone on
"$bin" set set-network-time off
"$bin" set set-date-time "2026-12-21 18:05"
"$bin" set set-wallpaper "$HOME/Pictures/Wallpapers/mine.jpg"
"$bin" set set-dnd on
"$bin" set set-default-sound "Gong doux"
"$bin" set set-app-notify off fili-mail
"$bin" set set-app-sound "Gong doux	fili-mail"
"$bin" set set-default-app browser google-chrome.desktop
"$bin" set set-editor-add fili-photocraft.desktop
"$bin" set set-editor-remove gimp.desktop
"$bin" set set-assistant-agent codex
"$bin" set set-assistant-model opus
"$bin" set set-assistant-quick-model haiku
"$bin" set set-assistant-options claude --add-dir "~"
"$bin" set set-unlock-fingerprint on
"$bin" set set-sign-clear yes
"$bin" set set-lock-setup yes
"$bin" set set-login-add "Syncthing	syncthing serve --no-browser"
"$bin" set set-login-item proton-bridge off
"$bin" set set-login-edit "syncthing	Sync	syncthing serve"
"$bin" set set-numbering "2	Apple Built-in Unknown"
"$bin" set set-app-target fili-im w:2
"$bin" set set-app-layout fili-im float
has "$("$bin" get region)" '"current":true'
has "$("$bin" get region)" '"time":{"auto_zone":true,"ntp":false,"ntp_available":true,"zone":"America/Argentina/Buenos_Aires"}'
[ "$(cat "$FAKE_STATE/region_time")" = "2026-12-21 18:05" ] || fail "the date was not set"
[ "$(cat "$FAKE_STATE/wallpaper")" = "$HOME/Pictures/Wallpapers/mine.jpg" ] || fail "the wallpaper was not started"
has "$(cat "$FAKE_STATE/calls")" "setsid -f wallpaper $HOME/Pictures/Wallpapers/mine.jpg"
has "$("$bin" get notifications)" '"dnd":true'
has "$("$bin" get notifications)" '"enabled":false,"group":"apps","locked":false,"name":"fili-mail","sound":"Gong doux"'
has "$("$bin" get defaults)" '"app":"google-chrome.desktop"'
has "$("$bin" get defaults)" '"editors":[{"id":"fili-photocraft.desktop"'
has "$("$bin" get assistant)" '"agent":"codex","agent_model":"haiku"'
has "$("$bin" get assistant)" '"model":"opus"'
has "$("$bin" get assistant)" '"args":"--add-dir ~"'
has "$("$bin" get lock)" '"sign":{"enabled":false,"set":false}'
has "$("$bin" get lock)" '"fingerprint":{"enabled":true'
has "$(cat "$FAKE_STATE/calls")" "fili-shell lock-setup"
has "$("$bin" get login)" '"command":"protonmail-bridge --noninteractive","enabled":false,"id":"proton-bridge","name":"Proton Bridge"'
has "$("$bin" get login)" '"command":"syncthing serve","enabled":true,"id":"syncthing","name":"Sync"'
has "$("$bin" get workspaces)" '"app":"fili-im","layout":"float","workspace":"2"'
has "$("$bin" get workspaces)" '"workspaces":[{"name":"1","output":"Apple Built-in Unknown"}'
"$bin" set set-login-remove syncthing
"$bin" set set-numbering off
"$bin" set set-assistant-model default
case "$("$bin" get login)" in *syncthing*) fail "the login item was not removed" ;; esac
has "$("$bin" get workspaces)" '"workspaces":[]'
has "$("$bin" get assistant)" '"model":""'
if err=$("$bin" set set-app-notify off fili-lock 2>&1); then fail "a locked application was turned off"; fi
has "$err" "fili-lock cannot be turned off"

: > "$FAKE_STATE/calls"
if "$bin" set set-idle ac 1 2 2>/dev/null; then fail "a short idle value was accepted"; fi
if "$bin" set set-theme 'x;y' 2>/dev/null; then fail "a theme with a ; was accepted"; fi
if "$bin" set set-wallpaper /etc/passwd 2>/dev/null; then fail "a file outside the wallpapers was accepted"; fi
if "$bin" set set-wallpaper "$HOME/Pictures/Wallpapers/notes.txt" 2>/dev/null; then fail "a text file was accepted as a wallpaper"; fi
if "$bin" set set-timezone ../../etc/passwd 2>/dev/null; then fail "a path was accepted as a time zone"; fi
if "$bin" set set-login-add 'x	echo "$(id)"' 2>/dev/null; then fail "a login command with a quote was accepted"; fi
if "$bin" set set-app-target 'fili-im;x o:A' 2>/dev/null; then fail "an app-id with a ; was accepted"; fi
if "$bin" set set-assistant-options 'claude $(id)' 2>/dev/null; then fail "options with a \$ were accepted"; fi
[ ! -s "$FAKE_STATE/calls" ] || fail "a refused value ran: $(cat "$FAKE_STATE/calls")"

echo test > "$FAKE_STATE/refuse"
if err=$("$bin" set set-update-channel test 2>&1); then fail "a refused channel succeeded"; fi
has "$err" "the channel of the packages was not changed"
# P4: Sound, Bluetooth, Keyboard, Displays, Wi-Fi, Firewall
has "$("$bin" get sound)" '"default":true,"id":75,"muted":false,"name":"MacBook Pro Speakers","node":"speakers","volume":40'
has "$("$bin" get bluetooth)" '"battery":80,"connected":false'
has "$("$bin" get keyboard)" '"current":{"layout":"fr,us","options":"compose:caps","variant":"bepo_afnor,"}'
has "$("$bin" get keyboard)" '"variants":{"fr":[{"id":"bepo_afnor"'
has "$("$bin" get displays)" '"name":"eDP-1","on":true,"refresh":60.0,"scale":1.75'
has "$("$bin" get displays)" '"saved":"changed"'
has "$("$bin" get network)" '"connected":true,"known":true,"security":"psk","signal":100,"ssid":"Home"'
has "$("$bin" get firewall)" '"mode":"medium"'
"$bin" set set-sound-output 80
"$bin" set set-volume output 65
"$bin" set set-mute output on
"$bin" set set-bluetooth-device connect AA:00:00:00:00:01
"$bin" set set-bluetooth off
"$bin" set set-keyboard us,fr ,bepo_afnor
"$bin" set set-display-scale eDP-1 2
"$bin" set set-display save
"$bin" set set-wifi connect Café de la gare
"$bin" set set-firewall-mode strict
"$bin" set set-firewall off
has "$("$bin" get sound)" '"default":true,"id":80,"muted":false,"name":"USB Headset"'
has "$("$bin" get sound)" '"muted":true,"name":"MacBook Pro Speakers","node":"speakers","volume":65'
has "$("$bin" get bluetooth)" '"powered":false'
has "$("$bin" get bluetooth)" '"connected":true'
has "$("$bin" get keyboard)" '"layout":"us,fr","options":"compose:caps","variant":",bepo_afnor"'
has "$("$bin" get displays)" '"scale":2'
has "$("$bin" get displays)" '"saved":"saved"'
has "$("$bin" get displays)" '"profiles":[{"current":true,"file":"Apple-Built-in.conf"'
"$bin" set set-display remove Apple-Built-in.conf
has "$("$bin" get displays)" '"profiles":[]'
"$bin" set set-display reset
"$bin" set set-display identify
has "$(cat "$FAKE_STATE/calls")" "display-save reset"
has "$(cat "$FAKE_STATE/calls")" "fili-shell identify"
# Displays: the places are set together; a change that can leave nothing to see goes back unless it is confirmed
screens() { "$bin" get displays; }
"$bin" set set-display-layout DP-3 0 0 eDP-1 2560 526
has "$(screens)" '"area":{"h":914,"w":1462,"x":2560,"y":526}'
has "$(grep display-save "$FAKE_STATE/calls" | grep -v status | tail -n 1)" "display-save update"
"$bin" set set-display-vrr DP-3 on
has "$(screens)" '"vrr":true'
"$bin" set set-display-power DP-4 on
"$bin" set set-display-power DP-4 off
"$bin" set set-display confirm
has "$(screens)" '"pending":null'
"$bin" set set-display-mode DP-3 1920x1080@74.973
has "$(screens)" '"mode":"1920x1080@74.973"'
has "$(screens)" '"output":"DP-3"}'
if err=$("$bin" set set-display-rotation DP-3 90 2>&1); then fail "a second change while one waits"; fi
has "$err" "waits to be confirmed"
"$bin" set set-display revert
case "$(screens)" in *'"mode":"1920x1080@74.973","model"'*) fail "the resolution did not go back" ;; esac
has "$(screens)" '"pending":null'
FILI_SETTINGS_CONFIRM_SECONDS=1 "$bin" set set-display-rotation DP-3 90
has "$(screens)" '"transform":"90"'
sleep 2
case "$(screens)" in *'"transform":"90"'*) fail "the rotation did not go back by itself" ;; esac
FILI_SETTINGS_CONFIRM_SECONDS=1 "$bin" set set-display-rotation DP-3 180
"$bin" set set-display confirm
sleep 2
has "$(screens)" '"transform":"180"'
"$bin" set set-display-power DP-3 off
"$bin" set set-display confirm
if err=$("$bin" set set-display-power eDP-1 off 2>&1); then fail "the last screen was turned off"; fi
has "$err" "last screen"
# A connector with a screen that niri has no output for
mkdir -p "$FAKE_STATE/drm/card1-DP-7"
echo connected > "$FAKE_STATE/drm/card1-DP-7/status"
has "$(FILI_SETTINGS_DRM="$FAKE_STATE/drm" screens)" '"name":"DP-7","on":false,"undetected":true'
# Appearance: removing the tweaks; Defaults: a program typed as a command
"$bin" set set-theme-reset tweaks
has "$(cat "$FAKE_STATE/calls")" "fili-theme reset"
"$bin" set set-default-command "$(printf 'browser\tfirefox --private-window\tPrivate')"
has "$("$bin" get defaults)" '"app":"firefox---private-window.desktop"'
"$bin" set set-editor-command "$(printf 'krita\tKrita')"
has "$("$bin" get defaults)" '"id":"krita.desktop","name":"Krita"'
has "$("$bin" get network)" '"connected":true,"known":false,"security":"open","signal":50,"ssid":"Café de la gare"'
has "$("$bin" get firewall)" '"loaded":false,"missing":[],"mode":"strict","off":true'
"$bin" set set-bluetooth-device forget AA:00:00:00:00:01
has "$("$bin" get bluetooth)" '"devices":[]'

: > "$FAKE_STATE/calls"
for bad in "set-volume output 200" "set-sound-output @DEFAULT@" "set-bluetooth-device connect 00:11" "set-keyboard fr;us" \
    "set-display-scale eDP-1 9" "set-display-mode DP-3 auto" "set-display-layout DP-3 0" "set-display-power DP-3 toggle" "set-wifi connect -x" "set-firewall unload" "set-firewall-mode paranoid"; do
    # shellcheck disable=SC2086
    if "$bin" set $bad 2>/dev/null; then fail "accepted: $bad"; fi
done
[ ! -s "$FAKE_STATE/calls" ] || fail "a refused value ran: $(cat "$FAKE_STATE/calls")"
if err=$("$bin" set set-bluetooth-device connect AA:00:00:00:00:09 2>&1); then fail "an unreachable device connected"; fi
has "$err" "could not connect AA:00:00:00:00:09"
if err=$("$bin" set set-keyboard zz 2>&1); then fail "an unknown layout was set"; fi
has "$err" "unknown keyboard layout: zz"

# Appearance: the font and the icons; Displays: brightness and night light; Keyboard: the light of the keys
has "$("$bin" get appearance)" '"fonts":["DejaVu Sans","Inter","Jost"]'
has "$("$bin" get appearance)" '"icons":"theme"'
has "$("$bin" get displays)" '"brightness":16'
has "$("$bin" get displays)" '"night":"auto"'
has "$("$bin" get keyboard)" '"backlight":20'
"$bin" set set-font "DejaVu Sans"
"$bin" set set-app-icons original
"$bin" set set-brightness 55
"$bin" set set-night-light on
"$bin" set set-keyboard-backlight 0
has "$(cat "$FAKE_STATE/font")" 'DejaVu Sans'
has "$("$bin" get appearance)" '"icons":"original"'
has "$("$bin" get displays)" '"brightness":55'
has "$("$bin" get displays)" '"night":"on"'
has "$("$bin" get keyboard)" '"backlight":0'
for bad in "set-brightness 0" "set-night-light toggle" "set-keyboard-backlight 300" "set-app-icons blue"; do
    # shellcheck disable=SC2086
    if "$bin" set $bad 2>/dev/null; then fail "accepted: $bad"; fi
done

# An older bar-toggle (no `night get`) is never asked: it would take the question for a click
mkdir -p "$FAKE_STATE/oldbin"
for p in "$here"/bin/*; do [ "$(basename "$p")" = bar-toggle ] || ln -s "$p" "$FAKE_STATE/oldbin/"; done
printf '#!/bin/sh\necho "bar-toggle $*" >> "$FAKE_STATE/calls"\n' > "$FAKE_STATE/oldbin/bar-toggle"; chmod +x "$FAKE_STATE/oldbin/bar-toggle"
: > "$FAKE_STATE/calls"
has "$(PATH="$FAKE_STATE/oldbin:/usr/bin:/bin" "$bin" get displays)" '"night":"old"'
if grep -q "bar-toggle night" "$FAKE_STATE/calls"; then fail "an older bar-toggle was asked for the night light"; fi

# A command that is not installed is named, never taken for what it reads (no sound server, no controller)
mkdir -p "$FAKE_STATE/nobin"
for p in "$here"/bin/*; do [ "$(basename "$p")" = fili-sound ] || ln -s "$p" "$FAKE_STATE/nobin/"; done
for c in sh cat mkdir basename printf dirname; do ln -sf "$(command -v "$c")" "$FAKE_STATE/nobin/$c"; done
has "$(PATH="$FAKE_STATE/nobin" "$bin" get sound)" '"missing":["fili-sound"]'
# Panes declared by applications (shell/settings/<id>.toml): read, changed, a bad value runs nothing, one's own wins
export XDG_CONFIG_HOME="$HOME/.config" XDG_DATA_HOME="$HOME/.local/share" XDG_DATA_DIRS="$FAKE_STATE/none"
mkdir -p "$XDG_DATA_HOME/filigrane/shell/settings"
cp "$here/manifests/good/demo.toml" "$XDG_DATA_HOME/filigrane/shell/settings/"
has "$("$bin" get demo)" '"rows":{"keymap":"default","ok":"on","row-4":null,"spare":"off"}'
has "$("$bin" get demo)" '"items":{"modules":[{"group":"left","id":"clock","label":"Clock","on":true}'
"$bin" set set:demo.spare on
"$bin" set set:demo.keymap mac
"$bin" set set:demo.modules clock off
"$bin" set set:demo.modules news up
"$bin" set set:demo.reset ""
has "$(cat "$FAKE_STATE/calls")" "fili-demo spare on"
has "$(cat "$FAKE_STATE/calls")" "fili-demo disable clock"
has "$(cat "$FAKE_STATE/calls")" "fili-demo step news -1"
has "$(cat "$FAKE_STATE/calls")" "fili-demo reset"
has "$("$bin" get demo)" '"keymap":"mac"'
has "$("$bin" get demo)" '"spare":"on"'
: > "$FAKE_STATE/calls"
for bad in "set:demo.keymap tmux" "set:demo.spare maybe" "set:demo.modules clock;rm on" "set:demo.modules clock nothing" "set:demo.nothing on" "set:other.spare on"; do
    # shellcheck disable=SC2086
    if "$bin" set $bad 2>/dev/null; then fail "set $bad was accepted"; fi
done
[ ! -s "$FAKE_STATE/calls" ] || fail "a refused value ran: $(cat "$FAKE_STATE/calls")"
# One's own manifest wins over the application's, and a manifest named like a pane of the window takes its place
mkdir -p "$XDG_CONFIG_HOME/filigrane/settings"
sed 's/^name = "Demo"/name = "Mine"/' "$here/manifests/good/demo.toml" > "$XDG_CONFIG_HOME/filigrane/settings/updates.toml"
has "$("$bin" get updates)" '"rows":{"keymap":"mac"'
# The page names of the shell's old Settings window reach the panes that replaced them
cp "$XDG_CONFIG_HOME/filigrane/settings/updates.toml" "$XDG_CONFIG_HOME/filigrane/settings/aeroport.toml"
has "$("$bin" get term)" '"rows":{"keymap":"mac"'
for f in "$here"/manifests/good/*.toml; do "$bin" lint "$f" || fail "lint refused $f"; done
for f in "$here"/manifests/bad/*.toml; do if "$bin" lint "$f" 2>/dev/null; then fail "lint accepted $f"; fi; done
echo "tests/commands.sh: ok"
