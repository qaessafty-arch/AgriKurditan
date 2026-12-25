extends Node
## One region's server by itself (tools/world_server.sh):
##   -- --region=rojan_west --port=24731 --folder=DIR --secret=FILE --door=rojan_east,127.0.0.1,24732

var _server: WorldServer


func _ready() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	Engine.max_fps = 60
	_server = WorldServer.new()
	_server.name = "WorldServer"
	add_child(_server)
	var door := str(args.get("door", "")).split(",")
	if door.size() == 3:
		_server.next_doors[door[0]] = [door[1], int(door[2])]
	_server.begin_by_border = args.has("begin-by-border")
	var region := str(args.get("region", "rojan_west"))
	var port := int(args.get("port", WorldServer.PORT))
	var err := _server.start(region, port, str(args.get("folder", "user://world/" + region)), str(args.get("secret", "user://world/secret")))
	if err != OK:
		printerr("WORLD cannot start %s on UDP %d: %s" % [region, port, error_string(err)])
		get_tree().quit(1)
		return
	print("WORLD ready: %s on UDP %d, %d players known" % [region, port, _server.store.players.size()])
	var t := Timer.new()
	t.wait_time = 5.0
	t.timeout.connect(_figures)
	add_child(t)
	t.start()


func _figures() -> void:
	var t := _server.traffic(5.0)
	var n := _server.online().size()
	if n > 0:
		print("WORLD %s: %d online, %.1f KB/s out, %.1f KB/s in, %.0f bytes/s down to each, slowest round %.1f ms, %.0f MB, %s" % [_server.region, n,
			t.x / 1024.0, t.y / 1024.0, t.x / n, _server.slowest, OS.get_static_memory_usage() / 1048576.0, _server.counts])
	_server.slowest = 0.0
