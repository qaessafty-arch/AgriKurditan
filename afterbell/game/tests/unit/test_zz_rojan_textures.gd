extends TestCase
## Every texture of a Rojan model is compressed for the graphics card and has
## its smaller sizes (rules/assets.md). A plain import takes four to eight
## times the memory and shimmers at a distance; five guns and a branch had it.

const ROOT := "res://assets/rojan"


func test_model_textures_are_compressed_with_mipmaps() -> void:
	var bad: Array[String] = []
	var seen := 0
	for kind in DirAccess.get_directories_at(ROOT):
		for asset in DirAccess.get_directories_at("%s/%s" % [ROOT, kind]):
			var dir := "%s/%s/%s/textures" % [ROOT, kind, asset]
			if not DirAccess.dir_exists_absolute(dir):
				continue
			for f in DirAccess.get_files_at(dir):
				if not f.ends_with(".import"):
					continue
				var cfg := ConfigFile.new()
				assert_eq(cfg.load(dir + "/" + f), OK, f)
				seen += 1
				if int(cfg.get_value("params", "compress/mode", 0)) != 2 or not bool(cfg.get_value("params", "mipmaps/generate", false)):
					bad.append(f)
	assert_true(seen > 50, "the models' textures were found (%d)" % seen)
	assert_eq(bad, [] as Array[String], "every one compressed, with mipmaps")


## The women's faces and clothes were shipped whole: memory on a phone, and
## cloth that flickered far off (B72).
func test_peoples_and_animals_textures_are_too() -> void:
	for dir: String in ["res://assets/characters/real", "res://assets/rojan/wild"]:
		var seen := 0
		for f in DirAccess.get_files_at(dir):
			if not f.ends_with(".webp.import"):
				continue
			var cfg := ConfigFile.new()
			assert_eq(cfg.load(dir + "/" + f), OK, f)
			seen += 1
			assert_eq(int(cfg.get_value("params", "compress/mode", 0)), 2, f)
			assert_true(bool(cfg.get_value("params", "mipmaps/generate", false)), f + " has mipmaps")
		assert_true(seen > 9, dir)
