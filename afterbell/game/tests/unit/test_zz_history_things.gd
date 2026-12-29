extends TestCase
## The things, arms and animals of the history chapters: each can be made, is
## cheap enough to stand about in numbers, and what Dimdim's list in
## docs/HISTORY.md promises is really put out by its states.


func test_every_thing_can_be_made_and_is_light() -> void:
	var kinds := EraThings.kinds()
	for kind in ["matchlock", "bow", "shield", "sabre", "spear", "arms_rack", "ladle", "grain_pit", "cradle", "loom", "cannon", "wicker_screen", "tent", "mule_pack", "high_saddle", "halter"]:
		assert_true(kinds.has(kind), kind)
	for kind in kinds:
		var t := EraThings.make(kind)
		assert_true(t.mesh.get_surface_count() > 0, kind + " has a shape")
		var tris := 0
		for s in t.mesh.get_surface_count():
			tris += (t.mesh as ArrayMesh).surface_get_array_index_len(s) / 3
			assert_true(t.mesh.surface_get_material(s) != null, kind + " is painted")
		assert_true(tris < 9000, "%s is %d triangles" % [kind, tris])
		assert_true(t.get_aabb().get_longest_axis_size() < 12.0, kind + " is of a thing's size")
		t.free()


func test_the_animals_stand_at_their_own_size() -> void:
	for a: Array in [["mule", 1.4, 2.0], ["dog", 0.5, 1.1], ["hen", 0.25, 0.5]]:
		var b := EraBeast.new().setup(a[0], Vector3.ZERO, 0.0, 1, a[0] == "mule")
		add_child(b)
		await frames(2)
		var top := 0.0
		for mi: MeshInstance3D in b.find_children("*", "MeshInstance3D", true, false):
			if mi.skin == null:
				top = maxf(top, (mi.global_transform * mi.get_aabb()).end.y)
		for sk: Skeleton3D in b.find_children("*", "Skeleton3D", true, false):
			for i in sk.get_bone_count():
				top = maxf(top, (sk.global_transform * sk.get_bone_global_pose(i)).origin.y)
		assert_true(top > a[1] and top < a[2], "%s reaches %.2f m" % [a[0], top])
		b.queue_free()
	await frames(1)


func test_a_hen_keeps_near_her_place() -> void:
	var cam := Camera3D.new()
	add_child(cam)
	cam.position = Vector3(0, 1, 4)
	cam.make_current()
	var hen := EraBeast.new().setup("hen", Vector3.ZERO, 0.0, 2)
	add_child(hen)
	var far := 0.0
	var went := 0.0
	for i in 40:
		for k in 20:
			hen._process(0.05)
		far = maxf(far, hen.position.length())
		went += hen.position.length()
	assert_true(went > 0.0, "she walks about")
	assert_true(far < 1.8, "she got %.2f m away" % far)
	hen.queue_free()
	cam.queue_free()
	await frames(1)


func test_the_chapters_horse_wears_no_modern_saddle() -> void:
	var horse := RojanHorse.new()
	add_child(horse)
	EraBeast.harness(horse)
	var body: MeshInstance3D = horse.model.find_child("Horse", true, false)
	assert_eq(body.mesh.resource_path, EraBeast.BARE)
	assert_true(body.skin != null, "it still moves with its bones")
	assert_true(horse.model.find_child("HighSaddle*", true, false) != null, "a saddle of the time")
	horse.queue_free()
	await frames(1)


func test_dimdims_states_put_out_what_its_list_names() -> void:
	var c := HistoryBook.chapter("dimdim")
	var seen := {}
	for s: Dictionary in c.states.values():
		for b: Array in s.get("beasts", []):
			seen[b[0]] = true
		for t: Array in s.get("things", []):
			seen[t[0]] = true
		for f: Array in s.get("folk", []):
			seen[f[0]] = true
		for key in ["flock", "horse", "army", "shells", "smoke", "heard", "hearth"]:
			if s.has(key):
				seen[key] = true
	for what in ["mule", "dog", "hen", "flock", "horse", "arms_rack", "wicker_screen", "stone_heap", "lords", "army", "shells", "smoke", "heard", "hearth"]:
		assert_true(seen.has(what), what)
	# the two real men are seen, and have no name, no words and no part
	for who: Dictionary in c.characters.values():
		assert_true(not c.real_people.has(who.name) and who.looks[0] != "lords", str(who.name))
