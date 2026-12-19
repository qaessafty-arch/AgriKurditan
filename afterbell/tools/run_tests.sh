#!/bin/bash
# run_tests.sh [--filter=name]   Runs the headless test suite; exit 0 = pass.
#
# Frames advance a fixed 1/60 s each (--fixed-fps 60), so a run does not
# depend on how busy the machine is and repeats exactly. REALTIME=1 runs
# on the wall clock instead, as a device does (slower, and timing-sensitive
# tests can vary).
GAME="$(cd "$(dirname "$0")/../game" && pwd)"
CLOCK=(--fixed-fps 60)
[ "${REALTIME:-0}" = "1" ] && CLOCK=()
godot --headless --path "$GAME" --import >/dev/null 2>&1
godot --headless "${CLOCK[@]}" --path "$GAME" res://tests/run_tests.tscn -- "$@" 2>&1 | grep -vE '^$|Godot Engine|ALSA'
exit ${PIPESTATUS[0]}
