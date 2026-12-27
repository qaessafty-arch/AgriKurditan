extends TestCase
## B19: a big scene builds in slices behind the loading screen, so a phone
## can leave the app and come back while it loads; and its houses are put
## together without asking the graphics chip for every box.


func after_each() -> void:
	LoadPacer.end()
	LoadPacer.slice = LoadPacer.SLICE_MS


func test_it_only_waits_during_a_paced_load() -> void:
	var seen := [0]
	var count := func() -> void: seen[0] += 1
	get_tree().process_frame.connect(count)
	OS.delay_msec(LoadPacer.SLICE_MS + 5)
	await LoadPacer.breathe()
	assert_eq(seen[0], 0, "off: a build stays in one call")
	LoadPacer.begin()
	await LoadPacer.breathe()
	assert_eq(seen[0], 0, "the slice is not used up yet")
	OS.delay_msec(LoadPacer.SLICE_MS + 5)
	await LoadPacer.breathe()
	assert_eq(seen[0], 1, "used up: a frame goes back to the game")
	get_tree().process_frame.disconnect(count)


## The map built in slices is the map built in one go, nothing on it moves
## until it is whole, and leaving the app half way neither breaks nor saves it.
func test_rojan_in_slices_is_the_same_map() -> void:
	Campaign.new_campaign()
	var ps: PackedScene = load(Rojan.SCENE_PATH)
	var one: Rojan = ps.instantiate()
	add_child(one)
	assert_false(one.building, "in one call without a loading screen")
	var want := _facts(one)
	one.queue_free()
	await frames(2)
	LoadPacer.begin()
	var rj: Rojan = ps.instantiate()
	add_child(rj)
	assert_true(rj.building, "still building when the call returns")
	var n := 0
	var bar := 0.0
	var hour := float(Campaign.world.hour)
	var until := Time.get_ticks_msec() + 60000
	while rj.building and Time.get_ticks_msec() < until:
		assert_true(rj.progress >= bar, "the bar never goes back")
		bar = rj.progress
		if n == 5:
			get_tree().root.propagate_notification(NOTIFICATION_APPLICATION_PAUSED)
			get_tree().root.propagate_notification(NOTIFICATION_APPLICATION_RESUMED)
		n += 1
		await get_tree().process_frame
	LoadPacer.end()
	assert_true(n > 10, "it took many frames (%d)" % n)
	assert_eq(rj.progress, 1.0)
	assert_eq(float(Campaign.world.hour), hour, "the clock stood still meanwhile")
	assert_eq(rj.process_mode, Node.PROCESS_MODE_INHERIT, "and everything moves now")
	assert_true(_facts(rj) == want, "the same map")
	rj.queue_free()
	await frames(2)


## The host went away, or the player left, while the map was still going up:
## its builders went on in a map that was gone, and the game crashed.
func test_leaving_while_it_loads_stops_the_builders() -> void:
	Campaign.new_campaign()
	var ps: PackedScene = load(Rojan.SCENE_PATH)
	LoadPacer.slice = 0
	# in the village, and in the market town: its builder belongs to no one on the map
	for place: String in ["old_village", RojanTown.ID]:
		var c: Vector2 = RojanTerrain.PLACES[place].at
		var there := func(rj: Rojan) -> bool:
			var b: Array = rj.settlements.buildings if rj.settlements else []
			return not b.is_empty() and Vector2(b[-1].position.x, b[-1].position.z).distance_to(c) < 40.0
		LoadPacer.begin()
		var rj: Rojan = ps.instantiate()
		add_child(rj)
		var until := Time.get_ticks_msec() + 60000
		while rj.building and not there.call(rj) and Time.get_ticks_msec() < until:
			await get_tree().process_frame
		var none: Array[Node3D] = []
		var stood := rj.settlements.buildings if rj.settlements else none
		var n := stood.size()
		assert_true(rj.building, "left at %s, half built" % place)
		rj.queue_free()
		await frames(40)            # a script error here fails the test
		assert_eq(stood.size(), n, "no house was added after it")
		LoadPacer.end()
	assert_false(get_tree().root.disable_3d, "the picture is on again")


func _facts(rj: Rojan) -> Array:
	var spots := []
	for b in rj.settlements.buildings:
		spots.append([b.name, b.position.snappedf(0.001), b.rotation.y])
	return [spots, rj.chunks.chunks.size(), rj.settlements.props.size(), rj.forces.soldiers.size(),
		rj.wildlife.animals.size(), rj.scatter.cells.size(), rj.grass.cells.size(), rj.player.position.snappedf(0.01)]


## The same corners, normals, UVs and triangles as the engine's own join.
func test_gathered_shapes_match_the_engines_own() -> void:
	var g := MeshGather.new()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 3:
		var bm := BoxMesh.new()
		bm.size = Vector3(1.0 + i, 0.4 + i, 2.0)
		bm.subdivide_height = i
		var xf := Transform3D(Basis(Vector3.UP, 0.7 * i), Vector3(i, 2, -i))
		st.append_from(bm, 0, xf)
		g.box(xf, bm.size, Vector3i(0, i, 0))
	st.generate_tangents()
	var a := st.commit().surface_get_arrays(0)
	var b := g.commit().surface_get_arrays(0)
	assert_eq(b[Mesh.ARRAY_INDEX], a[Mesh.ARRAY_INDEX])
	for ch: int in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_TEX_UV]:
		assert_eq(b[ch].size(), a[ch].size())
		for i in mini(a[ch].size(), b[ch].size()):
			if a[ch][i].distance_to(b[ch][i]) > 0.002:
				assert_true(false, "channel %d differs at %d" % [ch, i])
				break
	assert_eq(b[Mesh.ARRAY_TANGENT].size(), a[Mesh.ARRAY_TANGENT].size())


func test_colours_reach_back_over_what_had_none() -> void:
	var g := MeshGather.new()
	g.box(Transform3D.IDENTITY, Vector3.ONE)
	var red := PackedColorArray()
	red.resize(MeshGather.box_points(Vector3.ONE).size())
	red.fill(Color.RED)
	g.box(Transform3D.IDENTITY, Vector3.ONE, Vector3i.ZERO, red)
	assert_eq(g.colors.size(), g.verts.size())
	assert_eq(g.colors[0], Color.WHITE)
	assert_eq(g.colors[-1], Color.RED)


func test_a_cut_box_has_a_light_copy_of_the_same_size() -> void:
	var g := MeshGather.new()
	g.box(Transform3D.IDENTITY, Vector3(4, 3, 0.5), Vector3i(3, 5, 0))
	assert_true(g.light.size() < g.indices.size() / 2, "%d corners for %d" % [g.light.size(), g.indices.size()])
	var box := AABB(g.verts[g.light[0]], Vector3.ZERO)
	for i in g.light:
		box = box.expand(g.verts[i])
	assert_true(box.size.is_equal_approx(Vector3(4, 3, 0.5)), "as big as the full one (%s)" % box.size)
	assert_eq(g.commit(null, 0.05).get_surface_count(), 1)
