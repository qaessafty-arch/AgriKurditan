extends TestCase
## B44: on the owner's phone the ground was squares of garbage (0.15.0zz). Its
## shader did some two hundred sin() a pixel, more than any other in the game
## and than the phone's driver would hold; no computer here showed it. These
## hold it light. That it is right on a phone only a phone can say.

const LAND := "res://world/rojan/rojan_terrain.gdshaderinc"


func after_each() -> void:
	Settings.as_phone = OS.has_feature("mobile")


func test_the_ground_s_patches_come_from_a_table() -> void:
	var code := FileAccess.get_file_as_string(LAND)
	var at := code.find("float vnoise(")
	var body := code.substr(at, code.find("\n}", at) - at)
	assert_true(body.contains("noise_map") and not body.contains("hash("), "one read, no sin()")
	var table := load(RojanGrass.NOISE) as Texture2D
	assert_eq(table.get_size(), Vector2(256, 256), "the size the shader divides by")
	var image := table.get_image()
	assert_false(image.is_compressed(), "blocks of a compressed picture would show")
	assert_false(image.has_mipmaps())


func test_what_a_phone_draws_has_no_sin_a_pixel() -> void:
	var kept := ""
	var skip := false
	for line in FileAccess.get_file_as_string(LAND).split("\n"):
		if line.begins_with("#ifndef PHONE"):
			skip = true
		elif line.begins_with("#endif"):
			skip = false
		elif not skip:
			kept += line.get_slice("//", 0) + "\n"
	assert_false(kept.contains("rings("), "no rings of rain")
	assert_eq(kept.count("sin("), 1, "only in hash()")
	assert_eq(kept.count("hash("), 1, "which nothing calls")
	assert_true(kept.count("vnoise(") <= 46, "%d patches" % kept.count("vnoise("))


func test_phone_and_computer_each_get_their_own_ground() -> void:
	for phone: bool in [true, false]:
		Settings.as_phone = phone
		var m := Rojan.terrain_material(RojanTerrain.new())
		assert_eq(m.shader.resource_path.contains("_phone"), phone)
		assert_eq(m.shader.code.contains("#define PHONE"), phone)
		assert_true(m.get_shader_parameter("noise_map") is Texture2D)
