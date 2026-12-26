extends TestCase
## The scenery pass of 2026-12-22 (docs/claude/ENVIRONMENT_BRIEF.md): trees
## that branch, the ones near by drawn in full, and stones on the ground.


func _tris(a: Array) -> int:
	if a.is_empty():
		return 0   # a bush is all leaves
	var ix: Variant = a[Mesh.ARRAY_INDEX]
	return ((ix as PackedInt32Array).size() if ix != null else (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()) / 3


func test_no_two_shapes_of_a_tree_are_alike() -> void:
	for kind: String in RojanTreeShape.KINDS:
		var sizes := {}
		for v in RojanTrees.VARIANTS:
			for level: String in ["near", "light", "lean"]:
				var a := RojanTreeShape.arrays(kind, v, level)
				assert_eq(a[0].is_empty(), kind == "bush", "%s %d %s: a trunk, but for a bush" % [kind, v, level])
				assert_true(_tris(a[1]) >= 60, "%s %d %s carries leaves" % [kind, v, level])
			sizes[RojanTrees.tree_mesh(kind, v).get_aabb().size.snappedf(0.01)] = true
		assert_eq(sizes.size(), RojanTrees.VARIANTS, kind + ": different trees")


func test_the_fine_tree_fits_the_light_one() -> void:
	for kind: String in RojanTreeShape.KINDS:
		var light := RojanTrees.tree_mesh(kind, 1)
		var fine := RojanTreeShape.fine_arrays(kind, 1)
		assert_eq(fine.size(), 2, "twigs and leaves")
		var n := _tris(fine[0]) + _tris(fine[1])
		assert_true(n > _tris(light.surface_get_arrays(light.get_surface_count() - 1)) * 2, "%s: far more leaves (%d)" % [kind, n])
		assert_true(n <= 2200, "%s: within 2200 triangles (%d)" % [kind, n])
		var box := AABB((fine[1][Mesh.ARRAY_VERTEX] as PackedVector3Array)[0], Vector3.ZERO)
		for p in fine[1][Mesh.ARRAY_VERTEX] as PackedVector3Array:
			box = box.expand(p)
		var lb := light.get_aabb()
		assert_true(absf(box.end.y - lb.end.y) < lb.size.y * 0.2, "%s: as tall, so the swap is not seen" % kind)


func test_near_trees_are_drawn_once_in_full() -> void:
	var was: Variant = Settings.get_value("graphics/quality")
	Settings.set_value("graphics/quality", "high", false)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = RojanTrees.tree_mesh("oak", 0)
	mm.instance_count = 10
	var list := []
	for i in 10:
		list.append(Transform3D(Basis.IDENTITY, Vector3(i * 10.0, 0, 0)))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	add_child(mi)
	RojanNearTrees.source(mi, "oak", 0, list)
	var nt := RojanNearTrees.new().setup()
	add_child(nt)
	nt.gather(Vector3(0, 0, 0))
	assert_eq(nt.shown, 4, "the trees at 0, 10, 20 and 30 m of a 34 m ring")
	var m := RojanLeaves.near_material()
	assert_eq(float(m.get_shader_parameter("near_r")), nt.reach, "the light crowns there are hidden, no others")
	assert_eq(float(RojanTrees.bark_material(true).get_shader_parameter("near_r")), nt.reach, "and the light trunks")
	assert_true(RojanTrees.bark_material().get_shader_parameter("near_r") == null, "but not the full ones")
	nt.gather(Vector3(90, 0, 0))
	assert_eq(nt.shown, 4, "and it follows the player")
	assert_eq(m.get_shader_parameter("near_at"), Vector2(90, 0))
	mi.queue_free()
	await get_tree().process_frame
	nt.gather(Vector3(90, 0, 0))
	assert_eq(nt.shown, 0, "none left when their cell is dropped")
	nt.queue_free()
	await get_tree().process_frame
	assert_eq(float(m.get_shader_parameter("near_r")), 0.0, "without it the light crowns all show")
	Settings.set_value("graphics/quality", was, false)


func test_low_and_phones_pay_little_for_it() -> void:
	var was: Variant = Settings.get_value("graphics/quality")
	Settings.set_value("graphics/quality", "low", false)
	assert_eq(RojanNearTrees.reach_for_preset(), 0.0, "low: the light trees only")
	Settings.set_value("graphics/quality", "medium", false)
	var pc := RojanNearTrees.reach_for_preset()
	var phone := Settings.as_phone
	Settings.as_phone = true
	assert_true(RojanNearTrees.reach_for_preset() < pc, "a phone's ring is smaller")
	Settings.as_phone = phone
	Settings.set_value("graphics/quality", was, false)


func test_stones_lie_in_the_ground_and_off_the_ways() -> void:
	var a := RojanStones.mesh().surface_get_arrays(0)
	assert_true(_tris(a) <= 120, "a stone is cheap")
	var box := RojanStones.mesh().get_aabb()
	assert_near(box.get_longest_axis_size(), 1.0, 0.1, "one unit long")
	var t := RojanTerrain.new()
	var rng := RandomNumberGenerator.new()
	var total := 0
	for k in 12:
		var corner := Vector2(-1000 + k * 64.0, 200 - k * 20.0)
		rng.seed = k
		var one := RojanStones.lay(t, corner, 64.0, Vector3.ZERO, 1.0, func(_p: Vector2) -> bool: return false, rng)
		rng.seed = k
		var two := RojanStones.lay(t, corner, 64.0, Vector3.ZERO, 1.0, func(_p: Vector2) -> bool: return false, rng)
		assert_eq(one, two, "the same stones on every machine")
		total += one.size()
		for xf in one:
			var p := Vector2(xf.origin.x, xf.origin.z)
			assert_true(t.road_distance(p) >= RojanTerrain.ROAD_HALF, "none on the road")
			assert_true(t.river_distance(p) >= 4.0, "none in the river")
			var h := RojanStones.drawn_height(t, p, {})
			var s := xf.basis.get_scale().y
			assert_between(xf.origin.y - h, 0.0, 0.25 * s, "resting in the ground, not floating")
	assert_true(total > 300, "there are some (%d)" % total)
