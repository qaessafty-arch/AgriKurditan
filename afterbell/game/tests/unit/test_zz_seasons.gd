extends TestCase
## S2 (ROJAN_SLICE.md): the seasons follow the campaign's day, blend from
## one to the next, and reach Rojan's terrain and grass as shader values.

var rj: Rojan


func before_each() -> void:
	Campaign.new_campaign()


func after_each() -> void:
	if is_instance_valid(rj):
		rj.queue_free()
	rj = null
	get_tree().paused = false
	await frames(2)


func test_the_year_turns_through_four_seasons() -> void:
	var d := Season.DAYS
	assert_eq(Season.name_of(1), "spring", "day 1 is spring")
	assert_eq(Season.name_of(d), "spring", "the last day of spring is spring")
	assert_eq(Season.name_of(d + 1), "summer", "then summer")
	assert_eq(Season.name_of(2 * d + 1), "autumn", "then autumn")
	assert_eq(Season.name_of(3 * d + 1), "winter", "then winter")
	assert_eq(Season.name_of(4 * d + 1), "spring", "and spring again")


func test_a_season_can_have_its_own_length() -> void:
	assert_eq(Season.name_of(3, 2), "summer", "with two-day seasons, day 3 is summer")
	assert_eq(Season.name_of(3, 10), "spring", "with ten-day seasons, day 3 is spring")


func test_a_season_starts_as_itself_and_turns_toward_the_next() -> void:
	var start := Season.land(1, 0.0)
	assert_eq(float(start.dryness), float(Season.LAND.spring.dryness), "spring starts green")
	var late := Season.land(Season.DAYS, 23.0)   # the last hours of spring
	assert_true(float(late.dryness) > float(start.dryness), "late spring is turning dry (%.2f)" % late.dryness)
	assert_eq(str(late.name), "spring", "it is still spring")


func test_each_season_looks_its_part() -> void:
	var s: Dictionary = Season.LAND
	assert_true(float(s.summer.dryness) > float(s.spring.dryness), "summer is drier than spring")
	assert_true(float(s.spring.bloom) > 0.0 and float(s.summer.bloom) == 0.0, "only spring flowers")
	assert_true(float(s.winter.snow_line) < float(s.autumn.snow_line), "winter brings the snow lower")
	assert_true(float(s.winter.grass_height) < float(s.spring.grass_height), "winter grass is short")
	assert_true(float(s.winter.dormant) > float(s.autumn.dormant) and float(s.spring.dormant) == 0.0, "the grass is dormant in winter, not in spring")


func test_rain_falls_as_snow_in_winter_and_up_high() -> void:
	assert_true(Season.falls_as_snow("winter", 0.0, 300.0), "winter snows even in the valley")
	assert_false(Season.falls_as_snow("summer", 100.0, 1000.0), "summer rain in the valley is rain")
	assert_true(Season.falls_as_snow("summer", 950.0, 1000.0), "rain near the snow line falls as snow")


func test_the_season_follows_the_saved_day() -> void:
	# the calendar is the world's day, which is saved: a loaded game has its season
	var saved := Campaign.parse_clock({"hour": 9.0, "day": Season.DAYS * 3 + 2})
	assert_eq(Season.name_of(int(saved.day)), "winter", "the saved day is in winter")


func test_rojan_shows_the_season_on_its_land() -> void:
	Campaign.world.day = Season.DAYS + 3   # the middle of summer
	rj = (load(Rojan.SCENE_PATH) as PackedScene).instantiate()
	add_child(rj)
	await physics_frames(30)
	assert_eq(str(rj.land_now.get("name", "")), "summer", "Rojan knows it is summer")
	var tm := rj.get(&"_terrain_mat") as ShaderMaterial
	assert_true(tm != null, "the terrain material is kept")
	assert_true(float(tm.get_shader_parameter("dryness")) > 0.5, "the terrain is dry gold in summer")
	assert_eq(float(tm.get_shader_parameter("snow_line")), float(Season.LAND.summer.snow_line), "the snow line is summer's")


func test_winter_snow_settles_from_the_hills_down_and_melts() -> void:
	var s := RojanSnow.new()
	s.step(0.1, "winter", false)
	assert_eq(s.lying, 0.0, "a clear winter day opens without new snow")
	s.step(RojanSnow.SETTLES * 0.3, "winter", true)
	var some: float = s.on_land(Season.land(25, 12.0)).snow_line
	s.step(RojanSnow.SETTLES, "winter", true)
	var all: float = s.on_land(Season.land(25, 12.0)).snow_line
	assert_true(some < float(Season.LAND.winter.snow_line) and all < some, "the snow line comes down as it falls")
	assert_eq(all, RojanSnow.DOWN_TO, "in the end the valley is white")
	s.step(RojanSnow.MELTS * 0.5, "winter", false)
	assert_true(s.lying > 0.4 and s.lying < 0.6, "it lies on for a while after")
	s.step(RojanSnow.THAWS, "spring", true)
	assert_eq(s.lying, 0.0, "spring rain clears it")
	var fresh := RojanSnow.new()
	fresh.step(0.1, "winter", true)
	assert_eq(fresh.lying, 1.0, "a map opened in snowfall is white already")
	fresh.step(9999.0, "summer", false)
	fresh.on_land(Season.land(10, 12.0))
