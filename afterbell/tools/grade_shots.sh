#!/bin/bash
# grade_shots.sh OUT_DIR PROFILE [args...]
#   PROFILE: pc-cinematic (ultra, Forward+) | pc (high, Forward+) |
#            android-high (medium, Mobile)  | android-performance (low, Mobile)
#   args go to tests/tools/grade_shots.gd, e.g. --only=forest --moods=day,night --chart
# Every kind of land in every light from the same cameras, and a GRADE line
# with what the picture measures (docs/GRADING.md).
set -e
GAME="$(cd "$(dirname "$0")/../game" && pwd)"
OUT="$1"; PROFILE="$2"; shift 2
mkdir -p "$OUT"; OUT="$(cd "$OUT" && pwd)"
case "$PROFILE" in
	pc-cinematic) SET="--quality=ultra"; M=forward_plus ;;
	pc) SET="--quality=high"; M=forward_plus ;;
	android-high) SET="--quality=medium --phone=1"; M=mobile ;;
	android-performance) SET="--quality=low --phone=1"; M=mobile ;;
	*) echo "unknown profile: $PROFILE" >&2; exit 2 ;;
esac
RES="${RES:-960x540}"
RUN=(godot --path "$GAME" --rendering-method $M --rendering-driver vulkan --resolution "$RES" res://tests/tools/grade_shots.tscn -- "--out=$OUT" $SET "$@")
if [ -z "$DISPLAY" ]; then RUN=(xvfb-run -a -s "-screen 0 ${RES}x24" "${RUN[@]}"); fi
timeout "${LIMIT:-600}" "${RUN[@]}" 2>&1 | grep -E '^GRADE|SCRIPT ERROR|SHADER ERROR' | tee "$OUT/grade.txt"
