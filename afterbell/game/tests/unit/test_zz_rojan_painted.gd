extends TestCase
## The quiet nature (DECISIONS F63, F114): tufts, straw, and what they cost.


func test_tufts_are_cheap_and_shaded_from_the_ground_up() -> void:
	for kind: String in ["tussock", "straw"]:
		for way in 4:
			var path := "%s %d" % [kind, way]
			var a := RojanTussock.grown(kind, way >> 1, way % 2 == 1).surface_get_arrays(0)
			assert_true((a[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3 <= 400, path + " is cheap")
			var vs := a[Mesh.ARRAY_VERTEX] as PackedVector3Array
			var cols := a[Mesh.ARRAY_COLOR] as PackedColorArray
			var top := 0
			for i in vs.size():
				top = i if vs[i].y > vs[top].y else top
				assert_true(vs[i].y > 0.05 or cols[i].r < 0.2, "dark at the foot")
			assert_true(cols[top].r > 0.9, "light at the tip")


func test_the_season_reaches_the_tufts() -> void:
	RojanTussock.set_season(0.7, 1.0)
	assert_near(float(RojanTussock.material("tussock").get_shader_parameter("season_dry")), 0.7, 0.001)
	assert_near(float(RojanTussock.material("tussock").get_shader_parameter("dormant")), 1.0, 0.001)
	assert_near(float(RojanTussock.material("straw").get_shader_parameter("dormant")), 0.0, 0.001, "straw is dead all year")
	RojanTussock.set_season(0.0, 0.0)


func test_scattered_tufts_wear_their_material() -> void:
	var s := RojanScatter.new().setup(RojanTerrain.new())
	for kind: String in ["tussock", "straw"]:
		assert_true((s.meshes[kind] as Array).size() > 0, kind + " is there")
		for m: Mesh in s.meshes[kind]:
			assert_eq(m.surface_get_material(0), RojanTussock.material(kind))
	s.free()


func test_the_haze_lets_the_mountains_show() -> void:
	# thick air (F66), but it never closes: a ridge keeps some of its own
	# colour however far it is, and what a rifle reaches stays plain
	for h: float in [6.5, 9.0, 12.0, 16.0, 17.5]:
		for w: String in ["clear", "cloudy"]:
			var l := RojanLight.at(h, w)
			assert_true(float(l.haze_most) <= 0.87, "%s at %.1f h" % [w, h])
			assert_true(float(l.haze_end) >= 500.0, "%s at %.1f h" % [w, h])
	assert_true(float(RojanLight.at(12.0, "rain").haze_end) < float(RojanLight.at(12.0, "clear").haze_end), "rain closes in")


## The game begins in spring: its land must be the reference's olive too, not
## the plain green it was while only the dry summer was looked at (F70).
func test_spring_turf_keeps_some_gold_and_less_than_summer() -> void:
	var land := FileAccess.get_file_as_string("res://world/rojan/rojan_terrain.gdshaderinc")
	var least := RegEx.create_from_string("uniform float gold_least = ([0-9.]+);").search(land)
	assert_true(least != null and land.contains("max(dryness, gold_least)"), "the ground has a least gold")
	if least:
		var gold := float(least.get_string(1))
		assert_true(gold > 0.2, "enough of it to be olive (%.2f)" % gold)
		assert_true(gold < float(Season.LAND.summer.dryness) - 0.2, "summer is still seen to be drier")
