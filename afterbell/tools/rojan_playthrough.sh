#!/bin/bash
# rojan_playthrough.sh [OUTDIR]: a scripted player walks the Rojan map's
# routes headless (tests/tools/rojan_playthrough.gd says which), the parts
# side by side, three at a time. Exits 1 when a route is not reached.
# Uses its own save folder in OUTDIR, never the real one.
GAME="$(cd "$(dirname "$0")/../game" && pwd)"
OUT="${1:-/tmp/rojan_playthrough}"
mkdir -p "$OUT/data"
godot --headless --path "$GAME" --import >/dev/null 2>&1
export GAME OUT
printf '%s\n' trail square meadow moves mission medicine fort climb rides | xargs -P 3 -I{} sh -c \
	'XDG_DATA_HOME="$OUT/data/{}" timeout 280 godot --headless --path "$GAME" res://tests/tools/rojan_playthrough.tscn -- {} >"$OUT/{}.log" 2>&1'
BAD=$?
grep -hE "^PLAY|SCRIPT ERROR|Parse Error" "$OUT"/*.log
[ "$(grep -lE '^PLAY' "$OUT"/*.log | wc -l)" -eq 9 ] || { echo "a part did not finish"; BAD=1; }
exit $BAD
