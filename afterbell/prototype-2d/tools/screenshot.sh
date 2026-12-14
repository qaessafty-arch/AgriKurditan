#!/usr/bin/env bash
# Render a screenshot of the game under a virtual display.
# Usage: tools/screenshot.sh OUT.png [WIDTHxHEIGHT] [-- runner args...]
set -euo pipefail
OUT="$1"; shift
RES="${1:-1600x720}"; [ $# -gt 0 ] && shift
[ "${1:-}" = "--" ] && shift
cd "$(dirname "$0")/../game"
xvfb-run -a -s "-screen 0 2560x1440x24" godot --rendering-driver opengl3 --resolution "$RES" \
  res://tests/tools/shot_runner.tscn -- --out="$OUT" "$@" 2>&1 | grep -vE "^\s*$" | tail -5
