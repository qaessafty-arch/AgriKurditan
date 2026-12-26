extends TestCase
## The slice's wood close up: fallen trunks, roots and moss
## (docs/claude/REALISM_AUDIT.md).

var rj: Rojan


func _solids(kind_box: bool) -> Array[CollisionShape3D]:
	var out: Array[CollisionShape3D] = []
	for cell: Node3D in rj.scatter.cells.values():
		for cs: CollisionShape3D in cell.find_children("*", "CollisionShape3D", true, false):
			if (cs.shape is BoxShape3D) == kind_box:
				out.append(cs)
	return out


func test_fallen_trunks_lie_in_the_wood_solid_and_on_the_ground() -> void:
	Campaign.new_campaign()
	rj = (load(Rojan.SCENE_PATH) as PackedScene).instantiate()
	add_child(rj)
	rj.scatter.set_process(false)   # it would follow the player back
	rj.chunks.set_process(false)
	rj.trees.set_process(false)
	await physics_frames(2)
	var seen := 0
	for off: Vector2 in [Vector2.ZERO, Vector2(80, 60), Vector2(-80, -60)]:
		var at: Vector2 = RojanForest.STANDS[1][0] + off
		rj.chunks.build_all_now(rj.terrain.ground(at))
		rj.scatter.build_all_now(rj.terrain.ground(at))
		rj.trees.build_all_now(rj.terrain.ground(at))
		await physics_frames(2)
		var space := rj.get_world_3d().direct_space_state
		for cs in _solids(true):
			var size := (cs.shape as BoxShape3D).size
			var c := cs.global_position
			if size.x < 3.6 or not RojanForest.in_slice(Vector2(c.x, c.z)):
				continue   # dead wood of the open land
			seen += 1
			for end: float in [-0.4, 0.0, 0.4]:
				var p := cs.global_transform * Vector3(size.x * end, 0, 0)
				assert_between(p.y - rj.terrain.height(p.x, p.z), -0.45, 0.9, "a log lies along the ground at %s" % c)
			# a body, not only a picture: a round fired across stops at it
			var side := cs.global_basis.z.normalized() * 1.5
			var q := PhysicsRayQueryParameters3D.create(c + side + Vector3.UP * 0.05, c)
			q.collision_mask = 1
			assert_false(space.intersect_ray(q).is_empty(), "solid at %s" % c)
			for t in rj.trees.trees_near(Vector2(c.x, c.z), 1.0):
				assert_true(t == Vector3.INF, "no tree grows through the log at %s" % c)
	assert_true(seen > 0, "there are logs (%d)" % seen)
	rj.queue_free()
	await frames(2)


func test_trunks_reach_into_the_ground() -> void:
	for kind: String in RojanTreeShape.KINDS:
		if kind == "bush":
			continue
		for level: String in ["near", "light", "lean"]:
			var low := INF
			for p: Vector3 in RojanTreeShape.arrays(kind, 0, level)[0][Mesh.ARRAY_VERTEX]:
				low = minf(low, p.y)
			assert_between(low, -0.8, 0.02, "%s, %s: the foot stands in the ground" % [kind, level])


func test_simplified_bark_faces_outwards() -> void:
	for kind: String in RojanTreeShape.KINDS:
		for level: String in ["near", "light", "lean"]:
			var a := RojanTreeShape.arrays(kind, 0, level)[0]
			if a.is_empty():
				continue
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
			var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
			var out := 0
			for i in range(0, ix.size(), 3):
				# clockwise is Godot's front
				out += 1 if (v[ix[i + 2]] - v[ix[i]]).cross(v[ix[i + 1]] - v[ix[i]]).dot(n[ix[i]] + n[ix[i + 1]] + n[ix[i + 2]]) > 0.0 else 0
			assert_true(out / (ix.size() / 3.0) > 0.97, "%s, %s: %d of %d sides face out" % [kind, level, out, ix.size() / 3])


func test_moss_grows_in_the_slices_woods_only() -> void:
	var code := RojanMoss.vertex_code()
	assert_eq(code.count("vec3(%.1f" % (RojanForest.STANDS[0][0] as Vector2).x), 1, "the first wood")
	assert_true(code.contains("WOODS[%d]" % RojanForest.STANDS.size()), "as many as the slice has")
	assert_eq(RojanTrees.bark_material().get_shader_parameter("trunk"), 1.0, "bark is green at the foot")
