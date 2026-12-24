extends Node
## A clan server by itself, no window and no player:
##   godot --headless res://scenes/clan_server/clan_server.tscn -- --port=24721 --folder=user://clans/server
## or a packaged game started the same way (tools/clan_server.sh).


func _ready() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	Engine.max_fps = 60
	var server := ClanServer.new()
	server.name = "ClanServer"
	add_child(server)
	server.log_to = func(t: String) -> void: print("CLANS ", t)
	var port := int(args.get("port", ClanLink.PORT))
	var err := server.start(port, str(args.get("folder", "user://clans/server")))
	if err != OK:
		printerr("CLANS cannot start on UDP %d: %s" % [port, error_string(err)])
		get_tree().quit(1)
		return
	print("CLANS ready on UDP %d: %d clans, %d players known" % [port, server.store.clans.size(), server.store.accounts.size()])
