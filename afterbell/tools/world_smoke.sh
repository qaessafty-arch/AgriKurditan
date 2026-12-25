#!/bin/bash
# world_smoke.sh [OUT] [PLAYERS]: walkers on two region servers in separate
# processes over a slow, lossy line; one server is killed and started again.
# About a minute and a half.
HERE="$(cd "$(dirname "$0")" && pwd)"; GAME="$HERE/../game"
OUT="${1:-$(mktemp -d)}"; N="${2:-80}"; mkdir -p "$OUT"; DATA="$(mktemp -d)"
godot --headless --path "$GAME" --import >/dev/null 2>&1
# server REGION PORT NEIGHBOUR ITS_DELAYED_PORT
server() { godot --headless --path "$GAME" res://scenes/world_server/world_server.tscn -- --region=$1 --port=$2 --folder="$DATA/$1" --secret="$DATA/secret" --door=$3,127.0.0.1,$4 --begin-by-border >>"$OUT/$1.log" 2>&1 & LAST=$!; }
: >"$OUT/rojan_west.log"; : >"$OUT/rojan_east.log"
python3 -I "$HERE/net_delay.py" 24763 24761 --ms=60 --jitter=20 --loss=2 & D1=$!
python3 -I "$HERE/net_delay.py" 24764 24762 --ms=60 --jitter=20 --loss=2 & D2=$!
server rojan_west 24761 rojan_east 24764; WEST=$LAST
sleep 3
server rojan_east 24762 rojan_west 24763; EAST=$LAST
XDG_DATA_HOME="$DATA/players" timeout 150 godot --headless --path "$GAME" res://tests/tools/world_smoke.tscn -- --west=24763 --east=24764 --players=$N >"$OUT/world_walkers.log" 2>&1 & P=$!
for _ in $(seq 1500); do grep -q WORLD_KILL_ME "$OUT/world_walkers.log" && break; kill -0 $P 2>/dev/null || break; sleep 0.1; done
kill -9 $EAST; wait $EAST 2>/dev/null
server rojan_east 24762 rojan_west 24763; EAST=$LAST
wait $P; R=$?
kill $WEST $EAST $D1 $D2; wait $WEST $EAST $D1 $D2 2>/dev/null
grep -hE "^WORLD|SCRIPT ERROR|Parse Error" "$OUT/world_walkers.log"; grep -hE "^WORLD|ERROR" "$OUT"/rojan_*.log
echo "exit=$R logs: $OUT"
[ $R -eq 0 ] && ! grep -q "SCRIPT ERROR" "$OUT"/rojan_*.log "$OUT/world_walkers.log"
