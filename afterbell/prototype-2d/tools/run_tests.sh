#!/usr/bin/env bash
# Run the automated test suite headless. Extra args are passed to the runner,
# e.g. tools/run_tests.sh --filter=test_player
set -uo pipefail
cd "$(dirname "$0")/../game"
godot --headless --import >/dev/null 2>&1
godot --headless res://tests/run_tests.tscn -- "$@" 2>&1 | grep -vE "^\s*$|audio driver|ALSA|alsa|dummy driver|audio_server|init_output_device|Godot Engine v"
exit "${PIPESTATUS[0]}"
