# Shared by the fake programs: the value of a key in $FAKE_STATE (a default when never set), and its change. Every call
# is also written to $FAKE_STATE/calls, for tests/commands.sh.
: "${FAKE_STATE:?FAKE_STATE must name a scratch folder}"
mkdir -p "$FAKE_STATE"
echo "$(basename "$0") $*" >> "$FAKE_STATE/calls"
get() { if [ -f "$FAKE_STATE/$1" ]; then cat "$FAKE_STATE/$1"; else echo "$2"; fi; }
put() { printf '%s\n' "$2" > "$FAKE_STATE/$1"; }
