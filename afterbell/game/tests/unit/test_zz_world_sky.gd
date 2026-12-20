extends TestCase
## S1 (ROJAN_SLICE.md): time of day and weather come from one shared class,
## WorldSky, for regions and Rojan. Pure checks; the scenes are tested by
## their own suites and the co-op smokes.


func test_the_first_day_is_clear() -> void:
	for hour in [0.0, 6.0, 12.0, 18.0]:
		assert_eq(WorldSky.weather_for(1, hour, 7, false), "clear", "day 1 at %.0f:00 is clear" % hour)


func test_a_snowy_region_never_rains() -> void:
	var rained := false
	for day in range(1, 40):
		for slot in 4:
			var w := WorldSky.weather_for(day, slot * 6.0, 7, true)
			assert_false(w in ["rain", "storm"], "day %d slot %d is not rain in a snowy region (%s)" % [day, slot, w])
			rained = rained or w == "snow"
	assert_true(rained, "a snowy region snows at some point in 40 days")


func test_an_open_region_gets_rain_and_storms() -> void:
	var kinds := {}
	for day in range(2, 60):
		for slot in 4:
			kinds[WorldSky.weather_for(day, slot * 6.0, 7, false)] = true
	assert_true(kinds.has("rain") or kinds.has("storm"), "rain or a storm comes within 60 days")
	assert_true(kinds.has("clear"), "clear weather comes within 60 days")


func test_an_override_wins_and_a_snowy_rain_becomes_snow() -> void:
	assert_eq(WorldSky.weather_for(9, 12.0, 7, false, "storm"), "storm", "an override is used as given")
	assert_eq(WorldSky.weather_for(9, 12.0, 7, true, "rain"), "snow", "rain on a snowy map is snow")


func test_the_same_clock_gives_the_same_weather_on_every_machine() -> void:
	# a client works the weather out from the host's clock, so it must be a pure function
	for day in range(2, 10):
		assert_eq(WorldSky.weather_for(day, 14.0, 7, false), WorldSky.weather_for(day, 14.0, 7, false), "day %d is repeatable" % day)


func test_overcast_dims_the_sun_and_softens_shadows() -> void:
	assert_eq(WorldSky.sun_scale("clear"), 1.0, "clear sun is full")
	assert_true(WorldSky.sun_scale("cloudy") < 1.0, "cloud dims the sun")
	assert_true(WorldSky.sun_scale("storm") < WorldSky.sun_scale("cloudy"), "a storm dims it more than cloud")
	assert_true(WorldSky.shadow_opacity("rain") < WorldSky.shadow_opacity("clear"), "rain softens the shadows")


func test_the_night_sky_is_darker_than_the_day_sky() -> void:
	var zen := Color(0.36, 0.52, 0.74)
	var hor := Color(0.72, 0.76, 0.8)
	var day: Color = WorldSky.sky_colours(zen, hor, 1.0, false, "clear")[0]
	var night: Color = WorldSky.sky_colours(zen, hor, 0.0, true, "clear")[0]
	assert_true(night.v < day.v, "night zenith is darker (%.2f < %.2f)" % [night.v, day.v])


func test_a_storm_sky_is_greyer_than_a_clear_one() -> void:
	var zen := Color(0.36, 0.52, 0.74)
	var hor := Color(0.72, 0.76, 0.8)
	var clear: Color = WorldSky.sky_colours(zen, hor, 1.0, false, "clear")[0]
	var storm: Color = WorldSky.sky_colours(zen, hor, 1.0, false, "storm")[0]
	assert_true(storm.s < clear.s, "a storm desaturates the sky (%.2f < %.2f)" % [storm.s, clear.s])


func test_a_storm_rains_harder_and_blows_harder() -> void:
	assert_true(WorldSky.rain_amount("storm") > WorldSky.rain_amount("rain"), "a storm has more rain")
	assert_true(WorldSky.wind_for("storm") > WorldSky.wind_for("clear"), "a storm blows harder than a clear day")
	assert_true(WorldSky.rain_gravity("storm").length() > WorldSky.rain_gravity("rain").length(), "storm rain falls faster")


func test_the_clock_wraps_to_the_next_day() -> void:
	var t := WorldClock.advance(23.9, 3, 60.0)   # a long step past midnight
	assert_true(t.day >= 4, "the day goes on past midnight (day %d)" % t.day)
	assert_true(t.hour >= 0.0 and t.hour < 24.0, "the hour stays in the day (%.2f)" % t.hour)


func test_a_photo_sky_stays_clear_by_day_and_greys_in_rain_and_at_night() -> void:
	assert_eq(WorldSky.sky_cover("clear", 1.0), 0.0, "a clear noon shows the photo as it is")
	assert_true(WorldSky.sky_cover("rain", 1.0) > WorldSky.sky_cover("cloudy", 1.0), "rain covers more of the sky than cloud")
	assert_true(WorldSky.sky_cover("clear", 0.0) > 0.5, "night darkens a clear sky")


func test_the_rain_is_built_off_and_falls() -> void:
	var r := WorldSky.make_rain()
	assert_false(r.emitting, "the rain starts off; the weather turns it on")
	assert_true((r.process_material as ParticleProcessMaterial).gravity.y < 0.0, "the rain falls")
	r.free()
