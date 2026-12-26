extends TestCase
## The forest slice (docs/claude/ENVIRONMENT_AUDIT.md §5): a closed stand of
## Zagros woodland and a flowering meadow beside it. Where they are and what
## grows where are pure rules (RojanForest); the new species stay cheap and
## the far crowns cheaper; in the map the stand is dense, its trunks keep
## their spacing and off roads and places, far forest cells draw crowns
## only, the meadow's tall grass grows in the meadow and nowhere else, and
## the ground reads the stand and the meadow.

var rj: Rojan


func before_each() -> void:
	Campaign.new_campaign()


func after_each() -> void:
	if is_instance_valid(rj):
		rj.queue_free()
	rj = null
	RojanLeaves.set_season(1.0, 0.0)
	get_tree().paused = false
	await frames(2)


func _stand() -> Vector2:
	return RojanForest.STANDS[0][0]


func _meadow() -> Vector2:
	return RojanForest.MEADOWS[0][0]


## A spot well away from every stand (the forest plan for the default seed).
func _open_ground() -> Vector2:
	RojanForest.plan(RojanTerrain.new())
	for x in range(-1800, 1801, 50):
		for z in range(-1800, 1801, 50):
			var p := Vector2(x, z)
			if RojanForest.weight(p) == 0.0 and RojanForest.weight(p + Vector2(40, 40)) == 0.0 and not RojanForest.touches(p, 16.0):
				return p
	return Vector2.INF


func test_stands_spread_over_the_whole_map_off_places_and_roads() -> void:
	var t := RojanTerrain.new()
	RojanForest.plan(t)
	var st: Array = RojanForest.stands
	assert_eq(st[0][0], RojanForest.STANDS[0][0], "the slice's stand stays the first")
	assert_eq(RojanForest.meadows[0][0], RojanForest.MEADOWS[0][0], "and its meadow")
	assert_true(st.size() >= 20, "stands across the map: %d" % st.size())
	assert_true(RojanForest.meadows.size() > 1, "meadows beside some: %d" % RojanForest.meadows.size())
	var quarters := {}
	for s: Array in st:
		var c: Vector2 = s[0]
		quarters[Vector2i(signi(int(c.x)), signi(int(c.y)))] = true
		assert_true(t.road_distance(c) >= 45.0, "a stand's heart is off the road at %s" % c)
		for id: String in RojanTerrain.PLACES:
			var pl: Dictionary = RojanTerrain.PLACES[id]
			assert_true(c.distance_to(pl.at) > float(pl.radius) + float(s[1]) * 0.5, "%s is not in the wood at %s" % [id, c])
	assert_eq(quarters.size(), 4, "in all four quarters of the map")
	for id: String in RojanTerrain.PLACES:
		assert_true(RojanForest.weight(RojanTerrain.PLACES[id].at) < 0.5, "%s stands in the open" % id)
	# the same plan on every machine: planning again gives the same stands
	var first := str(st)
	RojanForest._planned = -1
	RojanForest.plan(t)
	assert_eq(str(RojanForest.stands), first, "the plan is the seed's")
	var cover := 0
	for x in range(-1950, 1951, 100):
		for z in range(-1950, 1951, 100):
			if RojanForest.weight(Vector2(x, z)) > 0.5:
				cover += 1
	assert_between(cover / 1600.0, 0.12, 0.45, "a closed forest on part of the map, not all")


func test_the_stand_and_the_meadow_have_soft_ragged_edges() -> void:
	var c := _stand()
	var r: float = RojanForest.STANDS[0][1]
	assert_near(RojanForest.weight(c), 1.0, 0.001, "full in the heart of the stand")
	assert_eq(RojanForest.weight(c + Vector2(r * 2.0, 0)), 0.0, "nothing well outside it")
	# along a ring through the edge some points are in, some out: ragged
	var inside := 0
	var between := 0
	for i in 36:
		var w := RojanForest.weight(c + Vector2.from_angle(TAU * i / 36.0) * (r - RojanForest.EDGE * 0.5))
		if w > 0.95:
			inside += 1
		elif w > 0.0:
			between += 1
	assert_true(between > 0, "the edge thins out (%d points thinning)" % between)
	assert_true(inside < 36, "the edge is not a circle")
	assert_near(RojanForest.meadow(_meadow()), 1.0, 0.001, "the meadow's middle")
	assert_eq(RojanForest.meadow(_meadow() + Vector2(500, 0)), 0.0, "no meadow far off")
	assert_eq(RojanForest.weight(_meadow()), 0.0, "the meadow is open ground, not forest")
	assert_true(RojanForest.touches(c - Vector2(10, 10), 20.0), "a square in the stand touches it")
	assert_false(RojanForest.touches(_open_ground(), 16.0), "a square of open ground does not")


func test_species_follow_the_slope_the_water_and_the_edge() -> void:
	assert_eq(RojanForest.species(1.0, 300.0, 300.0, 0.5), "oak", "oak is the stand's main tree")
	assert_eq(RojanForest.species(1.0, 120.0, 300.0, 0.1), "walnut", "walnut low down")
	assert_eq(RojanForest.species(1.0, 300.0, 40.0, 0.1), "walnut", "walnut near water")
	assert_eq(RojanForest.species(1.0, 260.0, 300.0, 0.1), "maple", "maple up the slope")
	assert_eq(RojanForest.species(0.3, 260.0, 300.0, 0.1), "sapling", "young trees at the edge")
	assert_eq(RojanForest.species(0.3, 260.0, 300.0, 0.5), "pear", "wild pear at the edge")
	assert_false(RojanForest.ground_fits(0.7, 200.0, 300.0), "no trees on a cliff")
	assert_false(RojanForest.ground_fits(0.1, RojanTrees.OAK_TOP + 10.0, 300.0), "none above the oak line")
	assert_false(RojanForest.ground_fits(0.1, 200.0, 5.0), "none in the river")
	assert_true(RojanForest.ground_fits(0.2, 200.0, 300.0), "a valley side")


func test_the_wood_grows_in_groves_glades_and_a_shrub_belt() -> void:
	# groves: a smooth field with real highs and lows, the same everywhere
	var lo := 1.0
	var hi := 0.0
	var jump := 0.0
	for x in range(-1000, 1000, 50):
		for z in range(-1000, 1000, 50):
			var p := Vector2(x, z)
			var g := RojanForest.grove(p)
			lo = minf(lo, g)
			hi = maxf(hi, g)
			jump = maxf(jump, absf(g - RojanForest.grove(p + Vector2(5, 0))))
	assert_true(lo < 0.25 and hi > 0.75, "groves differ across the map (%.2f-%.2f)" % [lo, hi])
	assert_true(jump < 0.15, "and change smoothly, not tree by tree (%.2f in 5 m)" % jump)
	assert_eq(RojanForest.grove(Vector2(123, -456)), RojanForest.grove(Vector2(123, -456)), "the same on every call")
	# species gather in them: walnut in one kind of grove, maple in the other
	var walnut := [0, 0]
	var maple := [0, 0]
	for i in 100:
		var roll := i / 100.0
		for j in 2:
			var g := 0.9 if j == 0 else 0.1
			walnut[j] += 1 if RojanForest.species(1.0, 120.0, 300.0, roll, g) == "walnut" else 0
			maple[j] += 1 if RojanForest.species(1.0, 260.0, 300.0, roll, g) == "maple" else 0
	assert_true(walnut[0] > walnut[1] * 3, "walnut groves (%d against %d in 100)" % walnut)
	assert_true(maple[1] > maple[0] * 3, "maple groves (%d against %d in 100)" % maple)
	# glades: small openings, most of the floor still wooded
	var open := 0
	var n := 0
	for x in range(-1000, 1000, 8):
		for z in range(-1000, 1000, 40):
			n += 1
			open += 1 if RojanForest.glade_keep(Vector2(x, z)) < 0.5 else 0
	var share := float(open) / n
	assert_between(share, 0.02, 0.25, "glades open %.0f%% of the floor" % (share * 100.0))
	# trees grow larger towards the heart; a few veterans stand out
	assert_true(RojanForest.tree_scale(1.0, 1.1, 0.5) > RojanForest.tree_scale(0.3, 1.1, 0.5), "larger in the heart than at the edge")
	assert_true(RojanForest.tree_scale(1.0, 1.1, 0.99) > RojanForest.tree_scale(1.0, 1.1, 0.5) * 1.2, "a veteran tree")
	# bushes crowd the margin, fewer in the shade, none outside
	assert_true(RojanForest.bush_chance(0.5) > RojanForest.bush_chance(1.0), "more bushes at the margin than in the heart")
	assert_true(RojanForest.bush_chance(1.0) > RojanForest.bush_chance(0.1), "some under the canopy")
	assert_eq(RojanForest.bush_chance(0.0), 0.0, "none outside the wood")


func test_new_species_are_cheap_and_far_crowns_cheaper() -> void:
	for kind: String in RojanForest.KINDS:
		for v in RojanTrees.VARIANTS:
			var m := RojanTrees.tree_mesh(kind, v)
			assert_eq(m.get_surface_count(), 2, "%s %d: bark and leaves" % [kind, v])
			var tris := 0
			for si in m.get_surface_count():
				tris += (m.surface_get_arrays(si)[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() / 3
			assert_true(tris < 400, "%s %d: %d triangles" % [kind, v, tris])
		assert_true(RojanForest.far_fit(kind).basis.get_scale().x > 0.5, "%s has a far crown's size" % kind)
	var far := RojanForest.far_mesh()
	var ftris := (far.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() / 3
	assert_true(ftris <= 6, "a far crown: %d triangles" % ftris)
	assert_true(RojanForest.far_fit("walnut").origin.y > RojanForest.far_fit("bush").origin.y, "a walnut's crown sits high")
	# the maple's leaves carry their autumn red in the vertex colour
	var maple := RojanTrees.tree_mesh("maple", 0)
	var cols := maple.surface_get_arrays(1)[Mesh.ARRAY_COLOR] as PackedColorArray
	assert_true(cols.size() > 0 and cols[0].a > 0.9, "maple turns red")
	var oak := RojanTrees.tree_mesh("oak", 0)
	var ocols := oak.surface_get_arrays(1)[Mesh.ARRAY_COLOR] as PackedColorArray
	assert_true(ocols.size() > 0 and is_equal_approx(ocols[0].a, 0.0), "oak keeps its gold and brown")
	RojanLeaves.set_season(0.0, 1.0)
	assert_eq(float(RojanForest.far_material().get_shader_parameter("leaf_amount")), 0.0, "far crowns bare in winter too")


func test_the_stand_is_dense_spaced_and_off_roads() -> void:
	rj = (load(Rojan.SCENE_PATH) as PackedScene).instantiate()
	add_child(rj)
	await physics_frames(10)
	var c := _stand()
	rj.trees.build_all_now(rj.terrain.ground(c), 400.0)
	var heart := rj.trees.trees_near(c, 100.0)
	assert_true(heart.size() > 150, "a closed stand: %d trees within 100 m of its heart" % heart.size())
	var kinds := {}
	for cell: Node3D in rj.trees.cells.values():
		for mi in cell.get_children():
			if mi is MultiMeshInstance3D:
				kinds[str(mi.name).get_slice("_", 0)] = true
	for k: String in ["oak", "maple", "bush"]:
		assert_true(kinds.has(k), "%s in the stand" % k)
	var spots := rj.trees.trees_near(c, 400.0)
	for i in spots.size():
		var a := Vector2(spots[i].x, spots[i].z)
		assert_true(rj.terrain.road_distance(a) >= 8.0, "not on a road")
		assert_eq(rj.terrain.place_at(a), "", "not in a place")
	# trunks of the closed stand keep their room
	var close := 0
	for i in heart.size():
		for j in range(i + 1, heart.size()):
			if Vector2(heart[i].x, heart[i].z).distance_to(Vector2(heart[j].x, heart[j].z)) < RojanTrees.SPACING - 0.01:
				close += 1
	assert_eq(close, 0, "no two trunks closer than %.0f m" % RojanTrees.SPACING)


func test_far_forest_cells_draw_crowns_only() -> void:
	rj = (load(Rojan.SCENE_PATH) as PackedScene).instantiate()
	add_child(rj)
	await physics_frames(10)
	if rj.trees.far_reach <= 0.0:
		print("  low preset: no far crowns; not checked")
		return
	# stand 1000 m east of the stand: its cells are past the tree reach
	var at := rj.terrain.ground(_stand() + Vector2(1000, 0))
	rj.trees.build_all_now(at, 2500.0)
	var far_cells := 0
	for cell: Node3D in rj.trees.cells.values():
		if str(cell.get_meta("mode", "")) != "far":
			continue
		far_cells += 1
		var batches := 0
		for ch in cell.get_children():
			assert_false(ch is StaticBody3D, "no trunks to bump into far away")
			if ch is MultiMeshInstance3D:
				batches += 1
				var mm := (ch as MultiMeshInstance3D).multimesh
				assert_eq(mm.mesh.get_surface_count(), 1, "a crown card set, not a tree")
				assert_true(mm.instance_count > 0, "crowns in the far cell")
				assert_true(mm.use_colors, "each crown tinted by its kind")
		assert_true(batches <= 1, "a far cell is one batch (%d)" % batches)
	assert_true(far_cells > 0, "the stand is seen from 1 km as far crowns (%d cells)" % far_cells)


func test_the_meadow_grows_tall_grass_only_in_the_meadow() -> void:
	rj = (load(Rojan.SCENE_PATH) as PackedScene).instantiate()
	add_child(rj)
	await physics_frames(10)
	var m := rj.grass.meadow
	assert_true(m != null, "the grass keeps a meadow layer")
	rj.grass.build_all_now(rj.terrain.ground(_meadow()))
	assert_true(m.clump_count() > 100, "tall grass in the meadow (%d clumps)" % m.clump_count())
	for mi: MultiMeshInstance3D in m.cells.values():
		for r: Vector3 in mi.get_meta("roots", PackedVector3Array()):
			assert_true(RojanForest.meadow(Vector2(r.x, r.z)) > 0.0, "a clump inside the meadow")
	rj.grass.build_all_now(rj.terrain.ground(RojanTerrain.PLACES.peshmerga_base.at))
	assert_eq(m.clump_count(), 0, "none at the base, far from the meadow")


func test_the_ground_reads_the_stand_and_the_meadow() -> void:
	var t := RojanTerrain.new()
	var mat := Rojan.terrain_material(t)
	var tex := mat.get_shader_parameter("forest_mask") as Texture2D
	assert_true(tex != null, "the ground has the forest mask")
	assert_true(mat.get_shader_parameter("litter_alb") is Texture2D, "and the leaf litter")
	var img := tex.get_image()
	var px := func(p: Vector2) -> Color:
		var q := (p + Vector2.ONE * RojanTerrain.HALF) / RojanTerrain.SIZE * img.get_width()
		return img.get_pixel(int(q.x), int(q.y))
	assert_true((px.call(_stand()) as Color).r > 0.9, "the stand is marked")
	assert_true((px.call(_meadow()) as Color).g > 0.9, "the meadow is marked")
	assert_near((px.call(_open_ground()) as Color).r, 0.0, 0.01, "nothing on open ground")
	# every planned stand is marked, not only the slice's
	var marked := 0
	for st: Array in RojanForest.stands:
		if (px.call(st[0]) as Color).r > 0.5:
			marked += 1
	assert_eq(marked, RojanForest.stands.size(), "every stand on the ground")


func test_forest_cells_stream_in_without_stalling_a_frame() -> void:
	# a forest cell's trees took 0.25-0.4 s to plant here, all on the main
	# thread, and its trunks 0.1 s more; they are planted on a worker thread
	# now, and the trunks share a few shapes on one body
	var t := RojanTerrain.new()
	var tr := RojanTrees.new().setup(t)
	add_child(tr)
	var focus := Node3D.new()
	add_child(focus)
	var stand: Vector2 = RojanForest.stands[5][0]
	focus.global_position = t.ground(stand)
	tr.focus = focus
	var worst := 0
	var built := 0
	var forest := 0
	# frames run as fast as they can here: wait on the clock, not a count
	var t_end := Time.get_ticks_msec() + 30000
	while Time.get_ticks_msec() < t_end:
		var t0 := Time.get_ticks_usec()
		await frames(1)
		worst = maxi(worst, Time.get_ticks_usec() - t0)
		built = tr.cells.size()
		forest = 0
		for c: Vector2i in tr.cells:
			if RojanForest.touches(tr._origin(c), RojanTrees.CELL):
				forest += 1
		if forest >= 4:
			break
	assert_true(forest >= 4, "forest cells streamed in (%d of %d cells)" % [forest, built])
	assert_true(tr.trees_near(stand, 100.0).size() > 100, "the stand's trees are there")
	assert_true(worst < 150000, "no frame held for the planting: worst %.0f ms" % (worst / 1000.0))
	focus.queue_free()
	tr.queue_free()


func test_short_grass_thins_under_the_closed_stand() -> void:
	rj = (load(Rojan.SCENE_PATH) as PackedScene).instantiate()
	add_child(rj)
	await physics_frames(10)
	var deep := _stand()
	var kept := 0
	for i in 200:
		if rj.grass._spot_ok(deep, i / 200.0):
			kept += 1
	assert_between(kept / 200.0, 0.4, 0.65, "about half the clumps kept in the deep stand (F66: the reference is green under its trees)")
	var open := _open_ground()
	assert_true(rj.grass._spot_ok(open, 0.99), "open ground keeps its grass")
