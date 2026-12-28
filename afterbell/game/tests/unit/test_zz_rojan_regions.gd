extends TestCase
## Rojan's communities: every civilian place keeps one tradition of the four
## parts of Kurdistan and none is a copy of another; the hosts, how the
## player stands with them, and its save; and a phone's medium.

var rj: Rojan


func before_each() -> void:
	Campaign.new_campaign()
	RojanSave.on = false
	RojanSave.resume = false


func after_each() -> void:
	if is_instance_valid(rj):
		rj.queue_free()
	rj = null
	Settings.as_phone = OS.has_feature("mobile")
	await frames(3)


func _load() -> void:
	rj = (load(Rojan.SCENE_PATH) as PackedScene).instantiate()
	add_child(rj)
	await physics_frames(8)


func _houses(id: String) -> Array:
	var c: Vector2 = RojanTerrain.PLACES[id].at
	return rj.settlements.buildings.filter(func(b: Node3D) -> bool:
		return Vector2(b.position.x, b.position.z).distance_to(c) < float(RojanTerrain.PLACES[id].radius) + 5.0 and b.get_meta("kind") != "ruin")


func test_all_four_parts_are_there_and_no_place_repeats_another() -> void:
	var parts := {}
	var seen := {}
	for id: String in ["old_village"] + RojanSettlements.HAMLET_IDS:
		var p := RojanRegions.of(id)
		assert_false(p.is_empty(), "%s has a tradition" % id)
		parts[p.part] = true
		assert_true(RojanRegions.PARTS.has(p.part), "%s is of one part" % id)
		assert_true(FieldClothes.is_field(RojanRegions.dress(id)), "%s has its clothes" % id)
		if RojanRegions.root(id) != id:
			# a place of the settled land follows one of the first ten (F115)
			assert_true(RojanRegions.root(id) in RojanSettlements.HAMLET_IDS.slice(0, RojanSettlements.OLD_HAMLETS), "%s follows a known place" % id)
			continue
		assert_ne_key(seen, str([p.get("stone"), p.get("wall"), p.get("clay"), p.get("yards"), p.get("fruit")]), id)
	assert_eq(parts.size(), 4, "south, north, east and west")
	assert_true(RojanRegions.style("old_village").is_empty(), "the Old Village is built as it was")
	var dress := {}
	for id: String in RojanSettlements.HAMLET_IDS:
		var part := str(RojanRegions.of(id).part)
		for other: String in dress:
			if other != part:
				assert_false(RojanRegions.dress(id) in dress[other], "%s does not wear another part's dress" % id)
		if not dress.has(part):
			dress[part] = []
		dress[part].append(RojanRegions.dress(id))


func assert_ne_key(seen: Dictionary, key: String, id: String) -> void:
	assert_false(seen.has(key), "%s is not built like %s" % [id, seen.get(key, "")])
	seen[key] = id


func test_the_hamlets_are_built_their_own_way() -> void:
	await _load()
	var kinds := func(id: String) -> Array: return _houses(id).map(func(b: Node3D) -> String: return b.get_meta("kind"))
	for id: String in ["west_terrace", "spring_hamlet", "north_hamlet", "lodge_hamlet"]:
		assert_false("plaster" in kinds.call(id), "%s builds in stone" % id)
	for id: String in ["mill_hamlet", "south_hamlet", "riverside_hamlet"]:
		assert_false("stone" in kinds.call(id), "%s builds in clay" % id)
	var yards := func(id: String) -> int: return _houses(id).filter(func(b: Node3D) -> bool: return b.has_meta("gate")).size()
	assert_true(yards.call("mill_hamlet") >= 3, "courtyards on the plain (%d)" % yards.call("mill_hamlet"))
	assert_eq(yards.call("spring_hamlet"), 0, "none in the high valley")
	for id: String in RojanSettlements.HAMLET_IDS:
		var green := rj.settlements.get_node("Green_%s" % id)
		assert_eq((green.get_meta("trees") as Dictionary).has("olive"), id == "pasture_hamlet", "olives at the olive hamlet only: %s" % id)
		assert_eq((rj.settlements.get_node("Folk_%s" % id) as RojanFolk).dress, RojanRegions.dress(id), "%s dresses its own way" % id)


func test_every_regional_look_is_whole() -> void:
	for side: String in RegionalDress.DYES:
		assert_eq((RegionalDress.DYES[side] as Array).size(), FieldClothes.LOOKS, side)
		assert_eq((RegionalDress.HEADS[side] as Array).size(), FieldClothes.LOOKS, side)
		assert_true(RegionalDress.CUTS.has(side), "%s has a cut" % side)
		for look in FieldClothes.LOOKS:
			var m := CharacterModel.new()
			m.outfit = side
			m.outfit_variant = str(look)
			add_child(m)
			assert_eq(m.meshes().size(), 1, "%s %d is one mesh" % [side, look])
			assert_true(m.meshes()[0].mesh.get_surface_count() <= 4, "%s %d: four surfaces at most" % [side, look])
			m.queue_free()


func test_a_host_welcomes_takes_a_gift_and_gives_a_bed() -> void:
	await _load()
	var id := "spring_hamlet"
	var host: RojanPerson = rj.hosts.people[id]
	var to := Vector2(sin(host._home_yaw), cos(host._home_yaw)) * 1.3
	rj.chunks.build_all_now(host.global_position)
	rj.player.teleport_to(rj.terrain.ground(Vector2(host.position.x, host.position.z) + to) + Vector3.UP * 0.1)
	rj.player.facing = Vector3(-to.x, 0, -to.y).normalized()
	rj.rig.snap()
	await physics_frames(75)   # the place is looked up once a second
	assert_eq(rj.community, id, "the place is known on arrival")
	assert_eq(rj.player.interaction.current, host.talk, "the button offers to talk")
	rj.player.interaction.interact()
	await _read()
	assert_eq(rj.hosts.with(id), RojanHosts.MET, "met, with nothing to share")
	rj.wildlife.carried = {"doe": 2, "wolf": 1}
	rj.hosts.talk(id)
	await _read(1)
	assert_eq(rj.hosts.with(id), RojanHosts.MET, "keeping it is allowed")
	assert_eq(int(rj.wildlife.carried.doe), 2, "and costs nothing")
	rj.hosts.talk(id)
	await _read()
	assert_eq(rj.hosts.with(id), RojanHosts.FRIEND, "sharing makes a friend")
	assert_eq(int(rj.wildlife.carried.doe), 1, "one doe the less")
	rj.player.stats.health = 20.0
	Campaign.world.hour = 22.0
	var day: int = Campaign.world.day
	rj.hosts.talk(id)
	await _read()
	assert_near(rj.player.stats.health, rj.player.stats.max_health, 0.1, "rested")
	assert_eq(Campaign.world.day, day + 1, "the next day")
	assert_near(float(Campaign.world.hour), RojanHosts.MORNING, 0.1, "in the morning")


func _read(option := 0) -> void:
	var box := rj.hud.dialogue
	for i in 200:
		if not box.is_open():
			break
		box._cooldown = 0.0
		if box.has_choices():
			box.pick(option)
		else:
			box.advance()
		await frames(1)
	assert_false(box.is_open(), "the conversation ends")
	await frames(2)


func test_hosts_stand_on_open_ground() -> void:
	await _load()
	for id: String in rj.hosts.people:
		var p: Vector3 = (rj.hosts.people[id] as RojanPerson).position
		var q := Vector2(p.x, p.z)
		assert_near(p.y, rj.terrain.height(q.x, q.y), 0.05, "%s stands on the ground" % id)
		for b: Node3D in _houses(id):
			var size: Vector3 = b.get_meta("size")
			assert_true(Vector2(b.position.x, b.position.z).distance_to(q) > maxf(size.x, size.y) * 0.5 + 0.8, "%s is not in a wall" % id)


func test_standing_is_saved_and_a_bad_one_refused() -> void:
	await _load()
	rj.hosts.from_dict({"mill_hamlet": RojanHosts.FRIEND})
	var d: Dictionary = JSON.parse_string(JSON.stringify(RojanSave.capture(rj)))
	assert_eq(RojanSave.parse(d).friends, {"mill_hamlet": RojanHosts.FRIEND}, "kept")
	var old := d.duplicate(true)
	old.erase("friends")
	assert_eq(RojanSave.parse(old).friends, {}, "a save from before the hosts still loads")
	for bad: Variant in [7, [], {"nowhere": 1}, {"mill_hamlet": 3}, {"mill_hamlet": 1.5}, {"mill_hamlet": "2"}, {"mill_hamlet": -1}]:
		var e := d.duplicate(true)
		e.friends = bad
		assert_true(RojanSave.parse(e).is_empty(), "refused: %s" % [bad])


## The phone's own medium: lighter scans, and nothing changed on a computer.
func test_medium_on_a_phone_is_lighter_and_a_computer_keeps_its_own() -> void:
	var was: Variant = Settings.get_value("graphics/quality")
	Settings.set_value("graphics/quality", "medium", false)
	Settings.as_phone = false
	assert_eq(Settings.phone_value(1, 2), 2, "a computer at medium")
	Settings.as_phone = true
	assert_eq(Settings.phone_value(1, 2), 1, "a phone at medium")
	Settings.set_value("graphics/quality", "high", false)
	assert_eq(Settings.phone_value(1, 2), 2, "a phone at high")
	Settings.set_value("graphics/quality", was, false)
	for prop: String in ["wooden_bucket_01", "ceramic_pot", "wooden_ladder"]:
		var m: Mesh = load(RojanSettlements.PROP % [prop, prop])
		var q := RojanLite.quarter(m)
		var share := float(q.get_faces().size()) / m.get_faces().size()
		assert_true(share < 0.35 and share > 0.05, "%s keeps %.0f%% of its triangles" % [prop, share * 100.0])
		assert_true(q.get_aabb().size.distance_to(m.get_aabb().size) < 0.05, "%s keeps its size" % prop)
		assert_eq(RojanLite.of(q), RojanLite.of(m), "%s keeps its far copy" % prop)
	var bench: Mesh = load(RojanSettlements.PROP % ["painted_wooden_bench", "painted_wooden_bench"])
	assert_eq(RojanLite.quarter(bench), bench, "a light scan is left alone")


func test_an_invented_place_is_not_put_in_a_real_region() -> void:
	for id: String in RojanRegions.PLACES:
		assert_true(RojanRegions.line(id).begins_with("Inspired by "), "%s: %s" % [id, RojanRegions.line(id)])
	assert_eq(HostsRojan.MEAL.size(), RojanSettlements.HAMLET_IDS.size(), "every hamlet has its own table")
	var seen := {}
	for id: String in HostsRojan.MEAL:
		assert_false(seen.has(HostsRojan.MEAL[id]), "%s eats like no other" % id)
		seen[HostsRojan.MEAL[id]] = true
