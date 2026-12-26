extends TestCase
## Pictures on people, animals and vehicles must be packed for the graphics
## card and have smaller copies for the distance. Twenty of the animals' were
## not (found 2026-12-26): about 45 MB more on a phone, and they shimmered.

const DIRS := ["res://assets/rojan/herd", "res://assets/mounts/horse", "res://assets/mounts/eagle", "res://assets/characters/people"]


func test_models_pictures_are_packed_and_have_smaller_copies() -> void:
	var looked := 0
	for dir: String in DIRS:
		for f in ResourceLoader.list_directory(dir):
			if not f.get_extension() in ["png", "webp", "jpg"]:
				continue
			var im := (load(dir + "/" + f) as Texture2D).get_image()
			assert_true(im.is_compressed(), f + " is packed")
			assert_true(im.has_mipmaps(), f + " has smaller copies")
			looked += 1
	assert_true(looked >= 25, "%d pictures looked at" % looked)
