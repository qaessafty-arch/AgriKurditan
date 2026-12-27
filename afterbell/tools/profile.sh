#!/bin/bash
# profile.sh OUTDIR — scene cost of the Rojan map's start at every quality
# preset (low to ultra), rendered with the Mobile renderer under Xvfb (software Vulkan).
# Prints a markdown table of draw calls, primitives, visible objects, nodes
# and memory. These counts are what the scene asks of the GPU, and carry
# over to a phone; timings from a software renderer do not, so none are
# reported. env_benchmark.sh measures more places the same way.
set -e
OUT="${1:-/tmp/afterbell_profile}"
mkdir -p "$OUT"
HERE="$(cd "$(dirname "$0")" && pwd)"
echo "| Quality | Draw calls | Primitives | Objects | Nodes | Static MB | Video MB |"
echo "|---|---|---|---|---|---|---|"
for q in low medium high ultra; do
	line=$("$HERE/screenshot.sh" "$OUT/rojan_${q}.png" 1280x720 --scene=res://scenes/rojan/rojan.tscn \
		--quality=$q --frames=90 --perf 2>&1 | grep '^PERF' | tr '\n' ' ')
	get() { sed -n "s/.*$1=\([0-9.]*\).*/\1/p" <<<"$line"; }
	echo "| $q | $(get draw_calls) | $(get primitives) | $(get objects) | $(get nodes) | $(get static_mb) | $(get video_mb) |"
done
