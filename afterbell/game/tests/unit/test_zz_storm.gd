extends TestCase
## Phase 5: storms. A third of the rainy slots are storms: heavier rain
## slanted by a harder wind, a darker sky, lightning with thunder that
## follows at the speed of sound, and a wind that leans on the walker.

var rg: Region


func after_each() -> void:
	if is_instance_valid(rg):
		rg.queue_free()
	Region.region_override = ""
	Weather.set_wetness(0.0)
	Foliage.set_wind(1.0)
	Campaign.new_campaign()
	await frames(2)


func test_storms_come_from_rainy_slots() -> void:
	var seen := {}
	for d in range(2, 200):
		for h in [1.0, 7.0, 13.0, 19.0]:
			seen[WorldClock.weather_at(d, h)] = int(seen.get(WorldClock.weather_at(d, h), 0)) + 1
	assert_true(int(seen.get("storm", 0)) > 0, "storms occur")
	assert_true(int(seen.get("storm", 0)) < int(seen.get("rain", 0)), "rarer than plain rain (%s)" % seen)
	assert_eq(WorldClock.weather_at(1, 13.0), "clear", "the first day is still clear")


func test_lightning_flashes_and_thunder_follows_at_sound_speed() -> void:
	var s := Storm.new(5)
	var flash_t := -1.0
	var thunder_t := -1.0
	var t := 0.0
	while t < 60.0 and thunder_t < 0.0:
		var due := s.step(1.0 / 60.0)
		t += 1.0 / 60.0
		if s.flash > 0.5 and flash_t < 0.0:
			flash_t = t
		if not due.is_empty():
			thunder_t = t
			assert_true(float(due[0]) <= 0.0 and float(due[0]) >= -14.0, "volume by distance")
	assert_true(flash_t > 0.0, "a flash within a minute")
	var lag := thunder_t - flash_t
	assert_true(lag >= Storm.NEAR / Storm.SOUND_SPEED - 0.1 and lag <= Storm.FAR / Storm.SOUND_SPEED + 0.1, "thunder lags the flash (%.2f s)" % lag)
	assert_eq(Storm.flash_at(1.0), 0.0, "dark again after the flash")
	assert_true(Storm.thunder_volume(Storm.FAR) < Storm.thunder_volume(Storm.NEAR), "far thunder is quieter")


func test_wind_leans_on_the_walker() -> void:
	var dir := Vector2(1, 0)
	assert_eq(Storm.wind_factor(Vector3(-1, 0, 0), 2.2, dir), 1.0, "rain wind is not felt")
	assert_near(Storm.wind_factor(Vector3(-1, 0, 0), Storm.WIND, dir), 1.0 - Storm.HEADWIND, 0.001, "into the storm")
	assert_near(Storm.wind_factor(Vector3(1, 0, 0), Storm.WIND, dir), 1.0 + Storm.TAILWIND, 0.001, "with it")
	assert_near(Storm.wind_factor(Vector3(0, 0, 1), Storm.WIND, dir), 1.0, 0.001, "across it")
	TestWorld.floor(self)
	var p := TestWorld.player(self, Vector3(0, 0.05, 0))
	await physics_frames(6)
	Foliage.set_wind(Storm.WIND, Vector2(0, 1))   # blowing toward +z
	p.camera_yaw = 0.0
	p.move_override = Vector2(0, 1)               # stick down: walk toward +z, with the wind
	await physics_frames(60)
	var with_v := Vector3(p.velocity.x, 0, p.velocity.z).length()
	p.move_override = Vector2(0, -1)              # into it
	await physics_frames(60)
	var into_v := Vector3(p.velocity.x, 0, p.velocity.z).length()
	assert_true(into_v < with_v * 0.85, "slower into the wind (%.2f vs %.2f)" % [into_v, with_v])
	p.queue_free()


func test_a_storm_over_the_region() -> void:
	Campaign.new_campaign()
	Region.region_override = "greece"
	rg = (load(Region.SCENE_PATH) as PackedScene).instantiate()
	add_child(rg)
	await physics_frames(4)
	rg.clock_running = false
	rg.weather_override = "storm"
	rg._apply_time(true)
	assert_near(Weather.wetness, 1.0, 0.001, "soaked")
	assert_true(rg._rain.emitting, "rain falls")
	assert_eq(rg._rain.amount_ratio, 1.0, "all of it")
	assert_near(Foliage.wind(), Storm.WIND, 0.31, "storm wind")
	assert_true(rg.storm != null, "lightning on")
	assert_true(rg._sun.shadow_opacity < 0.3, "dark light")
	var t := 0.0
	var lit := false
	while t < 20.0 and not lit:
		await frames(1)
		t += get_process_delta_time()
		lit = rg._lightning.light_energy > 0.5
	assert_true(lit, "the sky flashed")
	rg.weather_override = "rain"
	rg._apply_time(true)
	assert_true(rg.storm == null, "plain rain has no lightning")
	assert_near(rg._rain.amount_ratio, 0.625, 0.001, "plain rain as before")
	assert_eq(rg._lightning.light_energy, 0.0)
