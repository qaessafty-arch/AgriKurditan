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
	RojanTrees.set_season(1.0, 0.0)
	get_tree().paused = false
	await frames(2)


func _stand() -> Vector2:
	return RojanForest.STANDS[0][0]


func _meadow() -> Vector2:
	return RojanForest.MEADOWS[0][0]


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
	assert_false(RojanForest.touches(Vector2(1500, -1500), 256.0), "a far square does not")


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


func test_new_species_are_cheap_and_far_crowns_cheaper() -> void:
	for kind: String in RojanForest.KINDS:
		for v in RojanTrees.VARIANTS:
			var m := RojanTrees.tree_mesh(kind, v)
			assert_eq(m.get_surface_count(), 2, "%s %d: bark and leaves" % [kind, v])
			var tris := 0
			for si in m.get_surface_count():
				tris += (m.surface_get_arrays(si)[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() / 3
			assert_true(tris < 400, "%s %d: %d triangles" % [kind, v, tris])
		var far := RojanForest.far_mesh(kind)
		var ftris := (far.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() / 3
		assert_true(ftris <= 6, "%s far crown: %d triangles" % [kind, ftris])
	# the maple's leaves carry their autumn red in the vertex colour
	var maple := RojanTrees.tree_mesh("maple", 0)
	var cols := maple.surface_get_arrays(1)[Mesh.ARRAY_COLOR] as PackedColorArray
	assert_true(cols.size() > 0 and cols[0].a > 0.9, "maple turns red")
	var oak := RojanTrees.tree_mesh("oak", 0)
	var ocols := oak.surface_get_arrays(1)[Mesh.ARRAY_COLOR] as PackedColorArray
	assert_true(ocols.size() > 0 and is_equal_approx(ocols[0].a, 0.0), "oak keeps its gold and brown")
	RojanTrees.set_season(0.0, 1.0)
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
		for ch in cell.get_children():
			assert_false(ch is StaticBody3D, "no trunks to bump into far away")
			if ch is MultiMeshInstance3D:
				var mm := (ch as MultiMeshInstance3D).multimesh
				assert_eq(mm.mesh.get_surface_count(), 1, "a crown card set, not a tree")
				assert_true(mm.instance_count > 0, "crowns in the far cell")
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
	assert_near((px.call(Vector2(1500, -1500)) as Color).r, 0.0, 0.01, "nothing far away")
