extends TestCase
## Transformation Stage 4: woods with undergrowth and deadwood, more tree
## kinds, and worn earth along paths.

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


func _count_near(xs: Array, c: Vector2, r: float) -> int:
	var n := 0
	for t: Transform3D in xs:
		if Vector2(t.origin.x, t.origin.z).distance_to(c) <= r:
			n += 1
	return n


func test_greece_has_woods_with_close_trees() -> void:
	var b := _build("greece")
	assert_true(b.woods.size() >= 4, "woods: %d" % b.woods.size())
	for w: Array in b.woods:
		var trees := 0
		for k: String in b.foliage_xforms:
			if k.contains("Tree"):
				trees += _count_near(b.foliage_xforms[k], w[0], float(w[1]))
		assert_true(trees >= 6, "a wood at %s has %d trees" % [w[0], trees])


func test_more_tree_kinds_than_before() -> void:
	var b := _build("greece")
	var kinds := 0
	for k: String in b.foliage_xforms:
		if k.contains("Tree"):
			kinds += 1
	# before Stage 4 Greece grew three kinds (CommonTree 1, 2, 4)
	assert_true(kinds >= 5, "tree kinds: %d" % kinds)
	assert_true(b.foliage_xforms.has("Grass_Common_Tall"), "tall grass at the wood edges")


func test_undergrowth_grows_under_the_woods() -> void:
	var b := _build("greece")
	var inside := 0
	var total := 0
	for k: String in ["Fern_1", "Bush_Common", "Bush_Common_Flowers"]:
		for t: Transform3D in b.foliage_xforms.get(k, []):
			total += 1
			for w: Array in b.woods:
				if Vector2(t.origin.x, t.origin.z).distance_to(w[0]) <= float(w[1]) * 1.15:
					inside += 1
					break
	assert_true(inside >= b.woods.size() * 6, "%d of %d shrubs in the woods" % [inside, total])


func test_deadwood_lies_on_the_ground_and_is_solid() -> void:
	var b := _build("greece")
	var logs: Array = b.foliage_xforms.get("FallenLog_1", [])
	var stumps: Array = b.foliage_xforms.get("Stump_1", [])
	assert_true(logs.size() >= b.woods.size(), "a fallen trunk per wood (%d)" % logs.size())
	assert_true(stumps.size() >= b.woods.size() - 1, "stumps: %d" % stumps.size())
	for t: Transform3D in logs:
		# both ends of the trunk meet the ground (within a hand's width)
		var axis := t.basis.x
		for e: float in [-1.8, 1.8]:
			var p := t.origin + axis * e
			var g := b.height_at(p.x, p.z)
			assert_true(absf(p.y - g) < 0.45, "log end %.2f m off the ground" % (p.y - g))
	# fallen trunks get box colliders turned to lie along them
	for t: Transform3D in logs:
		var found := false
		for cs: CollisionShape3D in b.body.find_children("*", "CollisionShape3D", false, false):
			if cs.shape is BoxShape3D and (cs.shape as BoxShape3D).size.x > 3.0 \
					and Vector2(cs.position.x, cs.position.z).distance_to(Vector2(t.origin.x, t.origin.z)) < 0.1:
				# turned to lie along the trunk
				found = absf(cs.global_basis.x.normalized().dot(Vector3(t.basis.x.x, 0, t.basis.x.z).normalized())) > 0.98
				break
		assert_true(found, "a collider along the trunk at %s" % t.origin)


func test_deadwood_mesh_has_bark_mapped_round_it() -> void:
	var m := Foliage.mesh("FallenLog_1")
	assert_true(m != null, "the Sculta log loads")
	var arr := m.surface_get_arrays(0)
	var uv: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
	assert_eq(uv.size(), (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size(), "a UV per vertex")
	var mat := m.surface_get_material(0) as StandardMaterial3D
	assert_true(mat != null and mat.albedo_texture != null and mat.normal_enabled, "bark texture and normal map")
	# no side triangle spans the seam (that would smear the bark across it);
	# the ends are mapped flat and are not checked here
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
	var corner := func(i: int) -> int: return idx[i] if not idx.is_empty() else i
	var sides := 0
	for t in (idx.size() if not idx.is_empty() else v.size()) / 3:
		var i0: int = corner.call(t * 3)
		var i1: int = corner.call(t * 3 + 1)
		var i2: int = corner.call(t * 3 + 2)
		var fn := (v[i1] - v[i0]).cross(v[i2] - v[i0]).normalized()
		var mid := (v[i0] + v[i1] + v[i2]) / 3.0
		if absf(fn.x) > 0.3 or Vector2(mid.y, mid.z).length() < 0.12:
			continue
		sides += 1
		var span := maxf(uv[i0].x, maxf(uv[i1].x, uv[i2].x)) - minf(uv[i0].x, minf(uv[i1].x, uv[i2].x))
		assert_true(span < 0.75, "side triangle %d spans %.2f of the wrap" % [t, span])
		if span >= 0.75:
			break
	assert_true(sides > 20, "bark sides checked: %d" % sides)


func test_paths_wear_the_ground() -> void:
	var b := _build("greece")
	assert_true(b.paths.size() >= 3, "paths")
	var on := 0.0
	var off := 0.0
	var n := 0
	for pts: PackedVector2Array in b.paths:
		for i in range(2, pts.size() - 2, 4):
			var p := pts[i]
			var d := (pts[i + 1] - pts[i - 1]).normalized()
			on += b.wear_at(p)
			off += b.wear_at(p + Vector2(-d.y, d.x) * 6.0)
			n += 1
	on /= n
	off /= n
	assert_true(on > 0.6, "on a path the ground is trodden (%.2f)" % on)
	assert_true(off < 0.3, "six metres off it the grass is back (%.2f)" % off)


func test_no_grass_tufts_on_the_trodden_line() -> void:
	var b := _build("greece")
	for t: Transform3D in b.foliage_xforms.get("Grass_Common_Short", []):
		var d := b.path_distance(Vector2(t.origin.x, t.origin.z))
		assert_true(d >= RegionBuilder.WEAR_INNER + 0.5, "tuft %.1f m from a path" % d)
		if d < RegionBuilder.WEAR_INNER + 0.5:
			break


func test_frost_and_echo_keep_their_flora() -> void:
	# the woods are for green lands; snowfields and the Echo Realm stay bare
	var b := _build("echo")
	assert_eq(b.woods.size(), 0, "no green woods in the Echo Realm")
	assert_false(b.foliage_xforms.has("FallenLog_1"), "no deadwood kinds added there")
