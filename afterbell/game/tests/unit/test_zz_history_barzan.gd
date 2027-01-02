extends HistoryCase
## The Barzan Revolt, played from its first step to its last on its own land,
## and what is its own: a raft that is steered, an aeroplane that can be hidden
## from and brought down.


func before_each() -> void:
	chapter_id = "barzan"


func test_everyone_and_every_goal_stands_on_ground() -> void:
	await all_stand_on_ground()


func test_the_whole_chapter_can_be_played() -> void:
	await play_through([])


## Real people are named in the archive and nowhere else.
func test_nobody_real_speaks_or_is_shown() -> void:
	var c := HistoryBook.chapter("barzan")
	assert_eq(HistoryRules.faults(c).size(), 0, str(HistoryRules.faults(c)))
	for page: String in ["raids", "numbers"]:
		assert_eq(c.codex[page].kind, "disputed", page)
	for id: String in c.states:
		for f: Array in c.states[id].get("folk", []):
			assert_true(ThirtiesDress.MEN.has(f[0]), "%s in %s" % [f[0], id])


## The chapter open, its first film over.
func _begun() -> void:
	await _open()
	while era.story.busy:
		era.film.skip()
		await get_tree().process_frame


# --- the raft ----------------------------------------------------------------------

func test_water_carries_whoever_does_nothing_and_a_paddle_is_stronger_by_the_bank() -> void:
	var v := Vector2.ZERO
	for i in 600:
		v = EraRaft.drift(v, Vector2.ZERO, Vector2(2.0, 0.0), 1.0 / 60.0)
	assert_near(v.x, 2.0, 0.05, "it goes as fast as the river")
	for i in 600:
		v = EraRaft.drift(v, Vector2(-1.0, 0.0), Vector2(2.0, 0.0), 1.0 / 60.0)
	assert_true(v.x > -0.6 and v.x < 0.2, "and is nearly held against its middle (%.2f)" % v.x)


## Somebody who looks where they go gets over; whoever lets it drift is towed back.
func test_both_crossings_can_be_steered() -> void:
	await _begun()
	for i in era.chapter.beats.size():
		if era.chapter.beats[i]["do"] == "raft":
			await _cross(i)
	await _shut()


func _cross(i: int) -> void:
	era.stage.put(HistoryRules.state_at(era.chapter, i))
	era.story.state = HistoryRules.fresh("barzan")
	era.story.state.beat = i
	await physics_frames(3)
	era.story._ready_beat()
	era.stage.use.take.use(era.player)
	var r := era.story.raft
	assert_true(r != null, "it is cast off")
	var to := Vector2(r.to.x, r.to.z)
	var t := 0
	while is_instance_valid(r) and not r.over and t < 60 * 70:
		t += 1
		var p := Vector2(r._raft.global_position.x, r._raft.global_position.z)
		var wish := (to - p).normalized() * 1.4 - r.current(p).normalized() * 0.55
		for s: Array in r.stones:                 # round what stands in it
			var d: Vector2 = p - (s[0] as Vector2)
			if d.length() < float(s[1]) + 6.0 and d.dot(to - p) < 0.0:
				wish += d.normalized() * 0.7 + d.orthogonal().normalized() * signf(d.orthogonal().dot(to - p)) * 1.2
		era.player.move_override = wish.rotated(era.player.camera_yaw).limit_length(1.0)
		await get_tree().physics_frame
	assert_true(t < 60 * 70, "step %d: over in %.0f s, struck %d stones" % [i, t / 60.0, r.knocks if is_instance_valid(r) else 0])
	print("    crossing %d: %.0f s" % [i, t / 60.0])
	era.player.move_override = Vector2.INF
	assert_true(era.place.floor_at(era.player.global_position.x, era.player.global_position.z) > era.place.land.valley[4].y, "and ashore")
	while era.hud.dialogue.visible:
		era.hud.dialogue._cooldown = 0.0
		era.hud.dialogue._text.visible_characters = -1
		era.hud.dialogue.advance()
		await get_tree().process_frame
	await frames(3)


# --- the aeroplane -----------------------------------------------------------------

func test_stone_and_distance_save_from_a_bomb() -> void:
	assert_true(EraAir.hurt_at(2.0, true, false) > 80.0)
	assert_true(EraAir.hurt_at(2.0, false, true) < 20.0, "behind a wall, lying down")
	assert_eq(EraAir.hurt_at(EraAir.REACH, true, false), 0.0)


func test_it_is_hit_only_by_whoever_aims_ahead_of_it() -> void:
	var at := Vector3(0, 60, -120)
	var v := Vector3(46, 0, 0)
	var me := Vector3.ZERO
	var at_it := (at - me).normalized()
	var ahead := (at + v * (at.length() / 700.0) - me).normalized()
	assert_false(EraAir.tells(me, at_it, 700.0, at, v), "aimed at it")
	assert_true(EraAir.tells(me, ahead, 700.0, at, v), "aimed where it will be")


func test_it_comes_goes_and_can_be_brought_down() -> void:
	await _begun()
	era.stage.put("air")
	era.story._sky("air")
	await physics_frames(2)
	era.put_player(era.stage.settled(era.place.spot(Vector2(-198, -98))), 0.0)
	var a := era.story.air
	a.hunt({"every": 5.0, "first": 0.1, "down": 2})
	var low := INF
	for i in 60 * 34:
		await get_tree().process_frame
		if a.body.visible:
			low = minf(low, a.body.global_position.y - era.place.land.height(a.body.global_position.x, a.body.global_position.z))
	assert_true(a.passes >= 1, "it came")
	assert_true(low > 12.0, "and never through the land (%.1f m)" % low)
	if not a.flying():
		a.come()
	a.take_round()
	assert_true(a.flying())
	a.take_round()
	assert_false(a.flying(), "two rounds, as this step says")
	await _shut()
