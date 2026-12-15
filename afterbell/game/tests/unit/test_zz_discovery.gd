extends TestCase
## Test discovery and fast travel: areas are marked seen in the world
## flags (and survive a save), shrines attune, travel points list the
## village and attuned shrines only, travel is refused while busy, and the
## region moves the player; the HUD minimap shows in regions.

func before_each() -> void:
	Campaign.new_campaign()


func after_each() -> void:
	Campaign.new_campaign()
	await frames(2)


func test_seen_and_attuned_flags_save() -> void:
	assert_false(Discovery.is_seen("greece", "ruins"))
	assert_true(Discovery.mark_seen("greece", "ruins"), "first time")
	assert_false(Discovery.mark_seen("greece", "ruins"), "only once")
	assert_true(Discovery.seen("greece").has("ruins"))
	assert_false(Discovery.attune("greece", "ruins"), "ruins is not a shrine")
	assert_true(Discovery.attune("greece", "hermes_shrine"))
	assert_true(Discovery.is_seen("greece", "hermes_shrine"), "attuning marks it seen")
	var back := Campaign.parse_save(JSON.parse_string(JSON.stringify(Campaign.to_dict())))
	assert_false(back.is_empty(), "save parses")
	var flags: Dictionary = back.world.flags
	assert_true(bool(flags.get(Discovery.seen_key("greece", "ruins"), false)), "seen survives a save")
	assert_true(bool(flags.get(Discovery.shrine_key("greece", "hermes_shrine"), false)), "attuned survives a save")


func test_travel_points() -> void:
	var pts := Discovery.travel_points("greece")
	assert_eq(pts.size(), 1, "only the village before any shrine")
	assert_eq(str(pts[0].id), Discovery.VILLAGE)
	Discovery.attune("greece", "hill_shrine")
	pts = Discovery.travel_points("greece")
	assert_eq(pts.size(), 2)
	assert_eq(str(pts[1].id), "hill_shrine")
	assert_true(Discovery.point("greece", "hermes_shrine").is_empty(), "not attuned")
	for r: String in ["greece", "echo"]:
		for a: String in Discovery.shrines(r):
			assert_true(RegionData.region(r).areas.has(a), "%s shrine %s is an area" % [r, a])


func test_region_discovers_attunes_and_travels() -> void:
	var region: Node = load(Region.SCENE_PATH).instantiate()
	add_child(region)
	await frames(3)
	assert_true(region.hud.minimap.visible, "minimap in a region")
	assert_eq(region.wayfinder.shrines.size(), 2, "two shrines placed")
	var p: Player = region.player
	# walk into the hill shrine area: discovered
	var c: Vector3 = region.builder.area_center("hill_shrine")
	p.teleport_to(c + Vector3(2.5, 0.4, 0))
	await physics_frames(4)
	assert_true(Discovery.is_seen("greece", "hill_shrine"), "entering marks it seen")
	assert_false(await region.wayfinder.fast_travel("hill_shrine"), "not attuned: no travel")
	assert_true(region.wayfinder.attune("hill_shrine"))
	assert_false(region.wayfinder.attune("hill_shrine"), "once")
	# back to the village, then travel to the shrine
	assert_true(await region.wayfinder.fast_travel(Discovery.VILLAGE))
	assert_true(Vector2(p.global_position.x, p.global_position.z).distance_to(RegionData.region("greece").spawn) < 1.0, "at the village")
	assert_true(await region.wayfinder.fast_travel("hill_shrine"))
	assert_true(Vector2(p.global_position.x, p.global_position.z).distance_to(Vector2(c.x, c.z)) < 4.0, "at the shrine")
	assert_true(p.input_enabled, "control back")
	region.queue_free()
	await frames(2)
