#!/bin/bash
# face_sheet.sh OUT.jpg [--sex=woman] [--view=front|turned|side] [--bare] ...
# The fitting room's faces side by side (tests/tools/face_sheet.gd).
GAME="$(cd "$(dirname "$0")/../game" && pwd)"
OUT="$(realpath -m "${1:?a .jpg to write}")"; shift
timeout 170 xvfb-run -a -s "-screen 0 700x800x24" godot --path "$GAME" --rendering-method "${METHOD:-mobile}" \
	--resolution 600x720 res://tests/tools/face_sheet.tscn -- --out="$OUT" "$@" 2>&1 | grep -E "SHEET|SHADER|ERROR|Error|at:"
