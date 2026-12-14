#!/bin/bash
# run_tests.sh [--filter=name]   Runs the headless test suite; exit 0 = pass.
GAME="$(cd "$(dirname "$0")/../game" && pwd)"
godot --headless --path "$GAME" --import >/dev/null 2>&1
godot --headless --path "$GAME" res://tests/run_tests.tscn -- "$@" 2>&1 | grep -vE '^$|Godot Engine|ALSA'
exit ${PIPESTATUS[0]}
