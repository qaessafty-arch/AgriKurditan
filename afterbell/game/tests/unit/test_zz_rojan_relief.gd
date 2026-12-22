extends TestCase
## The baked relief (tools/assets/build_relief.py) belongs to the land as it
## is now: if RojanTerrain's shape changes, bake it again.


func _image() -> Image:
	return (load(Rojan.RELIEF) as Texture2D).get_image()


func test_the_baked_slopes_are_the_lands_own() -> void:
	var img := _image()
	assert_eq(img.get_size(), Vector2i(1024, 1024))
	assert_false(img.is_compressed(), "four separate measures: compression would mix them")
	var t := RojanTerrain.new()
	assert_eq(t.seed, Rojan.RELIEF_SEED, "baked for this land")
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	var off := 0
	for i in 200:
		var px := Vector2i(rng.randi_range(10, 1013), rng.randi_range(10, 1013))
		var w := (Vector2(px) + Vector2(0.5, 0.5)) * 4.0 - Vector2.ONE * RojanTerrain.HALF
		var n := t.normal(w.x, w.y, 4.0)
		var c := img.get_pixelv(px)
		if Vector2(c.r * 2.0 - 1.0, c.g * 2.0 - 1.0).distance_to(Vector2(n.x, n.z)) > 0.06:
			off += 1
	assert_true(off <= 6, "%d of 200 spots have another slope than the bake" % off)


func test_the_villages_stand_in_the_sun() -> void:
	var img := _image()
	for id: String in ["old_village"] + RojanSettlements.HAMLET_IDS:
		var at: Vector2 = (RojanTerrain.PLACES[id].at as Vector2 + Vector2.ONE * RojanTerrain.HALF) / 4.0
		var c := img.get_pixelv(Vector2i(at))
		assert_true(c.b > 0.9, "%s is lit at noon" % id)
		assert_true(c.a > 0.5, "%s lies open" % id)


func test_the_ground_and_the_woods_use_it() -> void:
	var m := Rojan.terrain_material(RojanTerrain.new())
	assert_eq(m.get_shader_parameter("relief_on"), 1.0)
	assert_true(Rojan.terrain_material(RojanTerrain.new(7)).get_shader_parameter("relief_on") != 1.0, "not on another land")
	assert_true(RojanLeaves.leaf_material().get_shader_parameter("relief") != null, "near trees")
	assert_true(RojanForest.far_material().get_shader_parameter("relief") != null, "far trees")
