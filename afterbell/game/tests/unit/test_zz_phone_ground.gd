extends TestCase
## B44: on the owner's phone the ground was squares of garbage (0.15.0zz). Its
## shader made over a hundred reads and two hundred sin() a pixel, far more
## than any other in the game; no computer here showed the fault. These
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


## What is left of the ground's fragment() for a phone.
func _phone_code() -> String:
	var kept := ""
	var on: Array[bool] = [true]
	for line in FileAccess.get_file_as_string(LAND).split("\n"):
		if line.begins_with("#ifdef PHONE"):
			on.append(true)
		elif line.begins_with("#ifndef PHONE"):
			on.append(false)
		elif line.begins_with("#else"):
			on[-1] = not on[-1]
		elif line.begins_with("#endif"):
			on.pop_back()
		elif not on.has(false):
			kept += line.get_slice("//", 0) + "\n"
	assert_eq(on.size(), 1, "every #if is closed")
	return kept.substr(kept.find("void fragment"))


func test_a_phone_reads_a_third_of_what_it_did() -> void:
	var code := _phone_code()
	var reads := code.count("texture(") + code.count("layer(") + code.count("vnoise(")
	assert_true(reads <= 34, "%d reads a pixel" % reads)
	assert_eq(code.count("sin(") + code.count("hash(") + code.count("rings("), 0, "and no sines")


## A layer far off is one colour, written in the shader: it must be its photo's.
func test_the_mean_colours_are_the_photos() -> void:
	var code := FileAccess.get_file_as_string(LAND)
	for layer: String in Rojan.LAYERS:
		var m := RegEx.create_from_string("const vec3 %s_mean = vec3\\(([0-9.]+), ([0-9.]+), ([0-9.]+)\\)" % layer).search(code)
		assert_true(m != null, layer)
		if m == null:
			continue
		var asset: String = Rojan.LAYERS[layer]
		var image := (load(Rojan.TEX % [asset, asset, "diff"]) as Texture2D).get_image()
		if image.is_compressed():
			image.decompress()
		var sum := Vector3.ZERO
		for y in 64:
			for x in 64:
				var c := image.get_pixel(x * image.get_width() / 64, y * image.get_height() / 64).srgb_to_linear()
				sum += Vector3(c.r, c.g, c.b) / 4096.0
		var said := Vector3(float(m.get_string(1)), float(m.get_string(2)), float(m.get_string(3)))
		assert_true(sum.distance_to(said) < 0.035, "%s: %s, said %s" % [layer, sum, said])


func test_phone_and_computer_each_get_their_own_ground() -> void:
	for phone: bool in [true, false]:
		Settings.as_phone = phone
		var m := Rojan.terrain_material(RojanTerrain.new())
		assert_eq(m.shader.resource_path.contains("_phone"), phone)
		assert_eq(m.shader.code.contains("#define PHONE"), phone)
		assert_true(m.get_shader_parameter("noise_map") is Texture2D)


## Said only in the included file, the kind of shader is not known and the
## engine draws plain white without a word.
func test_each_ground_names_its_kind_before_the_shared_part() -> void:
	for f: String in ["rojan_terrain", "rojan_terrain_phone"]:
		var code := FileAccess.get_file_as_string("res://world/rojan/%s.gdshader" % f)
		var kind := code.find("shader_type spatial;")
		assert_true(kind >= 0 and kind < code.find("#include"), f)
	assert_false(FileAccess.get_file_as_string(LAND).contains("shader_type"))
