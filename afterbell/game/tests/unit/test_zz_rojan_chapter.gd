extends TestCase
## Chapter 2 on the Rojan map: the opening and closing films over the real
## land, skipping them, the choice about the two captured fighters with both
## outcomes, and what the choice brings later.

const ROAD := QuestsRojan.ROAD
var rj: Rojan


func before_each() -> void:
	Campaign.new_campaign()
	RojanSave.remove()
	RojanSave.on = false
	RojanSave.resume = false
	RojanFilm.on = false


func after_each() -> void:
	if is_instance_valid(rj):
		rj.queue_free()
	rj = null
	RojanSave.on = false
	RojanSave.resume = false
	RojanFilm.on = false
	Settings.set_value("ui/reduced_motion", false, false)
	RojanSave.remove()
	get_tree().paused = false
	await frames(3)


func _load(saving := false, resume := false) -> void:
	RojanSave.on = saving
	RojanSave.resume = resume
	rj = (load(Rojan.SCENE_PATH) as PackedScene).instantiate()
	add_child(rj)
	await physics_frames(8)


## The elder's last words with choice `option`, from the end of the mission.
func _finish(option: int) -> void:
	rj.mission.quests.states[ROAD] = {"step": 2, "count": 0, "done": false}
	rj.mission.talk("elder")
	var box := rj.hud.dialogue
	for i in 200:
		if not box.is_open():
			break
		box._cooldown = 0.0
		if box.has_choices():
			box.pick(option)
		else:
			box.advance()
		await frames(1)
	await frames(4)


# --- the shots --------------------------------------------------------------

func test_every_shot_stands_clear_of_the_land_and_says_something() -> void:
	var t := RojanTerrain.new()
	for shots: Array in [RojanChapter.OPENING, RojanChapter.closing("spare"), RojanChapter.closing("hand_over"), RojanChapter.closing("")]:
		var total := 0.0
		for s: Dictionary in shots:
			total += float(s.time)
			if s.has("card"):
				continue
			assert_true(str(s.say) != "", "a line under the shot")
			var a := Vector3(s.from.x, t.height(s.from.x, s.from.z) + s.from.y, s.from.z)
			var b := Vector3(s.to.x, t.height(s.to.x, s.to.z) + s.to.y, s.to.z)
			for k in 11:
				var p := a.lerp(b, k / 10.0)
				assert_true(p.y > t.height(p.x, p.z) + 1.4, "the camera is above the ground at %s" % p)
			var look := Vector3(s.look.x, t.height(s.look.x, s.look.z) + s.look.y, s.look.z)
			for k in range(1, 10):
				var p := b.lerp(look, k / 10.0)
				assert_true(p.y > t.height(p.x, p.z), "nothing of the land stands before %s" % s.look)
			for w: Vector2 in s.get("drive", []):
				assert_true(t.inside(w), "the truck stays on the map")
		assert_true(total < 30.0, "short: %.0f s" % total)


func test_the_way_of_the_truck() -> void:
	var way := [Vector2.ZERO, Vector2(10, 0), Vector2(10, 10)]
	assert_eq(RojanFilm.along(way, 4.0), Vector2(4, 0))
	assert_eq(RojanFilm.along(way, 15.0), Vector2(10, 5))
	assert_eq(RojanFilm.along(way, 99.0), Vector2(10, 10), "it stops at the end")
	assert_eq(RojanFilm.along(way, -3.0), Vector2.ZERO)


# --- on the map -------------------------------------------------------------

func test_the_opening_plays_once_and_gives_the_game_back() -> void:
	RojanFilm.on = true
	await _load()
	var f := rj.film
	assert_true(f.playing and not rj.hud.visible and not rj.player.input_enabled, "the film has the screen")
	var stood := rj.player.global_position
	var tall := 0.0
	for i in 3000:
		if not f.playing:
			break
		await frames(1)
		if f._line_plate.visible and f._line_plate.modulate.a > 0.0:
			tall = maxf(tall, f._line_plate.size.y)
	assert_between(tall, 30.0, 170.0, "the words never cover the picture")
	assert_false(f.playing, "it ends by itself")
	assert_eq(f.shown.size(), RojanChapter.OPENING.size(), "every line was shown")
	assert_true(rj.hud.visible and rj.player.input_enabled and rj.player.is_physics_processing(), "the player has the game")
	assert_true(rj.rig.camera.current, "seen from behind the player again")
	assert_false(rj.mission.talking)
	await physics_frames(30)
	assert_true(rj.player.global_position.distance_to(stood) < 1.0, "nobody fell through the land meanwhile")


func test_the_opening_can_be_skipped() -> void:
	RojanFilm.on = true
	await _load()
	await frames(20)
	Events.pause_requested.emit()     # the pause key, or Back on a phone
	for i in 60:
		if not rj.film.playing:
			break
		await frames(1)
	assert_false(rj.film.playing, "skipped")
	assert_true(rj.pause_menu == null, "and no menu opened")
	assert_true(rj.hud.visible and rj.player.input_enabled)
	await physics_frames(20)
	assert_true(rj.player.global_position.y > rj.terrain.height(rj.player.global_position.x, rj.player.global_position.z) - 0.3)


func test_no_film_without_the_title_nor_on_a_saved_game() -> void:
	await _load(true)
	assert_false(rj.film.playing, "tests and tools go straight to the map")
	rj.saver.save()
	rj.queue_free()
	rj = null
	await frames(4)
	RojanFilm.on = true
	await _load(true, true)
	assert_false(rj.film.playing, "a saved game goes on where it was")


func test_letting_them_go_and_what_comes_of_it() -> void:
	await _load(true)
	await _finish(0)
	assert_eq(rj.mission.quests.outcome(ROAD), RojanChapter.SPARE)
	assert_eq(rj.commander.rep.of("honor"), Reputation.START.honor + 3 + 6, "mercy is honor")
	assert_eq(rj.commander.rep.of("bravery"), Reputation.START.bravery + 6 - 2, "and some call it weak")
	var words := "\n".join(rj.commander.debrief.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text))
	assert_true(words.contains("+6  You let the two captured fighters go home"), "the debrief gives the reason")
	rj.commander.debrief.close()
	await frames(2)
	assert_eq(rj.mission.lines_for("elder"), QuestsRojan.lines(ROAD, "done_elder_spare"))
	assert_true(rj.mission.told_posts().is_empty(), "no word of the fort before it is asked for")
	# one of them pays it back, also after a load
	rj.mission.quests.states[QuestsRojan.MEDICINE] = {"step": 3, "count": 0, "done": true}
	rj.saver.save()
	rj.queue_free()
	rj = null
	await frames(4)
	await _load(true, true)
	assert_eq(rj.mission.quests.outcome(ROAD), RojanChapter.SPARE, "kept in the save")
	assert_false(rj.mission.told_lines().is_empty(), "the commander has word from him")
	assert_true(rj.mission.act("start", QuestsRojan.FORT))
	assert_eq(rj.minimap.told.size(), 2, "both marksmen are marked")
	rj._toggle_pause()
	rj.pause_menu.open_map()
	await frames(3)
	assert_eq((rj.find_children("*", "RojanMap", true, false)[0] as RojanMap).told.size(), 2, "on the whole map too")
	rj._toggle_pause()


func test_handing_them_over_brings_no_informant() -> void:
	await _load()
	await _finish(1)
	assert_eq(rj.mission.quests.outcome(ROAD), RojanChapter.HAND_OVER)
	assert_eq(rj.commander.rep.of("loyalty"), Reputation.START.loyalty + 4, "your own feel safe")
	assert_eq(rj.commander.rep.of("honor"), Reputation.START.honor + 3 - 1)
	rj.commander.debrief.close()
	await frames(2)
	assert_eq(rj.mission.lines_for("commander"), QuestsRojan.lines(ROAD, "done_commander_hand_over"))
	rj.mission.quests.states[QuestsRojan.MEDICINE] = {"step": 3, "count": 0, "done": true}
	assert_true(rj.mission.act("start", QuestsRojan.FORT))
	assert_true(rj.minimap.told.is_empty() and rj.mission.told_lines().is_empty(), "nobody sends word")


func test_the_closing_film_comes_before_the_debrief() -> void:
	RojanFilm.on = false
	await _load()
	RojanFilm.on = true
	Settings.set_value("ui/reduced_motion", true, false)
	await _finish(0)
	assert_true(rj.film.playing and rj.commander.debrief == null, "the film first")
	for i in 700:
		if rj.film._truck:
			break
		await frames(1)
	assert_true(rj.film._truck != null, "a truck on the open road")
	if rj.film._truck:
		var at := rj.film._truck.global_position
		var waited := 0      # it rolls once the picture shows, when the ground there is built
		while rj.film._black.modulate.a >= 1.0 and waited < 600:
			waited += 1
			await frames(1)
		assert_true(waited < 200, "the picture comes soon (%d frames)" % waited)
		await frames(120)
		assert_true(is_instance_valid(rj.film._truck) and rj.film._truck.global_position.distance_to(at) > 5.0, "and it drives")
		var p := rj.film._truck.global_position
		assert_near(p.y, rj.terrain.height(p.x, p.z) + 0.42, 0.6, "on the ground")
	rj.film.skip()
	for i in 90:
		if rj.commander.debrief:
			break
		await frames(1)
	assert_true(rj.commander.debrief != null and get_tree().paused, "then the debrief")
	assert_true(rj.film._truck == null, "nothing of the film is left")
	rj.commander.debrief.close()


func test_an_old_finished_mission_has_no_choice() -> void:
	await _load()
	rj.mission.from_dict({ROAD: {"step": 3, "count": 0, "done": true}})
	assert_eq(rj.mission.quests.outcome(ROAD), "")
	assert_eq(rj.mission.lines_for("elder"), QuestsRojan.lines(ROAD, "done_elder"))
	assert_true(rj.mission.told_lines().is_empty())
	assert_eq(RojanChapter.closing("").size(), 3, "and the film still has its words")
