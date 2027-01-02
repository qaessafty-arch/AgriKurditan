extends Node3D
## What a chapter's triangles are spent on where a state begins, by part, in
## the worst of eight directions: --chapter=rawanduz --states=works,siege [--phone]
var building := true
var args := {}


func shot_setup(p_args: Dictionary) -> void:
	args = p_args


func _ready() -> void:
	await get_tree().process_frame
	Settings.as_phone = args.has("phone")
	HistorySave.keeps = false
	HistorySave.enter = str(args.get("chapter", "dimdim"))
	var c := HistoryBook.chapter(HistorySave.enter)
	var era: EraScene = (load(EraScene.SCENE_PATH) as PackedScene).instantiate()
	era._args = {"state": c.opens}
	add_child(era)
	while era.building:
		await get_tree().process_frame
	era.film.skip()
	RenderingServer.render_loop_enabled = false
	for id: String in str(args.get("states", c.opens)).split(","):
		era.stage.put(id)
		era.put_player(era.story._entry(id)[0], 0.0)
		for k in 30:
			await get_tree().physics_frame
		var most := 0
		var worst := {}
		for d in 8:
			era.rig.yaw = TAU * d / 8.0
			era.rig.snap()
			var sums := {}
			var all := 0
			var planes := era.rig.camera.get_frustum()
			for g: GeometryInstance3D in era.find_children("*", "GeometryInstance3D", true, false):
				var n := _seen(g, era.rig.camera.global_position, planes)
				if n > 0:
					all += n
					var key := _part(g, era)
					sums[key] = sums.get(key, 0) + n
			if all > most:
				most = all
				worst = sums
		var keys := worst.keys()
		keys.sort_custom(func(a: String, b: String) -> bool: return worst[a] > worst[b])
		print("COST %s %dk" % [id, most / 1000.0])
		for k: String in keys.slice(0, 16):
			print("COST    %6.1fk %s" % [worst[k] / 1000.0, k])
	RenderingServer.render_loop_enabled = true
	building = false


func _part(g: Node, top: Node) -> String:
	var way: PackedStringArray = []
	var n := g
	while n != top and n != null:
		way.insert(0, str(n.name).rstrip("0123456789").trim_prefix("@"))
		n = n.get_parent()
	return "/".join(way.slice(0, 5))


func _seen(g: GeometryInstance3D, eye: Vector3, planes: Array[Plane]) -> int:
	if not g.is_visible_in_tree():
		return 0
	var box := g.global_transform * g.get_aabb()
	var d := box.get_center().distance_to(eye)
	if (g.visibility_range_end > 0.0 and d > g.visibility_range_end) or d < g.visibility_range_begin:
		return 0
	for p in planes:
		if p.distance_to(box.get_support(-p.normal)) > 0.0:
			return 0
	var mesh: Mesh = null
	var k := 1
	if g is MeshInstance3D:
		mesh = g.mesh
	elif g is MultiMeshInstance3D and g.multimesh:
		mesh = g.multimesh.mesh
		k = g.multimesh.instance_count if g.multimesh.visible_instance_count < 0 else g.multimesh.visible_instance_count
	var sum := 0
	if mesh is ArrayMesh:
		for s in mesh.get_surface_count():
			sum += k * maxi(mesh.surface_get_array_index_len(s), 0) / 3
	return sum
