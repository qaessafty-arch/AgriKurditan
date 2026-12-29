#!/bin/bash
# env_benchmark.sh OUT_DIR PROFILE [args...]
#   PROFILE: pc-cinematic (ultra, Forward+) | pc (high, Forward+) |
#            android-flagship (high, Mobile) | android-high (medium, Mobile)  | android-performance (low, Mobile)
#   args go to tests/tools/env_benchmark.gd, e.g. --only=meadow,forest --walk=12
# The same views every time, one picture each, and a BENCH line with the
# draw calls, triangles, frame times and video memory. Frame times from a
# machine without a graphics card only compare with that machine's own.
set -e
GAME="$(cd "$(dirname "$0")/../game" && pwd)"
OUT="$1"; PROFILE="$2"; shift 2
mkdir -p "$OUT"; OUT="$(cd "$OUT" && pwd)"
case "$PROFILE" in
	pc-cinematic) SET="--quality=ultra"; M=forward_plus ;;
	pc) SET="--quality=high"; M=forward_plus ;;
	android-flagship) SET="--quality=high --phone=1"; M=mobile ;;
	android-high) SET="--quality=medium --phone=1"; M=mobile ;;
	android-performance) SET="--quality=low --phone=1"; M=mobile ;;
	*) echo "unknown profile: $PROFILE" >&2; exit 2 ;;
esac
RES="${RES:-960x540}"
RUN=(godot --path "$GAME" --rendering-method $M --rendering-driver vulkan --resolution "$RES" res://tests/tools/env_benchmark.tscn -- "--out=$OUT" $SET "$@")
if [ -z "$DISPLAY" ]; then RUN=(xvfb-run -a -s "-screen 0 ${RES}x24" "${RUN[@]}"); fi
timeout "${LIMIT:-600}" "${RUN[@]}" 2>&1 | grep -E '^BENCH|SCRIPT ERROR|SHADER ERROR' | tee "$OUT/bench.txt"
