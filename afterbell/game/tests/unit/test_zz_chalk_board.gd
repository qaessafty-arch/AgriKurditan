extends TestCase
## The school board (F142): it asks 2 + 2, and in the last film of its
## chapter somebody writes 1 on it.


func test_the_board_asks() -> void:
	var root := SagaThings.make("board")
	add_child(root)
	var c := root.get_node(^"ChalkBoard") as ChalkBoard
	assert_eq(ChalkBoard.SUM, "2+2=")
	assert_true(c._ask.visible and c.done == 0.0, "a question, no answer")
	assert_eq(root.find_children("*", "Label3D", true, false).size(), 0, "the old sum is gone")
	for i in ChalkBoard.SUM.length() + 1:
		var p := ChalkBoard.corner(i)
		assert_true(absf(p.x) < 0.95 and absf(p.x + ChalkBoard.WIDE) < 0.95, "sign %d is on the board" % i)
	c.show_answer(0.5)
	assert_false(c._ask.visible, "rubbed out")
	var part := c.done
	c.show_answer(0.65)
	assert_true(c.done > part and c.done < 1.0, "stroke by stroke")
	var first := c.hand_at(0.46)
	assert_true(first.distance_to(c.hand_at(0.65)) > 0.05, "the hand goes along")
	c.show_answer(1.0)
	assert_eq(c.done, 1.0)
	assert_true(c._answer.mesh.get_surface_count() == 1, "the 1 stands there")
	root.queue_free()
	await frames(2)


func test_the_chapter_ends_at_the_board() -> void:
	var t: Dictionary = SagaRules.chapters()[1]
	assert_eq(t.id, "empty_village")
	var shots := SagaRules.shots(t.closing)
	assert_true(shots.any(func(s: Dictionary) -> bool: return s.has("board")), "the board is in the closing film")
	Campaign.new_campaign()
	RojanSave.on = false
	SagaSave.on = true
	SagaSave.keeps = false
	SagaSave.begin = {}
	RojanFilm.on = false
	var rj: Rojan = (load(Rojan.SCENE_PATH) as PackedScene).instantiate()
	add_child(rj)
	await physics_frames(10)
	rj.film.play(shots.filter(func(s: Dictionary) -> bool: return s.has("board")))
	var written := 0.0
	var near := INF
	for i in 3000:
		if not rj.film.playing:
			break
		await frames(1)
		var f := rj.film._props
		if f and is_instance_valid(f):
			written = maxf(written, f.chalk.done)
			if f.chalk.done > 0.3 and f.chalk.done < 0.9:
				near = minf(near, f.hand.reached)
	assert_eq(written, 1.0, "the answer is written before the picture goes")
	assert_true(near < 0.24, "by his own hand, %.2f m from the chalk" % near)
	assert_false(rj.film.playing)
	await frames(3)
	assert_eq(rj.find_children("FilmProps*", "", true, false).size(), 0, "the film's board is taken away")
	rj.queue_free()
	SagaSave.on = false
	await frames(3)
