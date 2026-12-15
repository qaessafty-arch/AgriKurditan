extends TestCase
## Transformation milestone A: region vegetation from the CC0 nature kit and
## the wind shader.

var _holder: Node3D


func after_each() -> void:
	if is_instance_valid(_holder):
		_holder.queue_free()
	Foliage.set_wind(1.0)
	await frames(1)


func _build(id: String) -> RegionBuilder:
	var b := RegionBuilder.new(RegionData.region(id))
	_holder = Node3D.new()
	add_child(_holder)
	b.build(_holder)
	return b


func _mmis() -> Array:
	return _holder.find_children("*", "MultiMeshInstance3D", true, false)


func test_greece_has_kit_vegetation() -> void:
	var b := _build("greece")
	var c := b.foliage_counts
	var trees := 0
	for k: String in c:
		if k.begins_with("CommonTree"):
			trees += int(c[k])
	assert_true(trees >= 30, "trees placed: %d" % trees)
	assert_true(int(c.get("Grass_Common_Short", 0)) >= 500, "grass tufts")
	assert_true(c.has("Bush_Common") and c.has("Rock_Medium_1"), "bushes and rocks")
	var mm := _mmis()
	assert_true(mm.size() > 0, "multimeshes built")
	# Few draws: one multimesh per kind, except grass in 40 m cells.
	assert_true(mm.size() <= 30, "foliage multimesh count %d" % mm.size())
	for m: MultiMeshInstance3D in mm:
		if m.name.begins_with("Grass"):
			assert_eq(m.cast_shadow, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "grass casts no shadow")
			assert_true(m.visibility_range_end > 0.0, "grass fades out")


func test_vegetation_keeps_paths_and_village_clear() -> void:
	var b := _build("greece")
	var st: Dictionary = b.data.settlement
	var bad := 0
	for kind: String in b.foliage_xforms:
		if kind.begins_with("Grass"):
			continue
		for t: Transform3D in b.foliage_xforms[kind]:
			var o := t.origin
			var p := Vector2(o.x, o.z)
			if p.distance_to(st.center) < float(st.radius) + 4.0:
				bad += 1
			for id: String in b.data.areas:
				if id != "olive_grove" and p.distance_to(b.data.areas[id].center) < b.area_radius(id) + 2.0:
					bad += 1
			assert_true(o.y > RegionBuilder.SEA_LEVEL + 0.5, "nothing in the sea: %s %s" % [kind, o])
	assert_eq(bad, 0, "trees, bushes and rocks kept off the village and areas")


func test_trees_have_trunk_colliders() -> void:
	var b := _build("greece")
	var trunks := 0
	for cs in b.body.get_children():
		if cs is CollisionShape3D and (cs as CollisionShape3D).shape is CylinderShape3D:
			trunks += 1
	var trees := 0
	for k: String in b.foliage_counts:
		if k.contains("Tree"):
			trees += int(b.foliage_counts[k])
	assert_true(trunks >= trees, "a collider per tree (%d colliders, %d trees)" % [trunks, trees])


func test_echo_uses_dead_trees_no_flowers() -> void:
	var b := _build("echo")
	assert_true(b.foliage_counts.has("DeadTree_2"), "dead trees in the Echo Realm")
	assert_false(b.foliage_counts.has("Flower_3_Group"), "no flowers there")
	assert_false(b.foliage_counts.has("CommonTree_1"), "no green trees there")


func test_vegetation_is_deterministic() -> void:
	var a := _build("greece").foliage_counts.duplicate()
	_holder.free()
	var b := _build("greece").foliage_counts
	assert_eq(a, b, "same seed, same vegetation")


func test_wind_reaches_materials() -> void:
	var m := Foliage.mesh("CommonTree_1")
	assert_true(m != null, "tree mesh loads")
	var sm := m.surface_get_material(m.get_surface_count() - 1) as ShaderMaterial
	assert_true(sm != null, "leaves use the wind shader")
	Foliage.set_wind(2.2)
	assert_near(float(sm.get_shader_parameter("wind")), 2.2, 0.001, "storm wind applied")
	Foliage.set_wind(0.8)
	assert_near(float(sm.get_shader_parameter("wind")), 0.8, 0.001, "calm wind applied")
	var rock := Foliage.mesh("Rock_Medium_1")
	assert_false(rock.surface_get_material(0) is ShaderMaterial, "rocks keep their material")
