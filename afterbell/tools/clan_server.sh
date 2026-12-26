#!/bin/bash
# clan_server.sh [--port=24721] [--folder=DIR]   Keeps clans for the players
# who connect to this computer: no window, no player. Stop it with Ctrl+C;
# everything confirmed is already on disk. From a packaged game,
# use Clans > Start here (starting its server scene directly is not tried).
# The wire is encrypted, but nobody moderates: open the UDP port only to
# people you know.
GAME="$(cd "$(dirname "$0")/../game" && pwd)"
exec godot --headless --path "$GAME" res://scenes/clan_server/clan_server.tscn -- "$@"
