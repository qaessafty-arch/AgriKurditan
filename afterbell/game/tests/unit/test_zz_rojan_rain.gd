extends TestCase
## Rain on the Rojan map really wets it. Weather's own numbers were tested,
## but after the old story went (0.15.0zr) nothing in the game called them:
## no wall, road or tyre was ever wet.


func after_each() -> void:
	Weather.set_wetness(0.0)
	Settings.set_value("graphics/water", "auto", false)


func test_rain_soaks_the_land_and_it_dries_again() -> void:
	Campaign.world.hour = 13.0
	Campaign.world.day = 3
	var rj := (load(Rojan.SCENE_PATH) as PackedScene).instantiate() as Rojan
	add_child(rj)
	while rj.building:
		await get_tree().process_frame
	rj.weather_override = "rain"
	rj.set_process(false)      # the clock by hand: a minute and a half of rain
	for i in 180:
		rj._process(0.5)
	assert_true(Weather.wetness > 0.99, "soaked: %.2f" % Weather.wetness)
	assert_true(Weather.puddles > 0.95, "and water stands: %.2f" % Weather.puddles)
	assert_eq(TyreGrip.wetted(&"dust", Weather.wetness), &"mud", "so a dusty track is mud under a tyre")
	rj.weather_override = "clear"
	for i in 160:
		rj._process(0.5)
	assert_true(Weather.wetness < 0.01, "dry again: %.2f" % Weather.wetness)
	assert_true(Weather.puddles > 0.5, "the puddles go last: %.2f" % Weather.puddles)
	# in winter it falls as snow, and snow wets nothing
	Campaign.world.day = 24
	rj.weather_override = "rain"
	Weather.set_wetness(0.0)
	for i in 60:
		rj._process(0.5)
	assert_true(Weather.wetness < 0.05, "snowfall is dry: %.2f" % Weather.wetness)
	rj.queue_free()
	await frames(2)


func test_the_player_chooses_how_much_water_is_drawn() -> void:
	for v: Array in [["low", 0], ["balanced", 1], ["high", 2]]:
		Settings.set_value("graphics/water", v[0], false)
		assert_eq(RojanLook.water_level(), v[1])
	var look := RojanLook.new(Environment.new(), DirectionalLight3D.new())
	Weather.set_wetness(1.0)
	look.step(0.1, 13.0, "rain", Vector3.ZERO, 0.0, true)
	assert_eq(look.env.ssr_enabled, AdvancedGraphics.on(), "screen-space reflections are for Forward+ alone")
	look.sun.free()
