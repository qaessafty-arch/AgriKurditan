#!/bin/bash
# world_server.sh [ADDRESS]   PROTOTYPE: the two region servers of the Rojan
# map on this computer (UDP 24731 and 24732), which hand players on to each
# other at ADDRESS (default 127.0.0.1). The game does not use them yet.
# Ctrl+C stops both.
GAME="$(cd "$(dirname "$0")/../game" && pwd)"; AT="${1:-127.0.0.1}"
run() { godot --headless --path "$GAME" res://scenes/world_server/world_server.tscn -- "$@" & }
run --region=rojan_west --port=24731 --door=rojan_east,$AT,24732
sleep 2    # the first start makes the secret both share
run --region=rojan_east --port=24732 --door=rojan_west,$AT,24731
trap 'kill $(jobs -p)' INT TERM
wait
