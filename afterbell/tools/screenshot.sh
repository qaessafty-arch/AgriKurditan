#!/bin/bash
# screenshot.sh OUT.png WxH [runner args...]   e.g. --scene=res://... --frames=60 --portrait
set -e
GAME="$(cd "$(dirname "$0")/../game" && pwd)"
OUT="$1"; SIZE="$2"; shift 2
godot --headless --path "$GAME" --import >/dev/null 2>&1
W=${SIZE%x*}; H=${SIZE#*x}
xvfb-run -a -s "-screen 0 ${W}x${H}x24" godot --path "$GAME" --rendering-method mobile --rendering-driver vulkan --resolution "${W}x${H}" res://tests/tools/shot.tscn -- --out="$OUT" "$@" 2>&1 | grep -vE 'ALSA|^$|Godot Engine|Vulkan|vulkan|^\s+at:' || true
