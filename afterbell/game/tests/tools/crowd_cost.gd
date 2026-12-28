extends Node
## What a crowd costs the processor, without a picture:
##   godot --headless --path game res://tests/tools/crowd_cost.tscn -- [--phone=1] [--at=x,z ...]
## Prints the mean time of a frame's script and animation work with the
## place's people out, and with them put away. A PC's number, only good for
## comparing two builds or two places on the same machine.
func _ready() -> void:
	var at: Array[Vector2] = []
	for a in OS.get_cmdline_user_args():
		if a == "--phone=1":
			Settings.as_phone = true
			Settings.set_value("graphics/quality", "medium", false)
		if a.begins_with("--at="):
			var q := a.trim_prefix("--at=").split(",")
			at.append(Vector2(float(q[0]), float(q[1])))
	Engine.max_fps = 100000
	RojanSave.on = false
	Campaign.new_campaign()
	Campaign.world.hour = 10.0
	var rj: Rojan = (load(Rojan.SCENE_PATH) as PackedScene).instantiate()
	add_child(rj)
	await get_tree().process_frame
	while rj.forces == null or rj.settlements == null:
		await get_tree().process_frame
	for p in at:
		rj.player.teleport_to(rj.terrain.ground(p) + Vector3.UP * 0.2)
		for i in 240:
			await get_tree().process_frame
		var folk := rj.settlements.find_children("*", "RojanFolk", true, false).filter(func(f: RojanFolk) -> bool: return f.visible)
		var n := 0
		for f: RojanFolk in folk:
			n += f.people.size()
		var with_them := await _mean()
		for f: RojanFolk in folk:
			f.process_mode = Node.PROCESS_MODE_DISABLED
		var without := await _mean()
		for f: RojanFolk in folk:
			f.process_mode = Node.PROCESS_MODE_INHERIT
		print("CROWD at %s: %d people, %.2f ms a frame, %.2f without them" % [p, n, with_them, without])
	get_tree().quit()


func _mean() -> float:
	for i in 10:
		await get_tree().process_frame
	var t := Time.get_ticks_usec()
	for i in 120:
		await get_tree().process_frame
	return (Time.get_ticks_usec() - t) / 120000.0
