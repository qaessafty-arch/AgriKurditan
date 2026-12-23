#!/bin/bash
# rojan_net_smoke.sh: a real two-process co-op session on the Rojan map
# (docs/ROJAN.md, Stage 4): a Peshmerga host and a Varn Militia client over
# ENet on localhost. Then a second
# session of two Peshmerga who play the first mission together. Prints both logs' results.
GAME="$(cd "$(dirname "$0")/../game" && pwd)"
OUT="${1:-/tmp}"
mkdir -p "$OUT"
godot --headless --path "$GAME" --import >/dev/null 2>&1
BAD=0
for MODE in "" "--friends"; do
	N="rojan_net$( [ -n "$MODE" ] && echo _friends )"
	godot --headless --path "$GAME" res://tests/tools/rojan_net_smoke.tscn -- --role=host $MODE >"$OUT/${N}_host.log" 2>&1 &
	HOST=$!
	godot --headless --path "$GAME" res://tests/tools/rojan_net_smoke.tscn -- --role=client $MODE >"$OUT/${N}_client.log" 2>&1
	C=$?
	wait $HOST
	H=$?
	grep -hE "RNET_|SCRIPT ERROR|Parse Error" "$OUT/${N}_host.log" "$OUT/${N}_client.log"
	echo "host exit=$H client exit=$C"
	[ $H -eq 0 ] && [ $C -eq 0 ] || BAD=1
done
exit $BAD
