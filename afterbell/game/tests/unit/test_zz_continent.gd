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
	assert_eq(seen.size(), Continent.OFFSET.size(), "one connected land (%s)" % str(seen.keys()))
	assert_eq(Continent.across("ash", Vector2(0, -81)), "greywood", "north of Ash is the Greywood")
	assert_eq(Continent.across("whitepine", Vector2(0, -81)), "frost", "and the Frostmarch past the Whitepine Reach")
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
	var near := Continent.OFFSET.keys().filter(func(id: String) -> bool:
		return id != "ash" and Continent.tiles_apart(id, "ash") <= 2)
	assert_eq(far.size(), near.size(), "every land within two tiles is in view")
	for mi: MeshInstance3D in far:
		var id := mi.name.trim_prefix("FarLand_")
		var at := Continent.offset(id) - Continent.offset("ash")
		assert_true(mi.position.distance_to(Vector3(at.x, 0, at.y)) < 0.01, "%s stands where it lies" % id)
		assert_true(mi.mesh.get_faces().size() > 300, "%s has a shape" % id)
	for n: Node in rg.builder.root.get_children():
		if n.name.begins_with("HorizonIsland"):
			assert_false(rg.builder._over_land(Vector2(n.position.x, n.position.z)), "no made-up island over a real land")
	assert_true(rg.borders.wards.is_empty(), "nothing is sealed at chapter 3")


func test_walking_over_a_border_streams_the_next_land_in_without_a_reload() -> void:
	Campaign.unlocked_chapter = 3
	await _load("whitepine")
	var scene := rg
	var road := 22.0
	var p := rg.player
	# nearing the border, the Frostmarch is built where it lies
	p.global_position = Vector3(road, rg.builder.height_at(road, -40.0) + 0.3, -40.0)
	await physics_frames(2)
	assert_eq(rg.streamer.wanted(), "frost", "the Frostmarch is wanted as we near its border")
	for i in 240:
		await frames(1)
		if rg.streamer.ready_for("frost"):
			break
	assert_true(rg.streamer.ready_for("frost"), "and built in full before we reach it")
	assert_true(rg.streamer.worst_ms < 120.0, "a few milliseconds a frame (worst %.0f ms here)" % rg.streamer.worst_ms)
	assert_false(rg.builder.far_lands.filter(func(m: MeshInstance3D) -> bool: return m.name == "FarLand_frost")[0].visible,
		"its far mesh gives way to the real land")
	# the real ground is there to stand on, past the border
	var space := rg.get_world_3d().direct_space_state
	var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(road, 30, -90), Vector3(road, -30, -90)))
	assert_false(hit.is_empty(), "solid ground over the border")
	# walk over: the same scene goes on, now in the Frostmarch
	p.global_position = Vector3(road, rg.builder.height_at(road, -79.5) + 0.3, -79.5)
	rg.rig.yaw = 0.3
	await physics_frames(2)
	p.global_position.z = -80.6
	var t_last := Time.get_ticks_usec()
	var swap_worst := 0.0
	for i in 30:
		await frames(1)
		swap_worst = maxf(swap_worst, (Time.get_ticks_usec() - t_last) / 1000.0)
		t_last = Time.get_ticks_usec()
		if rg.region_id == "frost" and not rg.switching:
			break
	# desktop measured ~36 ms; the bound only catches a return of the stall
	assert_true(swap_worst < 120.0, "crossing frame %.1f ms" % swap_worst)
	assert_true(rg == scene and is_instance_valid(scene), "no reload: the same scene")
	assert_eq(rg.region_id, "frost", "we are in the Frostmarch")
	assert_eq(rg.builder.region_id, "frost", "on its ground")
	assert_near(p.global_position.x, road, 0.01, "same road")
	assert_between(p.global_position.z, 78.5, 80.0, "just inside its southern border: no jump")
	assert_near(rg.rig.yaw, 0.3, 0.001, "looking the same way")
	assert_true(rg.npcs.size() > 0, "its villagers are about")
	assert_true(rg.npcs.values().all(func(n: NPC) -> bool: return n.get_parent() == rg.land), "its villagers, in its land")
	assert_eq(rg.streamer.id, "whitepine", "the Reach stays built behind us")
	assert_true(rg.streamer.ready_for("whitepine"), "ready to walk back into")
	assert_false(rg.builder.far_lands.filter(func(m: MeshInstance3D) -> bool: return m.name == "FarLand_whitepine")[0].visible,
		"the Reach shows as the real land, not its far mesh")
	assert_true(rg.borders != null and rg.ocean != null, "the Frostmarch's borders and sea are set up")
	# and back again, at once
	p.global_position = Vector3(road, rg.builder.height_at(road, 79.5) + 0.3, 79.5)
	await physics_frames(2)
	p.global_position.z = 80.6
	for i in 30:
		await physics_frames(1)
		if rg.region_id == "whitepine" and not rg.switching:
			break
	assert_eq(rg.region_id, "whitepine", "back in the Reach, still no reload")
	assert_between(p.global_position.z, -80.0, -78.5, "just inside the Reach's northern border")


func test_a_sealed_land_is_warded_and_its_border_holds() -> void:
	Campaign.unlocked_chapter = 1
	await _load("ash")
	assert_true(rg.borders.wards.is_empty(), "the wilds round Ash are open from the start")
	rg.queue_free()
	await frames(2)
	await _load("fading_fen")
	assert_true(rg.borders.wards.has("echo"), "the Echo pass is warded at the fen's far side (chapter 2)")
	assert_false(rg.borders.wards.has("hushwood"), "the way back is open")
	rg.queue_free()
	await frames(2)
	await _load("sunheath")
	assert_true(rg.borders.wards.has("greece"), "the Aegean pass is warded (chapter 3)")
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
	assert_eq(rg.borders._heralded, "greywood", "the Greywood is named ahead")
