extends TestCase
## Life in people's faces (PersonFace): blinking, talking, looking aside.


func _model(outfit: String, look: int) -> CharacterModel:
	var m := CharacterModel.new()
	m.outfit = outfit
	m.outfit_variant = str(look)
	add_child(m)
	PersonFace.of(m.skeleton).come(true)
	return m


func _shape(f: PersonFace, i: int) -> float:
	return f._mesh.get_blend_shape_value(i)


func test_everybody_has_a_face_that_can_move() -> void:
	for who: String in RealMen.TONES.keys() + RojanMen.WOMEN:
		var mesh := RojanMen._head(who)
		assert_eq(mesh.get_blend_shape_count(), 3, "%s: blink, talk, look" % who)
	for i in 2:      # the second is made from the first one's merged look
		var m := _model("peshmerga", 1)
		assert_true(PersonFace.of(m.skeleton) != null, "a face")
		m.queue_free()
	await frames(1)


func test_a_face_blinks_now_and_then_and_is_mostly_open() -> void:
	seed(5)
	var m := _model("villager", 0)
	var f := PersonFace.of(m.skeleton)
	f.set_process(false)
	var shut := 0
	var blinks := 0
	var was := false
	for i in 1800:      # half a minute
		f.step(1.0 / 60.0)
		var now := _shape(f, 0) > 0.7
		blinks += int(now and not was)
		shut += int(now)
		was = now
		assert_true(absf(_shape(f, 2)) <= 1.0 and _shape(f, 1) == 0.0, "eyes in range, mouth closed")
	assert_true(blinks >= 4 and blinks <= 18, "%d blinks in half a minute" % blinks)
	assert_true(shut < 180, "open nearly all the time (%d of 1800 frames shut)" % shut)
	m.queue_free()


func test_the_mouth_moves_only_while_talking() -> void:
	var m := _model("villager", 1)
	var f := PersonFace.of(m.skeleton)
	var a := PlayerAnimator.new()
	add_child(a)
	a.setup(m)
	await frames(2)
	f.set_process(false)
	a.set_idle(&"Idle_Talking")
	var most := 0.0
	for i in 240:
		f.step(1.0 / 60.0)
		most = maxf(most, _shape(f, 1))
	assert_true(most > 0.4, "opens (%.2f)" % most)
	a.set_idle(&"Idle")
	for i in 30:
		f.step(1.0 / 60.0)
	assert_eq(_shape(f, 1), 0.0, "and closes again")
	a.queue_free()
	m.queue_free()


func test_a_fallen_persons_eyes_are_shut() -> void:
	var m := _model("militia", 1)
	await frames(1)
	var f := PersonFace.of(m.skeleton)
	f.shut(true)
	await frames(3)
	assert_eq(_shape(f, 0), 1.0, "shut")
	f.shut(false)
	assert_eq(_shape(f, 0), 0.0, "open again after help")
	m.queue_free()


func test_only_people_close_by_have_the_moving_head() -> void:
	var cam := Camera3D.new()
	add_child(cam)
	cam.make_current()
	var m := _model("villager", 0)
	var body := m.skeleton.get_node("Merged") as MeshInstance3D
	assert_eq(m.meshes().size(), 2, "body and moving head")
	var apart := body.skin
	m.position = Vector3(0, 0, -30)
	await frames(40)
	assert_eq(m.meshes().size(), 1, "one mesh far away")
	assert_true(m.skeleton.get_node_or_null("Man") == null, "no second head")
	assert_true(body.skin != apart, "and its own head back in place")
	m.position = Vector3(0, -1.6, -3)
	await frames(40)
	assert_eq(m.meshes().size(), 2, "close by it moves")
	var head := m.skeleton.get_node("Man") as MeshInstance3D
	assert_eq(head.visible, body.visible, "shown and hidden with the body")
	m.queue_free()
	cam.queue_free()
