#!/bin/bash
# net_smoke.sh: a real two-process co-op session over ENet on localhost.
# Starts a headless host and a headless client, prints both logs' results.
GAME="$(cd "$(dirname "$0")/../game" && pwd)"
OUT="${1:-/tmp}"
mkdir -p "$OUT"
godot --headless --path "$GAME" --import >/dev/null 2>&1
godot --headless --path "$GAME" res://tests/tools/net_smoke.tscn -- --role=host >"$OUT/net_host.log" 2>&1 &
HOST=$!
godot --headless --path "$GAME" res://tests/tools/net_smoke.tscn -- --role=client >"$OUT/net_client.log" 2>&1
C=$?
wait $HOST
H=$?
grep -hE "NET_|SCRIPT ERROR|Parse Error" "$OUT/net_host.log" "$OUT/net_client.log"
echo "host exit=$H client exit=$C"
[ $H -eq 0 ] && [ $C -eq 0 ]
