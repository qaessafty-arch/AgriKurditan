extends TestCase
## Rojan, S5 (docs/ROJAN_SLICE.md): oak woodland on the valley sides and
## poplars by the water, built in code. Where each grows is a pure rule;
## a tree stays inside the triangle budget; the leaves follow the season;
## in the map the trees keep off roads, places and the river, and trunks
## near the player are solid.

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


func test_oaks_grow_on_the_valley_sides_and_poplars_by_the_water() -> void:
	assert_true(RojanTrees.fits("oak", 0.15, 120.0, 200.0, 0.9, 0.5), "an oak in a woodland patch on a valley side")
	assert_false(RojanTrees.fits("oak", 0.15, RojanTrees.OAK_TOP + 20.0, 200.0, 0.9, 0.1), "no oak above the oak line")
	assert_false(RojanTrees.fits("oak", 0.6, 120.0, 200.0, 0.9, 0.1), "no oak on a cliff")
	assert_false(RojanTrees.fits("oak", 0.15, 120.0, 10.0, 0.9, 0.1), "no oak in the river")
	assert_false(RojanTrees.fits("oak", 0.15, 120.0, 200.0, 0.1, 0.5), "open ground between the woods")
	assert_true(RojanTrees.fits("poplar", 0.05, 40.0, 15.0, 0.0, 0.5), "a poplar on the bank")
	assert_false(RojanTrees.fits("poplar", 0.05, 40.0, 5.0, 0.0, 0.5), "not in the water")
	assert_false(RojanTrees.fits("poplar", 0.05, 40.0, 80.0, 0.0, 0.5), "not far from it")


func test_a_tree_is_cheap_and_has_bark_and_leaves() -> void:
	for kind: String in ["oak", "poplar"]:
		for v in RojanTrees.VARIANTS:
			var m := RojanTrees.tree_mesh(kind, v)
			assert_eq(m.get_surface_count(), 2, "%s %d: bark and leaves" % [kind, v])
			var tris := 0
			for i in m.get_surface_count():
				tris += (m.surface_get_arrays(i)[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() / 3
			assert_true(tris <= 400, "%s %d: %d triangles, within 400" % [kind, v, tris])
			var aabb := m.get_aabb()
			if kind == "oak":
				assert_true(aabb.size.y > 4.5 and aabb.size.y < 9.0, "an oak is a low, broad tree (%.1f m)" % aabb.size.y)
			else:
				assert_true(aabb.size.y > 10.0, "a poplar is tall (%.1f m)" % aabb.size.y)


func test_the_leaves_follow_the_season() -> void:
	var winter := Season.land(1 + Season.DAYS * 3, 12.0)
	var summer := Season.land(1 + Season.DAYS, 12.0)
	assert_eq(float(winter.leaves), 0.0, "bare in winter")
	assert_true(float(summer.leaves) > 0.9 and float(summer.turn) < 0.3, "full and green in summer")
	RojanLeaves.set_season(winter.leaves, winter.turn)
	assert_eq(float(RojanLeaves.leaf_material().get_shader_parameter("leaf_amount")), 0.0, "the material is told")


func test_trees_in_the_map_keep_off_roads_places_and_water() -> void:
	rj = (load(Rojan.SCENE_PATH) as PackedScene).instantiate()
	add_child(rj)
	await physics_frames(20)
	var p := rj.player.global_position
	var all := rj.trees.trees_near(Vector2(p.x, p.z), 2000.0)
	assert_true(all.size() >= 30, "trees round the start (got %d)" % all.size())
	var oaks_up := 0
	for t: Vector3 in all:
		var q := Vector2(t.x, t.z)
		assert_true(rj.terrain.road_distance(q) >= 8.0, "not on a road")
		assert_eq(rj.terrain.place_at(q), "", "not in a place")
		assert_true(rj.terrain.river_distance(q) > 9.5, "not in the river")
		if t.y > 60.0:
			oaks_up += 1
	assert_true(oaks_up > 0, "trees on the valley sides")
	# a trunk near the player is solid
	var near := rj.trees.trees_near(Vector2(p.x, p.z), RojanTrees.SOLID - 10.0)
	if near.is_empty():
		print("  no tree within reach of the start; solid trunks not checked here")
		return
	var t0: Vector3 = near[0]
	var space := rj.get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(t0 + Vector3(2.0, 1.2, 0), t0 + Vector3(-2.0, 1.2, 0))
	assert_false(space.intersect_ray(q).is_empty(), "the trunk is solid")


func test_far_trees_stand_on_the_ground_as_it_is_drawn_there() -> void:
	var t := RojanTerrain.new()
	var tr := RojanTrees.new().setup(t)
	tr._last = Vector3(-2900, 0, -2900)
	var hung := 0.0
	var seen := 0
	for c: Vector2i in [Vector2i(12, 12), Vector2i(14, 15), Vector2i(16, 10), Vector2i(10, 17)]:
		var centre := Vector3(tr._origin(c).x + 128.0, 0.0, tr._origin(c).y + 128.0)
		var per: Dictionary = tr._compute(c, "far").per
		for kind: String in per:
			for list: Array in per[kind]:
				for xf: Transform3D in list:
					var p := xf.origin + centre
					hung = maxf(hung, p.y - RojanChunks.drawn_height(t, p.x, p.z, RojanChunks.WIDEST))
					seen += 1
	assert_true(seen > 40, "there are far trees (%d)" % seen)
	assert_true(hung < 0.05, "none hangs over it (%.1f m)" % hung)
	tr.free()
