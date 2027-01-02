extends TestCase
## Every picture laid on a thing in the world is made smaller for far off
## (mipmaps) and packed for the graphics card (docs/MATERIALS.md). Without the
## first it shimmers as one walks; without the second it eats a phone's memory.

const FOLDERS := ["res://assets/rojan", "res://assets/characters/people", "res://assets/characters/men", "res://assets/nature"]
## pictures for the map screen and menus, the sky, and data read as numbers
const NOT_ON_THINGS := ["turf/noise.png", "/map/", "/sky/", "T_Men_Heads"]
const LOSSLESS := ["relief.png", "sun_hours.png", "wall_wear.png"]       ## masks: packing would smear their edges


func test_pictures_on_things_have_smaller_copies_and_are_packed() -> void:
	var seen := 0
	for f: String in FOLDERS:
		for path in _imports(f):
			if NOT_ON_THINGS.any(func(s: String) -> bool: return s in path):
				continue
			var c := ConfigFile.new()
			c.load(path)
			if str(c.get_value("remap", "importer", "")) != "texture":
				continue
			seen += 1
			assert_true(bool(c.get_value("params", "mipmaps/generate", false)), "no mipmaps: " + path)
			if not path.get_file().trim_suffix(".import") in LOSSLESS:
				assert_eq(int(c.get_value("params", "compress/mode", 0)), 2, "not packed: " + path)
	assert_true(seen > 100, "%d pictures looked at" % seen)


func _imports(dir: String) -> Array[String]:
	var out: Array[String] = []
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".import"):
			out.append(dir + "/" + f)
	for d in DirAccess.get_directories_at(dir):
		out.append_array(_imports(dir + "/" + d))
	return out


func test_rugs_have_threads_and_the_tea_is_light() -> void:
	var rug := RojanSurfaces.material("carpet")
	assert_true(rug.detail_enabled and rug.detail_normal != null, "a rug has its threads")
	assert_true(rug.albedo_texture.get_image().has_mipmaps())
	var tea := TeaSet.mesh()
	assert_eq(tea.get_surface_count(), 3, "steel, glaze and glass")
	var tris := 0
	for s in 3:
		tris += (tea.surface_get_arrays(s)[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() / 3
	assert_true(tris < 7000, "%d triangles" % tris)


func test_cloth_takes_the_rain_and_dries_to_what_it_was() -> void:
	Weather.set_wetness(0.0)
	var m := RealMen.cloth_material()
	var dry := m.albedo_color
	Weather.set_wetness(1.0)
	assert_true(m.albedo_color.r < dry.r * 0.8 and m.roughness < 0.9, "dark and smooth in the rain")
	Weather.set_wetness(0.0)
	assert_near(m.albedo_color.r, dry.r, 0.001, "as it was")
	assert_near(m.roughness, 1.0, 0.001)


## A face is seen from the side its corners run clockwise; its normals must
## point that way too, or it is lit from behind: the pack's straps were
## black on the chest for that.
func test_things_made_in_code_are_not_inside_out() -> void:
	for m: Array in [["pack 0", PackModel.mesh(0)], ["pack 3", PackModel.mesh(3)], ["tea", TeaSet.mesh()]]:
		var wrong := 0
		var all := 0
		for s in (m[1] as ArrayMesh).get_surface_count():
			var a := (m[1] as ArrayMesh).surface_get_arrays(s)
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
			for i in range(0, v.size() - 2, 3):
				var face := (v[i + 2] - v[i]).cross(v[i + 1] - v[i])
				if face.length() < 1e-9:
					continue
				all += 1
				if face.normalized().dot((n[i] + n[i + 1] + n[i + 2]).normalized()) < -0.1:
					wrong += 1
		assert_true(wrong < all * 0.01, "%s: %d of %d faces lit from behind" % [m[0], wrong, all])
