extends TestCase
## One map (Continent): every realm is a land on one continent, joined to
## its neighbours by passes that meet at the border at the same height;
## the other lands are drawn where they lie; walking over a border goes
## on into the next land at the same spot; a sealed land's pass is warded
## and its border pushes you back; the waystones still work.

var rg: Region


func before_each() -> void:
	Campaign.new_campaign()
	Reactions.reset()


func after_each() -> void:
	if is_instance_valid(rg):
		rg.queue_free()
	rg = null
	Region.region_override = ""
	Region.arrive_at = Vector3.INF
	Region.arrive_from = ""
	Reactions.reset()
	Weather.set_snow(0.0)
	Campaign.new_campaign()
	await frames(2)


func _load(id: String) -> void:
	Region.region_override = id
	rg = (load(Region.SCENE_PATH) as PackedScene).instantiate()
	add_child(rg)
	rg.borders.load_scene = false
	await frames(3)


func test_every_realm_is_on_the_continent_and_linked() -> void:
	for id: String in RegionData.REGIONS:
		assert_true(Continent.has(id), "%s is on the continent" % id)
		assert_eq(float(RegionData.region(id).size), Continent.TILE, "%s fills its square" % id)
		assert_eq(Continent.realm_at(Continent.offset(id)), id, "its centre is its own")
	# every land can be walked to from every other
	var seen := {"ash": true}
	var todo := ["ash"]
	while not todo.is_empty():
		for n: String in Continent.neighbours(todo.pop_back()):
			if not seen.has(n):
				seen[n] = true
				todo.append(n)
	assert_eq(seen.size(), RegionData.REGIONS.size(), "one connected land (%s)" % str(seen.keys()))
	assert_eq(Continent.across("ash", Vector2(0, -81)), "frost", "north of Ash is the Frostmarch")
	assert_eq(Continent.across("ash", Vector2(0, -70)), "", "but not yet")
	assert_eq(Continent.across("ash", Vector2(81, 0)), "", "east of Ash is open sea")


func test_passes_meet_at_the_border_on_land() -> void:
	for p: Dictionary in Continent.PASSES:
		var a := RegionBuilder.new(RegionData.region(p.a))
		var b := RegionBuilder.new(RegionData.region(p.b))
		var pa: Dictionary = (a.passes.filter(func(x: Dictionary) -> bool: return x.to == p.b))[0]
		var pb: Dictionary = (b.passes.filter(func(x: Dictionary) -> bool: return x.to == p.a))[0]
		var ea: Vector2 = Continent.carry(pa.edge, p.a, p.b)
		assert_true(ea.distance_to(pb.edge) < 0.01, "%s-%s: both roads reach the same border point" % [p.a, p.b])
		var side := Vector2(-pa.dir.y, pa.dir.x)
		var worst := 0.0
		for k in range(-30, 31, 2):
			var qa: Vector2 = pa.edge + side * k
			var qb := Continent.carry(qa, p.a, p.b)
			worst = maxf(worst, absf(a.height_at(qa.x, qa.y) - b.height_at(qb.x, qb.y)))
		assert_true(worst < 0.05, "%s-%s: the two lands meet at the border (worst step %.3f m)" % [p.a, p.b, worst])
		for bld: RegionBuilder in [a, b]:
			var ps: Dictionary = pa if bld == a else pb
			var low := INF
			for i in 21:
				var q: Vector2 = (ps.from as Vector2).lerp(ps.edge, i / 20.0)
				low = minf(low, bld.height_at(q.x, q.y))
			assert_true(low > RegionBuilder.SEA_LEVEL + 1.0, "%s's road to %s stays dry (lowest %.2f m)" % [bld.region_id, ps.to, low])
			for aid: String in bld.data.areas:
				var c: Vector2 = bld.data.areas[aid].center
				var d := c.distance_to(Geometry2D.get_closest_point_to_segment(c, ps.from, ps.edge))
				assert_true(d > bld.area_radius(aid), "%s: the pass misses %s" % [bld.region_id, aid])


func test_the_other_lands_are_drawn_where_they_lie() -> void:
	Campaign.unlocked_chapter = 3
	await _load("ash")
	var far := rg.builder.far_lands
	assert_eq(far.size(), Continent.OFFSET.size() - 1, "every other land is in view")
	for mi: MeshInstance3D in far:
		var id := mi.name.trim_prefix("FarLand_")
		var at := Continent.offset(id) - Continent.offset("ash")
		assert_true(mi.position.distance_to(Vector3(at.x, 0, at.y)) < 0.01, "%s stands where it lies" % id)
		assert_true(mi.mesh.get_faces().size() > 300, "%s has a shape" % id)
	for n: Node in rg.builder.root.get_children():
		if n.name.begins_with("HorizonIsland"):
			assert_false(rg.builder._over_land(Vector2(n.position.x, n.position.z)), "no made-up island over a real land")
	assert_true(rg.borders.wards.is_empty(), "nothing is sealed at chapter 3")


func test_walking_over_a_border_goes_on_into_the_next_land() -> void:
	Campaign.unlocked_chapter = 3
	await _load("ash")
	var road := 22.0
	rg.player.global_position = Vector3(road, rg.builder.height_at(road, -79.0) + 0.2, -79.0)
	rg.player.facing = Vector3.FORWARD
	rg.rig.yaw = 0.3
	await physics_frames(2)
	assert_false(rg.borders.crossing, "still in Ash at the border")
	rg.player.global_position.z = -80.6
	await physics_frames(2)
	assert_true(rg.borders.crossing, "over it, we go on")
	assert_eq(Region.region_override, "frost", "into the Frostmarch")
	var at := Region.arrive_at
	rg.queue_free()
	await frames(2)
	Region.arrive_at = at
	await _load("frost")
	var p := rg.player.global_position
	assert_near(p.x, road, 0.01, "same road")
	assert_between(p.z, 75.0, 77.0, "a step in from Frost's southern border")
	assert_near(p.y, rg.builder.height_at(p.x, p.z) + 0.3, 0.4, "on the pass")
	assert_near(rg.rig.yaw, 0.3, 0.001, "looking the same way")
	assert_false(rg.borders.crossing, "and not straight back")
	assert_true(rg.builder.far_lands.any(func(m: MeshInstance3D) -> bool: return m.name == "FarLand_ash"), "Ash is behind us")


func test_a_sealed_land_is_warded_and_its_border_holds() -> void:
	Campaign.unlocked_chapter = 1
	await _load("ash")
	assert_true(rg.borders.wards.has("greece"), "the Aegean pass is warded (chapter 3)")
	assert_true(rg.borders.wards.has("echo"), "and the Echo pass (chapter 2)")
	assert_false(rg.borders.wards.has("frost"), "the Frostmarch is open")
	# the ward stands across the road
	var w: MeshInstance3D = rg.borders.wards["greece"]
	assert_near(w.global_position.x, 46.0, 0.5, "on the road")
	assert_between(w.global_position.z, 76.0, 79.0, "just short of the border")
	# swim round it and the border still holds
	rg.player.global_position = Vector3(-10, 0.0, 80.8)
	await physics_frames(2)
	assert_false(rg.borders.crossing, "no way into a sealed land")
	assert_true(rg.player.global_position.z <= 80.0, "pushed back (%.2f)" % rg.player.global_position.z)
	assert_eq(rg.borders.blocked("greece").contains("sealed"), true, "and told why")


func test_waystones_still_take_you_across() -> void:
	Campaign.unlocked_chapter = 3
	await _load("frost")
	assert_true(rg.portals.size() >= 1, "the Frostmarch keeps its waystone")
	assert_eq(str(rg.data.portals[0].to), "ash", "to Ash")


func test_maps_show_the_continent() -> void:
	Campaign.unlocked_chapter = 2
	var c := ContinentMap.new()
	c.region_id = "ash"
	c.size = Vector2(400, 400)
	add_child(c)
	var ash := c.to_map(Continent.offset("ash"))
	assert_true(c.to_map(Continent.offset("frost")).y < ash.y, "north is up")
	assert_true(c.to_map(Continent.offset("echo")).x < ash.x, "west is left")
	for id: String in Continent.OFFSET:
		var p := c.to_map(Continent.offset(id))
		assert_true(Rect2(Vector2.ZERO, c.size).has_point(p), "%s is on the map" % id)
	await frames(2)   # draws without error
	c.queue_free()
	var panel := LoadoutPanel.new()
	panel.map_region = "ash"
	add_child(panel)
	await frames(2)
	var flip := panel.find_child("MapToggle", true, false) as Button
	var world := panel.find_child("ContinentMap", true, false) as Control
	assert_true(flip != null and world != null, "the map has a Continent view")
	if flip and world:
		flip.pressed.emit()
		assert_true(world.visible, "one tap shows the continent")
		flip.pressed.emit()
		assert_false(world.visible, "and back to this land")
	panel.queue_free()
	await frames(1)


func test_nearing_a_border_names_the_land_ahead() -> void:
	Campaign.unlocked_chapter = 3
	await _load("ash")
	rg.player.global_position = Vector3(22, rg.builder.height_at(22, -66) + 0.2, -66)
	await physics_frames(2)
	assert_eq(rg.borders._heralded, "frost", "the Frostmarch is named ahead")
