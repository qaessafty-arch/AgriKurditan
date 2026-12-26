extends TestCase
## The painted nature (DECISIONS F63): tufts, straw, and what they cost.


func test_tufts_are_cheap_and_shaded_from_the_ground_up() -> void:
	for kind: String in ["tussock", "straw"]:
		for path: String in RojanScatter.kind_paths(kind):
			var a := (load(path) as Mesh).surface_get_arrays(0)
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


func test_a_scattered_bush_wears_the_trees_leaves_and_tint() -> void:
	var s := RojanScatter.new().setup(RojanTerrain.new())
	for m: Mesh in s.meshes["shrub"]:
		assert_eq(m.surface_get_material(0), RojanLeaves.leaf_material(), "one leaf material")
		var cols := m.surface_get_arrays(0)[Mesh.ARRAY_COLOR] as PackedColorArray
		assert_true(cols.size() > 0 and absf(cols[0].g - RojanForest.TINT.bush.g) < 0.01 and absf(cols[0].b - RojanForest.TINT.bush.b) < 0.01, "and the bush's green")
	for m: Mesh in s.meshes["tussock"]:
		assert_eq(m.surface_get_material(0), RojanTussock.material("tussock"))
	s.free()


func test_the_haze_lets_the_mountains_show() -> void:
	# seen across the valley (2 km), a good part of a mountain's own colour
	for h: float in [9.0, 12.0, 16.0]:
		assert_true(exp(-2000.0 * float(RojanLight.at(h, "clear").haze_density)) > 0.33, "at %d h" % int(h))
