extends TestCase
## Transformation Stage 3: the Aegean villages are stone houses modelled in
## Sculta (GreekHouse), merged into the region mesh, doors toward the square.

var _holder: Node3D


func after_each() -> void:
	if is_instance_valid(_holder):
		_holder.queue_free()
	await frames(1)


func _build(id: String) -> RegionBuilder:
	var b := RegionBuilder.new(RegionData.region(id))
	_holder = Node3D.new()
	add_child(_holder)
	b.build(_holder)
	return b


func test_every_type_loads_with_its_roles() -> void:
	for type: String in GreekHouse.TYPES:
		var tris := GreekHouse.triangles(type)
		for key: StringName in [&"stone", &"wood", &"roof", &"door", &"trunk"]:
			assert_true(tris.has(key) and (tris[key] as PackedVector3Array).size() >= 3,
				"%s has %s triangles" % [type, key])
		var count := 0
		for key: StringName in tris:
			count += (tris[key] as PackedVector3Array).size() / 3
		# a whole village stays cheap: each house is a few thousand triangles
		assert_true(count > 300 and count < 6000, "%s: %d triangles" % [type, count])


func test_models_stand_on_the_ground_with_the_door_on_plus_z() -> void:
	for type: String in GreekHouse.TYPES:
		var t: Dictionary = GreekHouse.TYPES[type]
		var lo := Vector3.INF
		var hi := -Vector3.INF
		var tris := GreekHouse.triangles(type)
		for p: Vector3 in tris[&"stone"]:
			lo = lo.min(p)
			hi = hi.max(p)
		assert_true(lo.y < 0.0 and lo.y > -0.5, "%s plinth just into the ground (%.2f)" % [type, lo.y])
		assert_true(absf(hi.y - (float(t.eaves) + float(t.ridge))) < 1.2, "%s height %.2f" % [type, hi.y])
		assert_true(absf((hi.x - lo.x) - (t.size as Vector2).x) < 0.5, "%s length %.2f" % [type, hi.x - lo.x])
		# the door leaf sits in the +Z wall at door_x (the shutters share
		# its material, so look for the leaf itself: low, at door_x, in front)
		var leaf := 0
		for p: Vector3 in tris[&"door"]:
			if p.y < 2.1 and absf(p.x - float(t.door_x)) < 0.6 and p.z > (t.size as Vector2).y * 0.5 - 0.4:
				leaf += 1
		assert_true(leaf >= 4, "%s door on the front (%d)" % [type, leaf])


func test_triangles_face_outward() -> void:
	# MeshKit wants counter-clockwise triangles seen from outside: for a
	# closed wall box the normals must point away from the house centre on
	# the big faces.
	var tris := GreekHouse.triangles("cottage")
	var t: PackedVector3Array = tris[&"stone"]
	var out := 0
	var inward := 0
	for i in range(0, t.size(), 3):
		var n := (t[i + 1] - t[i]).cross(t[i + 2] - t[i])
		var c := (t[i] + t[i + 1] + t[i + 2]) / 3.0
		if absf(c.x) > 3.2 and absf(n.normalized().x) > 0.9:   # end walls
			if signf(n.x) == signf(c.x):
				out += 1
			else:
				inward += 1
	assert_true(out > 0, "end walls found")
	assert_true(inward * 4 < out, "end walls face out (%d out, %d in)" % [out, inward])


func test_greece_village_is_stone_houses_one_draw_per_material() -> void:
	var b := _build("greece")
	assert_eq(b.doors.size(), (b.data.houses as Array).size(), "a door per house")
	var mi := b.root.get_node("Structures") as MeshInstance3D
	var mats := {}
	for i in mi.mesh.get_surface_count():
		var m := mi.mesh.surface_get_material(i)
		assert_false(mats.has(m), "one surface per material")
		mats[m] = true
	assert_true(mats.has(b.mats[&"stone"]) and mats.has(b.mats[&"wood"]), "stone and timber in the village")
	# the stone is textured (limestone), not a flat colour
	assert_true((b.mats[&"stone"] as BaseMaterial3D).albedo_texture != null, "stone is textured")


func test_doors_face_the_square() -> void:
	for id: String in ["greece", "echo"]:
		var b := _build(id)
		var c: Vector2 = b.data.settlement.center
		for d: Array in b.doors:
			var at: Vector2 = d[0]
			var out: Vector3 = d[1]
			var o2 := Vector2(out.x, out.z)
			assert_true(o2.distance_to(c) < at.distance_to(c), "%s door at %s faces the square" % [id, at])
		_holder.queue_free()
		await frames(1)


func test_types_vary_round_the_village() -> void:
	for id: String in ["greece", "echo"]:
		var b := _build(id)
		var seen := {}
		for t: String in b.house_types:
			seen[t] = true
		assert_eq(b.house_types.size(), (b.data.houses as Array).size(), "%s: a type per house" % id)
		assert_eq(seen.size(), GreekHouse.TYPES.size(), "%s: every type is used" % id)
		_holder.queue_free()
		await frames(1)


func test_pergola_posts_are_solid() -> void:
	var b := _build("greece")
	var longs := b.house_types.count("long")
	var posts := 0
	for cs: CollisionShape3D in b.body.find_children("*", "CollisionShape3D", false, false):
		if cs.shape is BoxShape3D and ((cs.shape as BoxShape3D).size - Vector3(0.2, 2.6, 0.2)).length() < 0.01:
			posts += 1
	assert_true(longs > 0, "Greece has a long house")
	assert_eq(posts, longs * 2, "two solid pergola posts per long house")
