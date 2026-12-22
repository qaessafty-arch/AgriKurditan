extends Node
## Loads Rojan once and saves a picture of every fixed view, so a change to
## the look can be compared before and after with the same cameras
## (tools/look_tour.sh). Prints the scene cost of each view.
##   -- --out=/dir --quality=high [--only=village,interior]

const VIEWS := ["village", "street", "interior", "room", "base", "vista", "dusk", "night", "rain", "soldiers", "hero"]


func _ready() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	Settings.set_value("graphics/quality", str(args.get("quality", "medium")), false)
	var out := str(args.get("out", "/tmp"))
	var only: PackedStringArray = str(args.get("only", ",".join(VIEWS))).split(",")
	Campaign.world.day = 40
	Campaign.world.hour = 11.0
	var rj: Rojan = (load(Rojan.SCENE_PATH) as PackedScene).instantiate()
	add_child(rj)
	await get_tree().process_frame
	for v in only:
		await _view(rj, v)
		for i in 12:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		print("TOUR %s draws=%d prims=%d" % [v,
			Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
			Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)])
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, v])
	print("TOUR done")
	get_tree().quit()


func _view(rj: Rojan, v: String) -> void:
	var a := {"weather": "clear", "hour": "11"}
	match v:
		"village":
			a.merge({"cam": "-1120,9,-430", "look": "-1120,-560,2"})
		"street":
			a.merge({"cam": "-1105,1.7,-520", "look": "-1130,-575,2"})
		"base":
			a.merge({"cam": "-1235,3,960", "look": "-1300,900,2"})
		"vista":
			a.merge({"cam": "-1120,30,-330", "look": "-300,-1500,60"})
		"dusk":
			a.merge({"cam": "-1105,1.7,-520", "look": "-1130,-575,2", "hour": "18"}, true)
		"night":
			a.merge({"cam": "-1105,1.7,-520", "look": "-1130,-575,2", "hour": "22"}, true)
		"rain":
			a.merge({"cam": "-1120,9,-430", "look": "-1120,-560,2", "weather": "rain"}, true)
		_:
			a.merge({"cam": "-1105,1.7,-520", "look": "-1130,-575,2"})
	await rj.shot_setup(a)
	var cam := get_viewport().get_camera_3d()
	match v:
		"interior", "room":
			var h := _house(rj, "partition" if v == "room" else "door")
			var mi := h.get_node("Mesh") as MeshInstance3D
			var door: Vector3 = h.get_meta("door")
			var box := mi.mesh.get_aabb()
			cam.fov = 80.0
			# from the back corner across the room to the open door
			cam.global_position = h.global_transform * Vector3(-signf(door.x + 0.01) * (box.size.x * 0.5 - 1.6), 1.6, -door.z + 0.9)
			cam.look_at(h.global_transform * Vector3(door.x * 0.6, 0.9, door.z - 0.6))
			rj.player.set_physics_process(false)
			rj.player.global_position = h.global_transform * Vector3(door.x * 0.4, 0.02, door.z * 0.1)
		"soldiers":
			var at := cam.global_position - cam.global_basis.z * 4.5
			for i in 5:
				var s := rj.forces.soldiers.filter(func(x: RojanSoldier) -> bool: return x.side == ("peshmerga" if i < 3 else "militia"))[i * 3] as RojanSoldier
				s.set_physics_process(false)
				var p := at + cam.global_basis.x * (i - 2) * 1.1
				p.y = rj.terrain.height(p.x, p.z)
				s.global_position = p
				var f := cam.global_position - p
				s.model.rotation.y = atan2(f.x, f.z)
		"hero":
			var p2 := cam.global_position - cam.global_basis.z * 3.0
			p2.y = rj.terrain.height(p2.x, p2.z)
			rj.player.set_physics_process(false)
			rj.player.global_position = p2
			var f2 := cam.global_position - p2
			rj.player.model.rotation.y = atan2(f2.x, f2.z) + 0.5


func _house(rj: Rojan, meta: String) -> Node3D:
	var c: Vector2 = RojanTerrain.PLACES.old_village.at
	for b in rj.settlements.buildings:
		if b.has_meta(meta) and b.has_meta("windows") and not (b.get_meta("windows") as Array).is_empty() \
				and Vector2(b.global_position.x, b.global_position.z).distance_to(c) < 95.0:
			return b
	return rj.settlements.buildings[0]
