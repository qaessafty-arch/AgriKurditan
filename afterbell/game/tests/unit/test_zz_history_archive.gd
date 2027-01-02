extends TestCase
## The archive the chapters are entered from: every chapter has its niche,
## a journey is a question, and nothing is entered that is not built.

var hall: HistoryArchive


func _open(from := "") -> void:
	HistorySave.keeps = false
	HistorySave.enter = from
	hall = (load(HistoryArchive.SCENE_PATH) as PackedScene).instantiate()
	add_child(hall)
	while hall.building:
		await get_tree().process_frame


func _shut() -> void:
	hall.queue_free()
	hall = null
	await frames(3)
	get_tree().paused = false


func test_the_title_leads_there() -> void:
	assert_true(TitleScreen.menu_items().has("history"))
	assert_true(TitleScreen.menu_items().has("saga"), "beside the owner's story, not in its place")


func test_the_hall_stands_and_is_asked_in() -> void:
	await _open("dimdim")
	assert_near(hall.player.global_position.x, ArchivePlace.niche(1).x, 0.5, "back in front of the chapter just left")
	var reads := hall.place.find_children("*", "Interactable", true, false).filter(func(i: Interactable) -> bool: return i.prompt == "Read")
	assert_eq(reads.size(), 12)
	await physics_frames(30)
	assert_near(hall.player.global_position.y, ArchivePlace.GROUND, 0.2, "on the floor")
	for i in HistoryBook.ORDER.size():
		var p := ArchivePlace.niche(i) + Vector3(0, 1.0, 2.0)
		var q := PhysicsRayQueryParameters3D.create(p, p + Vector3.DOWN * 2.0, 1)
		assert_false(hall.get_world_3d().direct_space_state.intersect_ray(q).is_empty(), "floor before niche %d" % i)
	# a chapter that is not built is only read about
	var waits := HistoryBook.ORDER.map(func(r: Array) -> String: return r[0]).filter(func(id: String) -> bool: return HistoryBook.chapter(id) == null and not HistoryBook.ASK_FIRST.has(id))
	for id: String in waits:
		hall.open(id)
		assert_eq(_words(hall.plate).has("Go there"), false)
		assert_true(_words(hall.plate).has(HistoryBook.NOT_YET))
		hall.close()
		await frames(2)
	assert_true(hall.player.input_enabled)
	hall.open("dersim")
	assert_false(hall.player.input_enabled)
	assert_eq(_words(hall.plate).has("Go there"), false)
	assert_true(_words(hall.plate).has(HistoryBook.SENSITIVE))
	hall.close()
	await frames(2)
	hall.open("dimdim")
	assert_true(_words(hall.plate).has("Go there"))
	assert_true(_words(hall.plate).has("Stay here"))
	hall._open_pages("dimdim")
	await frames(2)
	assert_false(hall.plate.visible)
	hall.close()
	await _shut()


func _words(n: Node) -> Array:
	var out := []
	for c: Node in n.find_children("*", "Control", true, false):
		if c is Label or c is Button:
			out.append(c.text)
	return out


func test_how_far_one_is_in_words() -> void:
	var c := HistoryBook.chapter("dimdim")
	assert_eq(HistoryPlate.standing(c, {}), "Not begun")
	var s := HistoryRules.fresh("dimdim")
	assert_eq(HistoryPlate.standing(c, s), "You are at step 1 of %d" % c.beats.size())
	s.told = true
	assert_eq(HistoryPlate.standing(c, s), "Told to the end")
