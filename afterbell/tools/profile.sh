#!/bin/bash
# profile.sh OUTDIR — scene cost of every open region at every quality
# preset (low to ultra), rendered with the Mobile renderer under Xvfb (software Vulkan).
# Prints a markdown table of draw calls, primitives, visible objects, nodes
# and memory. These counts are what the scene asks of the GPU, and carry
# over to a phone; timings from a software renderer do not, so none are
# reported. Each region is shot from its spawn looking at the village.
set -e
OUT="${1:-/tmp/afterbell_profile}"
mkdir -p "$OUT"
HERE="$(cd "$(dirname "$0")" && pwd)"
echo "| Region | Quality | Draw calls | Primitives | Objects | Nodes | Static MB | Video MB | Creatures |"
echo "|---|---|---|---|---|---|---|---|---|"
for region in ash greece echo frost; do
	for q in low medium high ultra; do
		line=$("$HERE/screenshot.sh" "$OUT/${region}_${q}.png" 1280x720 --scene=res://scenes/region/region.tscn \
			--region=$region --quality=$q --frames=90 --hour=11 --weather=clear --perf 2>&1 | grep '^PERF' | tr '\n' ' ')
		dc=$(sed -n 's/.*draw_calls=\([0-9]*\).*/\1/p' <<<"$line")
		pr=$(sed -n 's/.*primitives=\([0-9]*\).*/\1/p' <<<"$line")
		ob=$(sed -n 's/.*objects=\([0-9]*\).*/\1/p' <<<"$line")
		no=$(sed -n 's/.*nodes=\([0-9]*\).*/\1/p' <<<"$line")
		sm=$(sed -n 's/.*static_mb=\([0-9.]*\).*/\1/p' <<<"$line")
		vm=$(sed -n 's/.*video_mb=\([0-9.]*\).*/\1/p' <<<"$line")
		cr=$(sed -n 's/.*creatures=\([0-9]*\).*/\1/p' <<<"$line")
		echo "| $region | $q | $dc | $pr | $ob | $no | $sm | $vm | $cr |"
	done
done
