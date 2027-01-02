extends TestCase
## The lived-in villages and the camps (RojanVillage, RojanFolk, RojanCamp):
## houses stand in rings without running into each other, the lanes are open,
## orchards and people are there, and no camp piece blocks a soldier.

var rj: Rojan


func after_each() -> void:
	if is_instance_valid(rj):
		rj.queue_free()
	rj = null
	get_tree().paused = false
	await frames(2)


func _load() -> void:
	rj = (load(Rojan.SCENE_PATH) as PackedScene).instantiate()
	add_child(rj)
	await physics_frames(20)


func _homes(id: String) -> Array[Node3D]:
	var out: Array[Node3D] = []
	var pl: Dictionary = RojanTerrain.PLACES[id]
	for b in rj.settlements.buildings:
		var p := Vector2(b.position.x, b.position.z)
		if p.distance_to(pl.at) < float(pl.radius) and b.get_meta("kind") in ["stone", "plaster"]:
			out.append(b)
	return out


## A house's footprint, `grow` metres larger all round.
func _box(hs: Node3D, grow: float) -> PackedVector2Array:
	var size: Vector3 = hs.get_meta("size")
	var out := PackedVector2Array()
	for k: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		var w := hs.transform * Vector3(k.x * (size.x * 0.5 + grow), 0, k.y * (size.y * 0.5 + grow))
		out.append(Vector2(w.x, w.z))
	return out


func test_villages_are_close_built_and_houses_stand_apart() -> void:
	await _load()
	for id: String in ["old_village"] + RojanSettlements.HAMLET_IDS:
		var homes := _homes(id)
		assert_true(homes.size() >= (22 if id == "old_village" else 8), "%s has its houses (%d)" % [id, homes.size()])
		for i in homes.size():
			var near := INF
			for j in homes.size():
				if i == j:
					continue
				near = minf(near, homes[i].position.distance_to(homes[j].position))
				if j > i:
					var hit := Geometry2D.intersect_polygons(_box(homes[i], 0.0), _box(homes[j], 0.0))
					assert_true(hit.is_empty(), "%s: %s and %s stand apart" % [id, homes[i].name, homes[j].name])
			assert_true(near < (20.0 if id == "old_village" or RojanRegions.root(id) == id else 28.0), "%s: %s has a neighbour (%.1f m)" % [id, homes[i].name, near])


func test_people_walk_open_lanes() -> void:
	await _load()
	var folk := rj.settlements.find_children("Folk_*", "Node3D", false, false)
	assert_eq(folk.size(), 2 + RojanTowns.IDS.size() + RojanSettlements.HAMLET_IDS.size(), "every village and town have people")
	for f: RojanFolk in folk:
		assert_true(f._count > 0 and not f._walks.is_empty(), "%s has people and walks" % f.name)
		var homes := _homes(String(f.name).trim_prefix("Folk_"))
		for walk: PackedVector2Array in f._walks:
			for i in walk.size() - 1:
				for hs in homes:
					var cut := Geometry2D.intersect_polyline_with_polygon(PackedVector2Array([walk[i], walk[i + 1]]), _box(hs, 0.2))
					assert_true(cut.is_empty(), "%s: a walk goes through %s" % [f.name, hs.name])


func test_people_come_out_by_day_and_go_in_at_night() -> void:
	await _load()
	var f: RojanFolk = rj.settlements.get_node("Folk_old_village")
	assert_eq(f.people.size(), 0, "nobody is made while the player is far off")
	Campaign.world.hour = 10.0
	var cam := Camera3D.new()
	add_child(cam)
	cam.global_position = rj.terrain.place_point("old_village") + Vector3(0, 3, 0)
	cam.make_current()
	for i in 40:
		f._process(0.1)
	assert_true(f.visible and f.people.size() == f._count, "all %d are out" % f._count)
	var before := f.people[0].position
	for i in 10:
		f._process(0.1)
	var gone := f.people[0].position.distance_to(before)
	assert_true(gone > 0.8 and gone < 2.0, "a walker walks (%.2f m in a second)" % gone)
	for p in f.people:
		assert_true(p.find_children("*", "CollisionObject3D", true, false).is_empty(), "nobody has a body to hit")
	Campaign.world.hour = 23.0
	f._t = 0.0
	f._process(0.1)
	assert_false(f.visible, "indoors at night")
	Campaign.world.hour = 10.0
	cam.queue_free()


func test_orchards_stand_clear_of_houses_and_roads() -> void:
	await _load()
	var trees := 0
	for g in rj.settlements.find_children("Green_*", "Node3D", false, false):
		var id := String(g.name).trim_prefix("Green_")
		if id == "old_village":
			assert_true((g.get_meta("plots") as Array).size() >= 4, "the village has orchards (%d)" % (g.get_meta("plots") as Array).size())
		var homes := _homes(id)
		var planted: Dictionary = g.get_meta("trees")
		for kind: String in planted:
			for xf: Transform3D in planted[kind][0]:
				var p := Vector2(xf.origin.x + g.position.x, xf.origin.z + g.position.z)
				trees += 1
				assert_true(rj.terrain.road_distance(p) > RojanTerrain.ROAD_HALF, "%s: no tree on a road" % id)
				for hs in homes:
					assert_false(Geometry2D.is_point_in_polygon(p, _box(hs, 0.3)), "%s: a %s in %s" % [id, kind, hs.name])
	assert_true(trees > 200, "the villages are planted (%d)" % trees)


func test_camps_are_built_and_block_no_soldier() -> void:
	await _load()
	var camps: Array[Node] = []
	for n in rj.settlements.get_children():
		if n.has_meta("tents"):
			camps.append(n)
	assert_eq(camps.size(), 4, "the base, the checkpoint and two militia posts")
	var tents := 0
	for n: Node3D in camps:
		for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", false, false):
			if mi.mesh.surface_get_material(0) == RojanCamp.canvas_material():
				var each := (mi.mesh as ArrayMesh).surface_get_array_len(0) / 3.0 / int(n.get_meta("tents"))
				assert_true(each > 800.0 and each < 2200.0, "%s: a tent is real cloth and not too much of it (%.0f triangles)" % [n.name, each])
		tents += int(n.get_meta("tents"))
		for xf: Transform3D in n.get_meta("pitched"):
			var way := PhysicsRayQueryParameters3D.create(n.transform * xf * Vector3(0.35, 0.9, 3.3), n.transform * xf * Vector3(0.35, 0.9, -1.8))
			assert_true(rj.get_world_3d().direct_space_state.intersect_ray(way).is_empty(), "%s: a tent can be walked into" % n.name)
			way.to = n.transform * xf * Vector3(0.35, 0.9, -3.3)
			assert_false(rj.get_world_3d().direct_space_state.intersect_ray(way).is_empty(), "%s: and not out through its back" % n.name)
		assert_true(int(n.get_meta("towers")) >= 1, "%s has a watchtower" % n.name)
		assert_true(int(n.get_meta("baskets")) >= 6, "%s has earth walls" % n.name)
		var body: StaticBody3D = n.find_children("*", "StaticBody3D", false, false)[0]
		for own in body.get_shape_owners():
			var xf := n.transform * body.shape_owner_get_transform(own)
			var half := (body.shape_owner_get_shape(own, 0) as BoxShape3D).size * 0.5
			for so in rj.forces.soldiers:
				var at := xf.affine_inverse() * so.post
				assert_false(absf(at.x) < half.x + 0.3 and absf(at.z) < half.z + 0.3, "%s stands on %s's post" % [n.name, so.name])
				for i in so.patrol.size():
					var a := xf.affine_inverse() * so.patrol[i]
					var b := xf.affine_inverse() * so.patrol[(i + 1) % so.patrol.size()]
					var room := PackedVector2Array([Vector2(-half.x, -half.z), Vector2(half.x, -half.z), Vector2(half.x, half.z), Vector2(-half.x, half.z)])
					var cut := Geometry2D.intersect_polyline_with_polygon(PackedVector2Array([Vector2(a.x, a.z), Vector2(b.x, b.z)]), room)
					assert_true(cut.is_empty(), "%s blocks %s's patrol" % [n.name, so.name])
	assert_true(tents >= 12, "the camps have tents (%d)" % tents)


func test_grass_grows_up_to_the_houses_but_not_among_them() -> void:
	var t := RojanTerrain.new()
	var c: Vector2 = RojanTerrain.PLACES.old_village.at
	assert_true(t.is_trodden(c + Vector2(20, 0)), "the lanes are bare")
	assert_false(t.is_trodden(c + Vector2(80, 0)), "the fields are green")
	var b: Vector2 = RojanTerrain.PLACES.peshmerga_base.at
	assert_true(t.is_trodden(b + Vector2(60, 0)), "a camp is bare to its edge")
