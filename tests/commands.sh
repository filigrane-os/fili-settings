#!/bin/sh
# `fili-settings get` and `set` against the fake programs of tests/bin: each change runs the command that owns the
# setting, a bad value runs nothing, a refused change says why. Usage: sh tests/commands.sh BINARY
set -eu
bin=$(realpath "$1")
here=$(cd "$(dirname "$0")" && pwd)
FAKE_STATE=$(mktemp -d)
export FAKE_STATE PATH="$here/bin:$PATH" FILI_SETTINGS_POWER_SUPPLY="$here/power_supply"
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

: > "$FAKE_STATE/calls"
if "$bin" set set-idle ac 1 2 2>/dev/null; then fail "a short idle value was accepted"; fi
if "$bin" set set-theme 'x;y' 2>/dev/null; then fail "a theme with a ; was accepted"; fi
[ ! -s "$FAKE_STATE/calls" ] || fail "a refused value ran: $(cat "$FAKE_STATE/calls")"

echo test > "$FAKE_STATE/refuse"
if err=$("$bin" set set-update-channel test 2>&1); then fail "a refused channel succeeded"; fi
has "$err" "the channel of the packages was not changed"
echo "tests/commands.sh: ok"
