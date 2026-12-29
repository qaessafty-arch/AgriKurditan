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
	Engine.max_fps = 0          # the game's own limit came with its settings
	OS.low_processor_usage_mode_sleep_usec = 1     # with no window every frame sleeps this long
	for p in at:
		rj.player.teleport_to(rj.terrain.ground(p) + Vector3.UP * 0.2)
		for i in 240:
			await get_tree().process_frame
		var folk := rj.settlements.find_children("*", "RojanFolk", true, false).filter(func(f: RojanFolk) -> bool: return f.visible)
		var n := 0
		for f: RojanFolk in folk:
			n += f.people.size()
		var with_them := await _mean()
		if "--parts" in OS.get_cmdline_user_args():
			await _parts(folk, with_them)
		for f: RojanFolk in folk:
			f.process_mode = Node.PROCESS_MODE_DISABLED
		var without := await _mean()
		for f: RojanFolk in folk:
			f.process_mode = Node.PROCESS_MODE_INHERIT
		print("CROWD at %s: %d people, %.2f ms a frame, %.2f without them" % [p, n, with_them, without])
	get_tree().quit()


## What each kind of thing in the people costs, by stopping it alone.
func _parts(folk: Array, all: float) -> void:
	var kinds := {"RojanFolk": folk, "models": [], "trees": [], "modifiers": [], "bodies": [], "sight": []}
	for f: RojanFolk in folk:
		for n in f.find_children("*", "Node", true, false):
			if n is CharacterModel:
				kinds.models.append(n)
			elif n is AnimationMixer:
				kinds.trees.append(n)
			elif n is SkeletonModifier3D:
				kinds.modifiers.append(n)
			elif n is CollisionObject3D:
				kinds.bodies.append(n)
	for k: String in kinds:
		var list: Array = kinds[k]
		var were := list.map(func(n: Node) -> Variant: return n.active if n is SkeletonModifier3D or n is AnimationMixer else n.is_processing())
		for n: Node in list:
			if n is SkeletonModifier3D or n is AnimationMixer:
				n.active = false
			else:
				n.set_process(false)
		print("  without %s (%d): %.2f ms less" % [k, list.size(), all - await _mean()])
		for i in list.size():
			if list[i] is SkeletonModifier3D or list[i] is AnimationMixer:
				list[i].active = were[i]
			else:
				list[i].set_process(were[i])


func _mean() -> float:
	for i in 10:
		await get_tree().process_frame
	var t := Time.get_ticks_usec()
	for i in 120:
		await get_tree().process_frame
	return (Time.get_ticks_usec() - t) / 120000.0
