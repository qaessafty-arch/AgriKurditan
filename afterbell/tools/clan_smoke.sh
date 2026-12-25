#!/bin/bash
# clan_smoke.sh [OUT] [PLAYERS]: a clan server and many players in separate
# processes, over a slow and lossy line (net_delay.py). The server is killed
# while clans are being changed, started again, and must know everything it
# had confirmed. About a minute.
HERE="$(cd "$(dirname "$0")" && pwd)"; GAME="$HERE/../game"
OUT="${1:-$(mktemp -d)}"; N="${2:-60}"; PORT=24791; LINE=24792
mkdir -p "$OUT"; DATA="$(mktemp -d)"
godot --headless --path "$GAME" --import >/dev/null 2>&1
server() { godot --headless --path "$GAME" res://scenes/clan_server/clan_server.tscn -- --port=$PORT --folder="$DATA/server" >>"$OUT/clan_server.log" 2>&1 & SERVER=$!; }
players() { XDG_DATA_HOME="$DATA/players" timeout 120 godot --headless --path "$GAME" res://tests/tools/clan_smoke.tscn -- --part=$1 --players=$N --port=$LINE >"$OUT/clan_part$1.log" 2>&1; }
: >"$OUT/clan_server.log"
python3 -I "$HERE/net_delay.py" $LINE $PORT --ms=60 --jitter=20 --loss=2 & DELAY=$!
server
players 1 & P=$!
for _ in $(seq 1200); do grep -q CLAN_KILL_ME "$OUT/clan_part1.log" 2>/dev/null && break; kill -0 $P 2>/dev/null || break; sleep 0.1; done
sleep 3; kill -9 $SERVER; wait $SERVER 2>/dev/null
wait $P; A=$?
server
players 2; B=$?
kill $SERVER $DELAY; wait $SERVER $DELAY 2>/dev/null
grep -hE "^CLAN|SCRIPT ERROR|Parse Error" "$OUT"/clan_part[12].log; grep -E "ready|for each|ERROR" "$OUT/clan_server.log"
echo "part 1 exit=$A part 2 exit=$B logs: $OUT"
[ $A -eq 0 ] && [ $B -eq 0 ] && ! grep -q "SCRIPT ERROR" "$OUT"/clan_*.log
