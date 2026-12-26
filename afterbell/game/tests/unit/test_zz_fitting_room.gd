extends TestCase
## The fitting room: the look as text (also what a stranger may send), the made
## faces, and the screen itself.

const HOSTILE := ["", "0", "1", "999", "1zzzzzzzzzzzzzzzzzzzzzzzzzzzzzzz", "é٣🙂", "1-1-1-1-1-1-1-1-1-1-1-1-1-1-1-1", "res://player/player.gd"]

var _was := {}


func before_each() -> void:
	_was = Net.profile.duplicate(true)


func after_each() -> void:
	Net.profile = _was
	Settings.set_value("net/profile", _was.duplicate(true))
	Screen.force("")


func _all() -> Array[PersonLook]:
	var out: Array[PersonLook] = []
	for w: bool in [false, true]:
		for i in range(1, FaceRecipes.count(w) + 1):
			out.append(PersonLook.new().take_face(w, i))
	return out


func test_a_look_survives_being_written_and_read() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	for i in 60:
		var p := PersonLook.new()
		p.woman = i % 2
		p.shuffle(rng)
		p.jacket = rng.randi_range(0, 12)
		p.scarf = rng.randi_range(0, 6)
		assert_eq(PersonLook.read(p.code()).code(), p.code(), "look %d reads back the same" % i)
	assert_eq(PersonLook.new().code(), "", "nothing changed, nothing to send")


func test_a_stranger_cannot_send_a_broken_look() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var all: Array = HOSTILE.duplicate()
	all.append("1" + "z".repeat(100000))
	for i in 200:
		var t := ""
		for k in rng.randi_range(0, 50):
			t += char(rng.randi_range(32, 122))
		all.append(t)
	all.append_array([null, 7, 1.5, [], {}, ["1"], PackedByteArray([1, 2]), NAN])
	for bad: Variant in all:
		var kept: String = Net._sanitize({"name": "A", "person": bad}).person
		assert_true(kept.length() <= 32, "never longer than a look")
		assert_eq(PersonLook.clean(kept), kept, "and in order")
		var p := PersonLook.read(kept)
		for f: String in PersonLook.FIELDS:
			assert_between(float(p.get(f)), 0.0, float(PersonLook.FIELDS[f] - 1), f)
		assert_true(p.face <= FaceRecipes.count(p.woman == 1), "a face there is")
	assert_eq(Net._sanitize({"name": "A"}).person, "", "an older game sends none")


func test_kept_looks_are_checked() -> void:
	var good := PersonLook.new().take_face(false, 3).code()
	assert_eq(Net.clean_looks([[1, good], "x", [9, "%%"], [1], null, [2.0, good]]), [[1, good], [3, PersonLook.clean("%%")], [2, good]], "only what can be read")
	assert_eq(Net.clean_looks("no"), [], "not a list")
	var many := []
	for i in 40:
		many.append([0, good])
	assert_eq(Net.clean_looks(many).size(), Net.LOOKS_KEPT, "and no more than there is room for")


func test_every_face_is_there_and_is_its_own() -> void:
	assert_eq([FaceRecipes.count(false), FaceRecipes.count(true)], [20, 14], "faces to choose from")
	var seen := {0: [], 1: []}
	for p in _all():
		var pts := FaceKit.points(p)
		var near := INF
		for q: Array in seen[p.woman]:
			# shape (mm between the same points) and what is seen at once
			var d := 0.0
			for i in range(0, pts.size(), 7):
				d += pts[i].distance_to((q[0] as PackedVector3Array)[i])
			d = d / (pts.size() / 7.0) * 100.0
			var o: PersonLook = q[1]
			d += 1.0 * absi(p.tone - o.tone) + 0.5 * absi(p.age - o.age) + float(p.beard != o.beard) + float(p.brow != o.brow) + float(p.hair_color != o.hair_color)
			near = minf(near, d)
		assert_true(near > 2.0, "%s %d differs from the others (%.1f)" % ["woman" if p.woman else "man", p.face, near])
		seen[p.woman].append([pts, p])


func test_every_neck_stays_inside_the_collar() -> void:
	for p in _all():
		var widest := 0.0
		for v: Vector3 in (FaceKit.head(p)[0] as ArrayMesh).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
			if v.y < 1.535:
				widest = maxf(widest, absf(v.x))
		assert_true(widest < 0.076, "%s %d: %.0f mm to each side" % ["woman" if p.woman else "man", p.face, widest * 1000.0])


func test_a_made_face_is_worn_moves_and_costs_little() -> void:
	for p: PersonLook in [PersonLook.new().take_face(false, 4), PersonLook.new().take_face(true, 3)]:
		for bare in 2:
			p.bare = bare
			var m := CharacterModel.new()
			m.outfit = "peshmerga"
			m.outfit_variant = "0"
			m.person = p
			m.merge = false
			add_child(m)
			var head := m.skeleton.get_node_or_null("Man") as MeshInstance3D
			assert_true(head != null, "their own head")
			assert_eq(head.mesh.get_blend_shape_count(), 3, "that blinks, talks and glances")
			assert_eq(m.skeleton.get_node_or_null("Hair") != null, bare == 1 and FaceKit.HAIRS[p.hair][1] != "", "hair only on a bare head")
			assert_true(m.skeleton.get_node_or_null("Hands") != null, "hands of their own skin")
			var tris := 0
			for c in m.skeleton.find_children("*", "MeshInstance3D", true, false):
				var mesh := (c as MeshInstance3D).mesh
				for s in mesh.get_surface_count():
					var idx: Variant = mesh.surface_get_arrays(s)[Mesh.ARRAY_INDEX]
					tris += (idx as PackedInt32Array).size() / 3 if idx else 0
			assert_true(tris < 30000, "%d triangles, dressed" % tris)
			m.queue_free()
			await frames(1)


func test_every_hairstyle_has_its_hairline_and_short_hair_costs_little() -> void:
	for woman in 2:
		for i: int in FaceKit.hairs(woman == 1):
			var p := PersonLook.new().take_face(woman == 1, 1)
			p.hair = i
			for bare in 2:
				p.bare = bare
				for f: String in FaceKit.files(p):
					assert_true(ResourceLoader.exists(f), "%s is there for hair %d" % [f, i])
			var a: Array = FaceKit.head(p)[1]
			if FaceKit.shapes(woman == 1).grown.has(FaceKit.HAIRS[i][1]):
				var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
				var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
				assert_between(ix.size() / 3.0, 1000.0, 12000.0, "short hair %d, %d triangles" % [i, ix.size() / 3])
				var top := 0.0
				for q: Vector3 in (FaceKit.head(p)[0] as ArrayMesh).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
					top = maxf(top, q.y)
				var high := 0.0
				for q in v:
					high = maxf(high, q.y)
				assert_between(high - top, 0.005, 0.05, "hair %d stands %.1f mm over the head" % [i, (high - top) * 1000.0])


func test_clothes_keep_their_shape_after_many_people() -> void:
	var tops: Array[float] = []
	for i in 4:
		var m := CharacterModel.new()
		m.outfit = "peshmerga"
		m.outfit_variant = "2"
		m.merge = false
		m.person = PersonLook.new().take_face(true, i + 1)
		add_child(m)
		var top := -INF
		for c in m.skeleton.find_children("*", "MeshInstance3D", true, false):
			top = maxf(top, (c as MeshInstance3D).get_aabb().end.y)
		tops.append(top)
		m.queue_free()
		await frames(1)
	assert_near(tops[3], tops[0], 0.004, "the headscarf does not sink with each one made")


func test_a_friend_wears_what_they_chose() -> void:
	var p := PersonLook.new().take_face(true, 2)
	var r := RemotePlayer.new().setup(5, "Friend", 1, "peshmerga", p.code())
	add_child(r)
	assert_eq(r.model.person.code(), p.code(), "as sent")
	var s := RemotePlayer.new().setup(6, "Friend", 1, "", p.code())
	add_child(s)
	assert_true(s.model.person == null or s.model.person.plain(), "the story has its own clothes and faces")
	r.queue_free()
	s.queue_free()
	await frames(1)


func _open() -> TitleScreen:
	Net.profile.outfit = 0
	Net.profile.person = ""
	Net.profile.looks = []
	var t := (load(TitleScreen.SCENE_PATH) as PackedScene).instantiate() as TitleScreen
	add_child(t)
	await frames(2)
	t.open_fitting_room()
	await frames(2)
	return t


func test_choosing_undoing_and_keeping() -> void:
	var t := await _open()
	var f := t.fitting
	f.pick_face(4)
	assert_eq([t.stage.fighter.person.face, t.stage.fighter.person.woman], [4, 0], "seen on the fighter")
	f._choose("beard", 0, true)
	f._choose("tone", 6, false)
	var third := f.person.code()
	f.undo()
	f.undo()
	assert_eq([f.person.face, f.person.beard], [4, PersonLook.new().take_face(false, 4).beard], "two steps back")
	f.redo()
	f.redo()
	assert_eq(f.person.code(), third, "and forward again")
	f.undo()
	f.pick_sex(1)
	f.pick_face(2)
	assert_eq(f._now, f._past.size() - 1, "a new choice drops what was taken back")
	assert_eq(f.person.woman, 1, "a woman")
	for i in 60:
		f.random()
	assert_true(f._past.size() <= FittingRoom.HISTORY, "the steps kept have an end")
	f.person = PersonLook.read(third)
	f._keep_step()
	f.show_page(4)
	var keep := f._list.find_children("*", "Button", true, false)[0] as Button
	keep.pressed.emit()
	assert_eq(Net.profile.looks, [[0, third]], "a look is kept")
	f.reset()
	assert_eq(f.person.code(), "", "back to the clothes' own")
	f._go_to(Net.profile.looks[0], true)
	f.done()
	await frames(2)
	assert_eq(str(Net.profile.person), third, "what was chosen stays")
	assert_eq(t.fitting, null, "the room is closed")
	assert_eq(str((Settings.get_value("net/profile") as Dictionary).person), third, "and is on the disk")
	assert_true(not t.stage.fitting and t.stage.fighter.person.code() == third, "the menu's fighter wears it")
	t.queue_free()
	await frames(2)


func test_every_page_fits_both_ways_up() -> void:
	var t := await _open()
	var f := t.fitting
	f.pick_face(1)
	for how: String in ["landscape", "portrait"]:
		Screen.force(how)
		f._lay_out()
		for i in FittingRoom.TABS.size():
			f.show_page(i)
			await frames(2)
			var room := f._scroll.get_global_rect().grow(1.0)
			for c: Control in f._list.find_children("*", "Control", true, false):
				if c is Button or c is Slider:
					var r := c.get_global_rect()
					assert_true(r.position.x >= room.position.x and r.end.x <= room.end.x, "%s, %s: %s inside" % [how, FittingRoom.TABS[i], c])
					assert_true(r.size.y >= 48.0, "big enough for a thumb")
		var free := f._tools.get_global_rect()
		assert_true(not free.intersects(f._panel.get_global_rect()), "%s: the view's buttons are beside the panel" % how)
	t.queue_free()
	await frames(2)


func test_sliders_follow_the_hand_and_are_one_step() -> void:
	var t := await _open()
	var f := t.fitting
	f.pick_face(1)
	f.show_page(1)
	await frames(1)
	var s := f._list.find_children("*", "HSlider", true, false)[0] as HSlider
	var before := f._now
	var head := t.stage.fighter.skeleton.get_node("Man") as MeshInstance3D
	var mesh := head.mesh
	s.drag_started.emit()
	for v in [1, 2, 3]:
		s.value = v
	assert_true(head.mesh != mesh, "the face follows")
	assert_eq(f._now, before, "no step while it is held")
	s.drag_ended.emit(true)
	assert_eq([f._now, f.person.shaped[0]], [before + 1, 3], "one step when let go")
	t.queue_free()
	await frames(2)
