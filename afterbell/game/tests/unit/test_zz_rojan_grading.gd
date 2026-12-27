extends TestCase
## Colour grading (docs/GRADING.md): the presets lean on the picture without
## crushing or clipping it, and neither a border nor a shower is a cut.

const PLACES := {"forest": Vector2(-1420, -520), "mountain": Vector2(-60, -1480), "village": Vector2(-1120, -560), "city": Vector2(-1300, 900)}

var look: RojanLook


func before_each() -> void:
	look = RojanLook.new(Environment.new(), DirectionalLight3D.new())


func after_each() -> void:
	look.sun.free()
	for k: String in ["graphics/brightness", "graphics/colour"]:
		Settings.set_value(k, 1.0, false)
	Settings.set_value("graphics/grading", true, false)


func test_every_preset_is_a_restrained_grade() -> void:
	for id: String in RojanLook.PRESETS:
		var g := RojanLook.preset(id)
		assert_true(g is LookGrade, id + " is there")
		var last := Color.BLACK
		for i in 33:
			var x := i / 32.0
			var c := g.curve(x)
			assert_true(c.r >= last.r and c.g >= last.g and c.b >= last.b, "%s: lighter stays lighter at %.2f" % [id, x])
			assert_true(maxf(absf(c.r - x), maxf(absf(c.g - x), absf(c.b - x))) < 0.05, "%s leans no further than this at %.2f" % [id, x])
			last = c
		assert_true(last.get_luminance() > 0.94, id + ": white stays white")
		# no teal and orange: lights and darks are not pushed opposite ways far
		assert_true(absf(g.lights.x - g.lights.z) < 0.09 and absf(g.darks.x - g.darks.z) < 0.02, id + " keeps materials believable")


func test_a_neutral_grade_changes_nothing() -> void:
	var g := LookGrade.new()
	for x: float in [0.0, 0.1, 0.5, 0.9, 1.0]:
		assert_true(absf(g.curve(x).r - x) < 0.0001 and absf(g.curve(x).b - x) < 0.0001)
	assert_true(g.under(RojanLook.preset("night"), 0.0).same_as(g), "a grade of no strength is none")


func test_the_texture_holds_the_curve() -> void:
	var g := RojanLook.preset("night")
	var tex := LookGrade.texture()
	g.write(tex, 1.2)
	for x: float in [0.0, 0.05, 0.2, 0.5, 1.0]:
		var want := g.curve(x, 1.2)
		var got := tex.gradient.sample(x)
		assert_true(absf(want.r - got.r) < 0.02 and absf(want.b - got.b) < 0.02, "at %.2f: %s for %s" % [x, got, want])


func test_brightness_leaves_black_and_white_alone() -> void:
	var g := LookGrade.new()
	assert_true(g.curve(0.3, 1.4).r > g.curve(0.3).r + 0.05)
	assert_true(g.curve(0.3, 0.7).r < g.curve(0.3).r - 0.05)
	assert_eq(g.curve(0.0, 1.4).r, 0.0)
	assert_eq(g.curve(1.0, 1.4).r, 1.0)


func test_each_place_has_its_own_grade() -> void:
	RojanForest.plan(RojanTerrain.new())
	for id: String in PLACES:
		var w := RojanLook.places_at(PLACES[id], 500.0 if id == "mountain" else 150.0)
		for other: String in w:
			assert_true(other == id or float(w[other]) <= float(w[id]), "%s, not %s" % [id, other])
		assert_true(float(w[id]) > 0.5, "%s counts there: %s" % [id, w])


func test_a_border_is_never_a_cut() -> void:
	# walking into the Old Village at a run, ten looks a second
	var at := Vector3(-1120, 150, -300)
	look.step(0.1, 12.0, "clear", at, 0.0, true)
	var last := look.grade
	var far := look.grade
	for i in 300:
		at.z -= 0.8
		look.step(0.1, 12.0, "clear", at, 0.0)
		assert_true(absf(look.grade.saturation - last.saturation) < 0.01 and last.lights.distance_to(look.grade.lights) < 0.004, "step %d" % i)
		last = look.grade
	assert_false(last.same_as(far), "and yet the village has its own colour")


func test_a_shower_comes_on_gradually() -> void:
	look.step(0.1, 14.0, "clear", Vector3.ZERO, 0.0, true)
	var dry := look.sun.light_energy
	var last := dry
	for i in 200:
		look.step(0.1, 14.0, "rain", Vector3.ZERO, 0.0)
		assert_true(absf(look.sun.light_energy - last) < 0.06, "the sun does not blink out")
		last = look.sun.light_energy
	assert_true(last < dry * 0.5, "it is overcast in the end")
	look.step(0.1, 14.0, "clear", Vector3.ZERO, 0.0, true)
	assert_true(absf(look.sun.light_energy - dry) < 0.001, "a new map starts with its own weather at once")


func test_the_player_can_turn_it_off_and_down() -> void:
	look.step(0.1, 23.0, "clear", Vector3.ZERO, 0.0, true)
	assert_true(look.grade.darks.z > 0.0)
	Settings.set_value("graphics/grading", false, false)
	Settings.set_value("graphics/colour", 0.5, false)
	look.step(0.1, 23.0, "clear", Vector3.ZERO, 0.0, true)
	assert_true(look.grade.same_as(LookGrade.new()))
	assert_true(absf(look.env.adjustment_saturation - 0.5 * float(look.light.colour)) < 0.001)


func test_the_sun_goes_down_and_never_jumps_in_sight() -> void:
	assert_true(absf(RojanLight.where(12.0, 38.0).x) < 0.01 and absf(RojanLight.where(12.0, 38.0).y - 38.0) < 0.01, "at noon it is the photo's own sun")
	assert_true(RojanLight.where(17.8, 38.0).y < 14.0, "low at sunset")
	assert_true(RojanLight.where(6.5, 38.0).x < -40.0 and RojanLight.where(17.5, 38.0).x > 40.0, "up on one side, down on the other")
	var was := RojanLight.where(0.0, 38.0)
	for i in range(1, 24 * 60):
		var h := i / 60.0
		var now := RojanLight.where(h, 38.0)
		if now.distance_to(was) > 2.0:
			assert_true(float(RojanLight.at(h, "clear").sun_energy) < 0.2, "sun and moon change places in the dark, %.2f h" % h)
		was = now


func test_mist_lies_in_the_morning_only() -> void:
	assert_true(RojanLight.mist(6.5, "clear") > 0.9)
	for h: float in [0.0, 3.0, 11.0, 15.0, 20.0]:
		assert_eq(RojanLight.mist(h, "clear"), 0.0)
