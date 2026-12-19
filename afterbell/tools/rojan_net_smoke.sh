#!/bin/bash
# rojan_net_smoke.sh: a real two-process co-op session on the Rojan map
# (docs/ROJAN.md, Stage 4): a Peshmerga host and a Varn Militia client over
# ENet on localhost. Prints both logs' results.
GAME="$(cd "$(dirname "$0")/../game" && pwd)"
OUT="${1:-/tmp}"
mkdir -p "$OUT"
godot --headless --path "$GAME" --import >/dev/null 2>&1
godot --headless --path "$GAME" res://tests/tools/rojan_net_smoke.tscn -- --role=host >"$OUT/rojan_net_host.log" 2>&1 &
HOST=$!
godot --headless --path "$GAME" res://tests/tools/rojan_net_smoke.tscn -- --role=client >"$OUT/rojan_net_client.log" 2>&1
C=$?
wait $HOST
H=$?
grep -hE "RNET_|SCRIPT ERROR|Parse Error" "$OUT/rojan_net_host.log" "$OUT/rojan_net_client.log"
echo "host exit=$H client exit=$C"
[ $H -eq 0 ] && [ $C -eq 0 ]
