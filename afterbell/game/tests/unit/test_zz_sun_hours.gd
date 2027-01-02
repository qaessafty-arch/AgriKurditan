extends TestCase
## The mountains' shadows through the day (F145): the bake knows when each
## spot has the sun, and it is the sun RojanLight moves.


func after_each() -> void:
	RenderingServer.global_shader_parameter_set(&"sun_now", Vector4(0.5, 0.0, 0.02, 0.0))


func _lit(img: Image, at: Vector2, hour: float) -> bool:
	var px := Vector2i(((at + Vector2.ONE * RojanTerrain.HALF) / 8.0).floor())
	var c := img.get_pixelv(px)
	var now := RojanLook.sun_now(hour)
	if now.y > 0.5:
		return c.b > 0.5
	return c.g - c.r > 0.02 and now.x > c.r and now.x < c.g


## Whether the land itself lets the sun through, walked along its ray.
func _ray(t: RojanTerrain, at: Vector2, hour: float) -> bool:
	var w := RojanLight.where(hour, Rojan.SKY_SUN_ELEVATION)
	var dir := Rojan.sun_direction(w.x, w.y)
	var from := Vector3(at.x, t.height(at.x, at.y) + 3.0, at.y)
	var d := 24.0
	while d < 2200.0:
		var p := from + dir * d
		if absf(p.x) > RojanTerrain.HALF or absf(p.z) > RojanTerrain.HALF:
			break
		if t.height(p.x, p.z) > p.y:
			return false
		d *= 1.05
	return true


func test_the_bake_has_the_sun_where_the_land_lets_it_through() -> void:
	var img := (load(RojanLook.SUN_HOURS) as Texture2D).get_image()
	assert_eq(img.get_size(), Vector2i(768, 768))
	assert_false(img.is_compressed(), "hours: compression would mix them")
	var t := RojanTerrain.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 31
	for hour: float in [7.5, 9.0, 12.0, 15.5, 17.0, 23.0]:
		var wrong := 0
		for i in 120:
			var at := Vector2(rng.randf_range(-2600, 2600), rng.randf_range(-2600, 2600))
			if _lit(img, at, hour) != _ray(t, at, hour):
				wrong += 1
		assert_true(wrong <= 12, "%d of 120 spots differ at %.1f" % [wrong, hour])


func test_morning_and_evening_have_other_shadows() -> void:
	var img := (load(RojanLook.SUN_HOURS) as Texture2D).get_image()
	var turned := 0
	for z in range(-2600, 2600, 100):
		for x in range(-2600, 2600, 100):
			if _lit(img, Vector2(x, z), 7.5) != _lit(img, Vector2(x, z), 16.5):
				turned += 1
	assert_true(turned > 150, "the shadows go round with the sun (%d)" % turned)


## Ground, rock, grass and trees ask the same question, so a shaded slope
## has no sunlit grass on it.
func test_all_that_grows_is_shaded_as_its_ground() -> void:
	for f: String in ["rojan_terrain.gdshaderinc", "rojan_crag.gdshaderinc", "rojan_leaves.gd", "rojan_grass.gd", "rojan_tussock.gd", "house_wall.gdshader"]:
		assert_true(FileAccess.get_file_as_string("res://world/rojan/" + f).contains("sun_lit("), f)


func test_far_rocks_are_as_light_as_near_ones() -> void:
	for id: String in ["boulder_1", "boulder_2", "stone_1"]:
		var m := load("res://assets/rojan/painted/%s/%s_game.res" % [id, id]) as Mesh
		var cols: PackedColorArray = RojanLite.of(m).surface_get_arrays(0)[Mesh.ARRAY_COLOR]
		var sum := 0.0
		for c in cols:
			sum += c.srgb_to_linear().get_luminance()
		print("rock %s %.3f" % [id, sum / cols.size()])
		assert_true(sum / cols.size() > 0.08, "%s is not black (%.3f)" % [id, sum / cols.size()])


## The coarse ridges that shade people and cars: under the land everywhere,
## so they never shade what stands on top, and a phone can carry them.
func test_the_ridges_in_the_shadow_map() -> void:
	var t := RojanTerrain.new()
	var r := RidgeShade.new(t, get_tree().root.world_3d.scenario)
	var v: PackedVector3Array = r.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	for i in range(0, v.size(), 97):
		assert_true(v[i].y < t.height(v[i].x, v[i].z), "under the land")
	assert_true(r.mesh.surface_get_array_index_len(0) / 3 < 9000, "triangles in the shadow map")
