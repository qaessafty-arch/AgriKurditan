extends Node
## Pictures of the player's own land with a whole farm on it, on the real map:
##   xvfb-run … godot --path game res://tests/tools/land_tour.tscn -- --out=DIR [--quality=high|--touch=on] [--only=farm,page]

const FARM := [["yard_house", -14.0, -14.0, 0.25, 9], ["stable", 6.0, -20.0, 0.0, 9], ["clay_house", 22.0, -8.0, -0.7, 9], ["fold", 22.0, 9.0, -1.0, 9], ["well", 2.0, -7.0, 0.0, 9],
	["field", -22.0, 10.0, 0.1, 9], ["field", -9.0, 13.0, 0.1, 9], ["arbour", 8.0, 8.0, 0.6, 9], ["house", 4.0, 28.0, 2.9, 2], ["wall", -28.0, 0.0, 1.4, 9], ["wall", -28.8, 4.0, 1.4, 9]]
const VIEWS := {"farm": [Vector3(6, 3.4, 27), Vector3(-2, 1.0, -8)], "house": [Vector3(-8, 1.9, 3), Vector3(-14, 1.6, -12)], "stable": [Vector3(4, 1.7, -9), Vector3(6, 1.2, -20)],
	"fold": [Vector3(14, 2.3, 18), Vector3(22, 0.6, 8)], "field": [Vector3(-14, 2.0, 21), Vector3(-18, 0.4, 9)], "build": [Vector3(-3, 2.0, 20), Vector3(4, 1.2, 28)], "above": [Vector3(0, 30, 44), Vector3(0, 0, 0)]}


func _ready() -> void:
	var a := {"out": "/tmp", "quality": "high", "only": "", "hour": "11", "day": "1"}
	for s in OS.get_cmdline_user_args():
		var kv := s.trim_prefix("--").split("=", true, 1)
		a[kv[0]] = kv[1] if kv.size() > 1 else "1"
	Settings.set_value("graphics/quality", str(a.quality), false)
	if a.has("touch"):
		Settings.set_value("controls/touch_controls", "on", false)
	if a.has("phone"):
		Settings.as_phone = true
	Campaign.new_campaign()
	Campaign.world.hour = float(a.hour)
	Campaign.world.day = int(a.day)
	var rj := (load(Rojan.SCENE_PATH) as PackedScene).instantiate() as Rojan
	add_child(rj)
	while rj.building:
		await get_tree().process_frame
	var land := rj.land
	var t0 := Time.get_ticks_msec()
	var lap := func(w: String) -> void: print("SHOT t %s %.1f s mem %d MB" % [w, (Time.get_ticks_msec() - t0) / 1000.0, OS.get_static_memory_usage() / 1048576])
	lap.call("loaded")
	rj.weather_override = "clear"
	land.claim()
	for f: Array in ([] if a.has("bare") else FARM):
		var no := ""
		for k in 60:
			no = land.place(f[0], HomesteadRules.AT + Vector2(f[1], f[2]) + Vector2.from_angle(k * 2.4) * sqrt(k) * 0.7, f[3])
			if no == "":
				break
		if no != "":
			print("SHOT refused ", f[0], ": ", no)
			continue
		var i := land.things.size() - 1
		land.things[i].done = mini(int(f[4]), int(HomesteadRules.BUILDS[f[0]].work))
		if f[0] == "field":
			land.things[i].crop = "wheat" if f[1] < -15.0 else "greens"
			land.things[i].grown = 30.0 if f[1] < -15.0 else 14.0
		land.show_thing(i)
		lap.call(f[0])
	if not a.has("bare"):
		land.stock = {"sheep": 4, "goat": 2}
	land.herd.refresh()
	lap.call("herd")
	var want: PackedStringArray = str(a.only).split(",", false)
	var g := rj.terrain.ground(HomesteadRules.AT)
	rj.player.teleport_to(rj.terrain.ground(HomesteadRules.AT + Vector2(-2, 6)) + Vector3.UP * 0.1)
	await rj.chunks.build_all_now(g)
	lap.call("chunks")
	await rj.scatter.build_all_now(g)
	await rj.grass.build_all_now(g)
	await rj.trees.build_all_now(g)
	lap.call("woods")
	for v: String in VIEWS:
		if not want.is_empty() and not want.has(v):
			continue
		var c: Vector3 = VIEWS[v][0]
		var l: Vector3 = VIEWS[v][1]
		var p := HomesteadRules.AT
		await rj.shot_setup({"cam": "%f,%f,%f" % [p.x + c.x, c.y, p.y + c.z], "look": "%f,%f,%f" % [p.x + l.x, p.y + l.z, l.y], "at": "%f,%f" % [p.x - 2.0, p.y + 6.0]})
		if a.has("tally"):
			for part: String in ["Settlements", "Scatter", "Trees"]:
				for row: Array in preload("res://tests/tools/tri_count.gd").seen(rj.get_node(part), get_viewport().get_camera_3d()).slice(0, 14):
					print("SHOT ", part, " ", row)
		if a.has("hide"):       # what each kind of growth or stone costs
			for kind: String in str(a.hide).split(","):
				# by layer, so a cell rebuilt meanwhile is not held on to
				for n: GeometryInstance3D in rj.find_children(kind + "_*", "GeometryInstance3D", true, false):
					n.layers = 1 << 19
				get_viewport().get_camera_3d().cull_mask &= ~(1 << 19)
				for i in 3:
					await get_tree().process_frame
				await RenderingServer.frame_post_draw
				print("SHOT without %s: draws %d tris %d" % [kind, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)])
				for n: GeometryInstance3D in rj.find_children(kind + "_*", "GeometryInstance3D", true, false):
					n.layers = 1
		if a.has("parts"):       # what each part of the world costs in this view
			for n in rj.get_children():
				if n is Node3D and n.visible and not n is Player:
					n.visible = false
					for i in 3:
						await get_tree().process_frame
					await RenderingServer.frame_post_draw
					print("SHOT without %s: draws %d tris %d" % [n.name, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)])
					n.visible = true
		await _shot(a.out, v, int(a.get("wait", "16")))
	if want.is_empty() or want.has("page"):
		var page := HomesteadPanel.open(land)
		rj.hud.visible = true
		await _shot(a.out, "page", 6)
		page.close()
	if want.is_empty() or want.has("plan"):
		if rj._shot_camera:
			rj._shot_camera.queue_free()
			rj._shot_camera = null
		rj.rig.camera.make_current()
		rj.hud.visible = true
		rj.player.teleport_to(rj.terrain.ground(HomesteadRules.AT + Vector2(-8, 34)) + Vector3.UP * 0.1)
		rj.player.facing = Vector3(-0.5, 0, 1).normalized()
		rj.rig.yaw = atan2(-rj.player.facing.x, -rj.player.facing.z)
		rj.rig.snap()
		land.planner.start("well")
		await _shot(a.out, "plan", 30)
	if want.is_empty() or want.has("race") or want.has("ride"):
		var race := rj.race
		var g0 := race.gates[0]
		rj.player.teleport_to(rj.terrain.ground(g0.at) + Vector3.UP * 0.2)
		await rj.chunks.build_all_now(rj.terrain.ground(g0.at))
		await race.ready_up()
		rj.hud.visible = true
		if want.is_empty() or want.has("race"):
			race._count = 9.0
			var way := Vector3(g0.way.x, 0, g0.way.y)
			var side := way.cross(Vector3.UP)
			var c := Camera3D.new()
			c.fov = 60.0
			add_child(c)
			c.global_position = rj.terrain.ground(g0.at) + way * 5.0 + side * 4.0 + Vector3.UP * 1.9
			c.look_at(rj.terrain.ground(g0.at) - way * 5.0 + Vector3.UP * 1.6)
			c.make_current()
			await _shot(a.out, "race", 8)
			c.queue_free()
		if want.is_empty() or want.has("ride"):
			rj.rig.camera.make_current()
			race._count = 0.2
			Input.action_press("move_forward")
			for i in 190:
				await get_tree().physics_frame
			await _shot(a.out, "ride", 2)
	get_tree().quit()


func _shot(out: String, v: String, wait: int) -> void:
	for i in wait:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [out, v], 0.92)
	print("SHOT %s draws %d tris %d" % [v, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)])
