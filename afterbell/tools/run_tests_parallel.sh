#!/bin/bash
# The whole suite in N processes at once (default 4), every test still run:
#   tools/run_tests_parallel.sh [N] [--seed=2 ...]
# Each process has its own user:// folder, so saves cannot collide. Prints
# the failures and each part's totals; exit 0 only when every part passed.
GAME="$(cd "$(dirname "$0")/../game" && pwd)"
N=4; [[ "$1" =~ ^[0-9]+$ ]] && { N="$1"; shift; }
OUT="$(mktemp -d)"
godot --headless --path "$GAME" --import >/dev/null 2>&1
pids=()
for i in $(seq 1 "$N"); do
	mkdir "$OUT/user$i"
	XDG_DATA_HOME="$OUT/user$i" godot --headless --fixed-fps 60 --path "$GAME" res://tests/run_tests.tscn -- --part="$i/$N" "$@" >"$OUT/part$i.log" 2>&1 &
	pids+=($!)
done
bad=0
for p in "${pids[@]}"; do wait "$p" || bad=1; done
for i in $(seq 1 "$N"); do
	grep -E "^  FAIL|^       test_|SCRIPT ERROR|Parse Error" "$OUT/part$i.log"
	echo "part $i/$N: $(grep -E '^[0-9]+ tests,' "$OUT/part$i.log" || echo 'did not finish')"
	grep -qE '^[0-9]+ tests,' "$OUT/part$i.log" || bad=1
done
echo "logs: $OUT"
exit $bad
