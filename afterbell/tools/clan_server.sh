#!/bin/bash
# clan_server.sh [--port=24721] [--folder=DIR]   Keeps clans for the players
# who connect to this computer: no window, no player. Stop it with Ctrl+C;
# everything confirmed is already on disk. A packaged game does the same:
#   NULL-METHOLOGY.exe --headless res://scenes/clan_server/clan_server.tscn -- --port=24721
# Open the UDP port only to people you know: the wire is not encrypted yet.
GAME="$(cd "$(dirname "$0")/../game" && pwd)"
exec godot --headless --path "$GAME" res://scenes/clan_server/clan_server.tscn -- "$@"
