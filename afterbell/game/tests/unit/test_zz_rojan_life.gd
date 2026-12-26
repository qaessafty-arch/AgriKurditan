extends TestCase
## Rojan, S6 (docs/ROJAN_SLICE.md): life and detail. The ground underfoot
## is a pure rule (snow, mud, dust or hard); the outdoor sound is a pure mix
## of birds, stream, insects, wind, leaves and rain; in the map the player leaves prints
## in snow and mud, and the sound follows where they stand.

var rj: Rojan


func before_each() -> void:
	Campaign.new_campaign()


func after_each() -> void:
	if is_instance_valid(rj):
		rj.queue_free()
	rj = null
	get_tree().paused = false
	await frames(2)


func test_the_ground_underfoot_follows_season_weather_and_water() -> void:
	var g := RojanGround
	assert_eq(g.surface("summer", 900.0, 820.0, 0.8, false, 300.0), &"snow", "above the snow line")
	assert_eq(g.surface("winter", 200.0, 300.0, 0.3, true, 300.0), &"snow", "winter snowfall on the valley floor")
	assert_eq(g.surface("spring", 200.0, 700.0, 0.0, false, 6.0), &"mud", "the river bank")
	assert_eq(g.surface("spring", 200.0, 700.0, 0.0, true, 300.0), &"mud", "rain turns the ground to mud")
	assert_eq(g.surface("summer", 200.0, 1000.0, 0.8, false, 300.0), RojanGround.SURFACE_DUST, "dry summer ground is dust")
	assert_eq(g.surface("spring", 200.0, 700.0, 0.0, false, 300.0), &"", "green spring ground is hard")
	assert_false(Footprints.SURFACES.has(RojanGround.SURFACE_DUST), "dust raises a puff, not a print")


func test_the_sound_mix_follows_place_hour_and_season() -> void:
	var noon_wood := RojanAmbience.mix(12.0, "spring", false, 400.0, 20, 200.0, 700.0)
	var noon_open := RojanAmbience.mix(12.0, "spring", false, 400.0, 0, 200.0, 700.0)
	var night := RojanAmbience.mix(1.0, "spring", false, 400.0, 20, 200.0, 700.0)
	var dawn := RojanAmbience.mix(6.5, "spring", false, 400.0, 20, 200.0, 700.0)
	assert_true(float(noon_wood.birds) > float(noon_open.birds), "more birds among the trees")
	assert_true(float(night.birds) < 0.05, "no birdsong at night")
	assert_true(float(dawn.birds) > float(noon_wood.birds) - 0.001, "the dawn chorus")
	assert_true(float(RojanAmbience.mix(12.0, "spring", true, 400.0, 20, 200.0, 700.0).birds) < float(noon_wood.birds) * 0.5, "rain hushes the birds")
	var summer := RojanAmbience.mix(14.0, "summer", false, 400.0, 0, 200.0, 1000.0)
	assert_true(float(summer.insects) > 0.8, "insects on a summer afternoon")
	assert_eq(float(RojanAmbience.mix(14.0, "winter", false, 400.0, 0, 200.0, 300.0).insects), 0.0, "none in winter")
	assert_eq(float(RojanAmbience.mix(2.0, "summer", false, 400.0, 0, 200.0, 1000.0).insects), 0.0, "none at night")
	assert_true(float(RojanAmbience.mix(12.0, "spring", false, 5.0, 0, 200.0, 700.0).stream) > 0.9, "the stream beside the water")
	assert_eq(float(noon_open.stream), 0.0, "and none far from it")
	assert_true(float(RojanAmbience.mix(12.0, "spring", false, 400.0, 0, 850.0, 1000.0).wind) > 0.5, "wind on the heights")
	assert_eq(RojanAmbience.level("birds", 0.0), RojanAmbience.SILENT, "a silent loop is silent")
	assert_eq(RojanAmbience.level("birds", 1.0), float(RojanAmbience.PEAK.birds), "a full loop plays at its peak")


func test_the_player_leaves_prints_and_hears_the_land() -> void:
	rj = (load(Rojan.SCENE_PATH) as PackedScene).instantiate()
	add_child(rj)
	await physics_frames(20)
	assert_eq(Reactions.surface_source, rj, "the map tells the footprints what the ground is")
	assert_true(rj.ambience != null, "the outdoor sound is there")
	assert_eq(rj.ambience.players.size(), 7, "birds, stream, insects, wind, leaves, rain, the lake's shore")
	for p: AudioStreamPlayer in rj.ambience.players.values():
		assert_true(p.stream != null, "%s has its loop" % p.name)
		assert_true((p.stream as AudioStreamWAV).loop_mode != AudioStreamWAV.LOOP_DISABLED, "%s loops" % p.name)
	# the ground the scene reports matches the rule for the season
	rj.weather_override = "storm"
	rj._apply_time()
	Campaign.world.day = Season.DAYS * 3 + 1          # winter
	rj._apply_season(12.0)
	assert_eq(rj.ground_surface(rj.player.global_position), &"snow", "winter storm: snow underfoot")
	rj.weather_override = "clear"
	rj._apply_time()
	Campaign.world.day = 1                             # spring
	rj._apply_season(12.0)
	var bank := _bank_point(rj)
	assert_eq(rj.ground_surface(Vector3(bank.x, 0.0, bank.y)), &"mud", "the river bank is mud")
	# walking in mud leaves prints
	var prints := Reactions.footprints()
	var before := prints.count
	rj.weather_override = "rain"
	rj._apply_time()
	rj.player.move_override = Vector2(0.0, -1.0)    # walk forward
	await physics_frames(150)
	rj.player.move_override = Vector2.INF
	assert_true(prints.count > before, "steps in the rain leave prints (%d)" % (prints.count - before))
	# beside the river the stream is loud
	rj.ambience.listener = null
	rj.ambience.target = RojanAmbience.mix(12.0, "spring", false, rj.terrain.river_distance(bank), 0, 100.0, 700.0)
	assert_true(float(rj.ambience.target.stream) > 0.8, "the stream is heard on its bank")


func _bank_point(r: Rojan) -> Vector2:
	var line: Array = RojanTerrain.river_line()
	var mid: Vector2 = line[line.size() / 2]
	var nxt: Vector2 = line[line.size() / 2 + 1]
	var across := (nxt - mid).normalized().orthogonal()
	var p := mid + across * 7.0
	assert_true(r.terrain.river_distance(p) < RojanGround.BANK, "the test point is on the bank")
	return p


func test_rain_and_wood_are_heard() -> void:
	var dry := RojanAmbience.mix(12.0, "spring", false, 400.0, 20, 200.0, 700.0)
	var wet := RojanAmbience.mix(12.0, "spring", true, 400.0, 20, 200.0, 700.0)
	assert_eq(float(dry.rain), 0.0, "no rain on a dry day")
	assert_eq(float(wet.rain), 1.0, "rain is heard")
	assert_eq(float(RojanAmbience.mix(12.0, "winter", true, 400.0, 20, 200.0, 700.0).rain), 0.0, "snow falls without a sound")
	assert_true(float(wet.leaves) > float(dry.leaves) and float(dry.leaves) > 0.2, "leaves move, more in the wet")
	assert_eq(float(RojanAmbience.mix(12.0, "spring", true, 400.0, 0, 200.0, 700.0).leaves), 0.0, "and only in a wood")
	for id: String in RojanAmbience.PEAK:
		var s := Sfx.stream(StringName("amb_" + id)) as AudioStreamWAV
		assert_true(s != null and s.loop_mode == AudioStreamWAV.LOOP_FORWARD, "%s loops" % id)


func test_villagers_shelter_from_gunfire() -> void:
	Campaign.world.hour = 12.0
	rj = (load(Rojan.SCENE_PATH) as PackedScene).instantiate()
	add_child(rj)
	await physics_frames(5)
	var v: Vector2 = RojanTerrain.PLACES.old_village.at
	rj.chunks.build_all_now(rj.terrain.ground(v))
	rj.player.teleport_to(rj.terrain.ground(v) + Vector3.UP * 0.2)
	rj.rig.snap()
	var folk := rj.settlements.get_node("Folk_old_village") as RojanFolk
	assert_true(folk.doors.size() > 5, "doors to run to")
	for i in 240:
		await physics_frames(1)
		if folk.people.size() == folk._count:
			break
	assert_true(folk.people.size() >= 4, "people about (%d)" % folk.people.size())
	var far := rj.terrain.ground(v + Vector2(400, 0))
	folk.heard_shot(rj.player, far, 600.0)
	assert_eq(folk.sheltering(), 0, "a far shot frightens nobody")
	folk.heard_shot(rj.player, rj.player.global_position, 400.0)
	assert_eq(folk.sheltering(), folk.people.size(), "a near one everybody")
	var out := 99
	for i in 16:   # seconds: some have a whole lane to run
		await physics_frames(60)
		out = folk.people.filter(func(p: Node3D) -> bool: return p.visible and p.get_meta("shelter") != Vector2.INF).size()
		if out == 0:
			break
	assert_eq(out, 0, "whoever had a door is through it")
	folk._alarm = 0.01
	await frames(6)
	assert_eq(folk.sheltering(), 0, "quiet again")
	assert_true(folk.people.all(func(p: Node3D) -> bool: return p.visible), "and they come out")
