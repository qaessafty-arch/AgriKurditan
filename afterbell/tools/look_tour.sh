#!/bin/bash
# look_tour.sh OUTDIR [--quality=high] [--only=village,interior]
# One load of the Rojan map, one picture per fixed view (tests/tools/look_tour.gd),
# to compare the look before and after a change. Counts are the scene's cost;
# a software renderer's timings mean nothing and are not printed.
# The first line names the renderer: it must be "Vulkan ... Forward Mobile".
# On "OpenGL" the colours are not the game's (install mesa-vulkan-drivers).
set -e
GAME="$(cd "$(dirname "$0")/../game" && pwd)"
OUT="$1"; shift
mkdir -p "$OUT"
godot --headless --path "$GAME" --import >/dev/null 2>&1
timeout 1700 xvfb-run -a -s "-screen 0 1280x720x24" godot --path "$GAME" --rendering-method mobile --rendering-driver vulkan --resolution 1280x720 \
	res://tests/tools/look_tour.tscn -- --out="$OUT" "$@" 2>&1 | grep -E '^TOUR|^Vulkan|^OpenGL|SCRIPT ERROR|SHADER ERROR|^ERROR|at: ' || true
