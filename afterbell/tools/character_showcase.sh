#!/bin/bash
# character_showcase.sh OUT [--who=..] [--light=..] [--views=..] [--gun=..]
# Pictures of Rojan's fighters in a studio and under the open sky
# (tests/tools/character_showcase.gd). METHOD=forward_plus for Windows' look.
GAME="$(cd "$(dirname "$0")/../game" && pwd)"
OUT="${1:?an output folder}"; shift
mkdir -p "$OUT"
timeout 110 xvfb-run -a -s "-screen 0 1000x1000x24" godot --path "$GAME" --rendering-method "${METHOD:-mobile}" \
	--resolution "${SIZE:-800x900}" res://tests/tools/character_showcase.tscn -- --out="$OUT" "$@" 2>&1 | grep -E "SHOWCASE|SCRIPT ERROR|Parse Error"
