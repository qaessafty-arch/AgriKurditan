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


func test_roots_reach_the_ground_and_only_from_real_trunks() -> void:
	for kind: String in RojanTreeShape.KINDS:
		var vs := RojanTreeShape.fine_arrays(kind, 0)[0][Mesh.ARRAY_VERTEX] as PackedVector3Array
		var low := INF
		for p in vs:
			low = minf(low, p.y)
		var trunk: float = (RojanTreeShape.KINDS[kind].r as Vector2).x
		if kind == "bush" or trunk < 0.08:
			assert_true(low > -0.15, kind + ": no roots on a stem")
		else:
			assert_true(low < -trunk * 1.5, "%s: roots go into the ground (%.2f)" % [kind, low])


func test_roots_face_outwards_like_the_trunk() -> void:
	var facing := {}
	for f: String in ["limb", "root"]:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		if f == "limb":
			RojanTrees._limb(st, Vector3.ZERO, Vector3.UP, 0.2, 0.1, 6)
		else:
			RojanTreeShape._roots(st, {"stems": false, "r": 0.25}, "oak", 0)
		var arr := st.commit_to_arrays()
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var n: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
		var out := 0
		for i in range(0, v.size(), 3):
			out += 1 if (v[i + 1] - v[i]).cross(v[i + 2] - v[i]).dot(n[i]) > 0.0 else -1
		facing[f] = float(out) / (v.size() / 3)
	assert_eq(absf(facing.limb), 1.0, "every side of a limb faces one way")
	assert_true(facing.root * facing.limb > 0.95, "and every side of a root too (%s)" % facing)


func test_moss_grows_in_the_slices_woods_only() -> void:
	var code := RojanMoss.vertex_code()
	assert_eq(code.count("vec3(%.1f" % (RojanForest.STANDS[0][0] as Vector2).x), 1, "the first wood")
	assert_true(code.contains("WOODS[%d]" % RojanForest.STANDS.size()), "as many as the slice has")
	assert_eq(RojanTrees.bark_material().get_shader_parameter("trunk"), 1.0, "bark is green at the foot")


func test_rocks_stand_in_one_place_from_near_and_far() -> void:
	# the big rocks of a cell are solid: each player builds the cell from
	# where they are, and all must get the same rocks
	var s := RojanScatter.new().setup(RojanTerrain.new())
	add_child(s)
	var some := 0
	for c: Vector2i in [Vector2i(20, 20), Vector2i(31, 12), Vector2i(40, 38), Vector2i(12, 45)]:
		var near: Dictionary = s._compute(c, RojanScatter.Tier.NEAR).per
		for tier: RojanScatter.Tier in [RojanScatter.Tier.MIDDLE, RojanScatter.Tier.FAR]:
			var other: Dictionary = s._compute(c, tier).per
			assert_eq(str(other.get("boulder")), str(near.get("boulder")), "cell %s, tier %d: the same boulders" % [c, tier])
		some += (near.get("boulder", {}) as Dictionary).size()
	assert_true(some > 0, "there were rocks to compare")
	assert_true(RojanScatter.holds(RojanScatter.Tier.MIDDLE, "shrub"), "bushes stand as far as they can be seen")
	assert_false(RojanScatter.holds(RojanScatter.Tier.FAR, "tussock"), "tufts nobody can see are not made")


func test_rocks_are_worked_out_off_the_main_thread() -> void:
	var s := RojanScatter.new().setup(RojanTerrain.new())
	add_child(s)
	var walker := Node3D.new()
	add_child(walker)
	walker.global_position = s.terrain.ground(Vector2(-1296, 867))
	s.focus = walker
	s._process(0.0)
	assert_true(s.cells.is_empty() and not s._job.is_empty(), "a worker has the first cell, the frame none")
	var until := Time.get_ticks_msec() + 10000
	while s.cells.size() < 3 and Time.get_ticks_msec() < until:
		await get_tree().process_frame
	assert_true(s.cells.size() >= 3, "and the cells come in")
