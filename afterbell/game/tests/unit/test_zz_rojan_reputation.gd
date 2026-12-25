extends TestCase
## The commander's reputation: five values moved only by deeds, every move
## with its reason, the debrief and profile that tell them, and the save.

var rj: Rojan


func before_each() -> void:
	Campaign.new_campaign()
	RojanSave.remove()
	RojanSave.on = false
	RojanSave.resume = false


func after_each() -> void:
	if is_instance_valid(rj):
		rj.queue_free()
	rj = null
	RojanSave.on = false
	RojanSave.resume = false
	RojanSave.remove()
	await frames(3)
	get_tree().paused = false


func _load(saving := false, resume := false) -> void:
	RojanSave.on = saving
	RojanSave.resume = resume
	rj = (load(Rojan.SCENE_PATH) as PackedScene).instantiate()
	add_child(rj)
	await physics_frames(6)


# --- the rules -------------------------------------------------------------

func test_a_deed_moves_its_values_and_says_why() -> void:
	var r := Reputation.new()
	var told := r.deed("road", 3)
	assert_eq(told.size(), 3, "three values")
	assert_eq(r.of("trust"), Reputation.START.trust + 8)
	assert_eq(r.of("honor"), Reputation.START.honor, "and no other")
	for e in told:
		assert_eq(e.why, "You opened the road to the Old Village")
		assert_eq(e.day, 3)
	assert_eq(r.unshown().size(), 3, "waiting for a debrief")
	assert_eq(r.before("trust", r.unshown()), Reputation.START.trust, "as it was")
	r.shown()
	assert_true(r.unshown().is_empty(), "told once")
	assert_true(r.deed("no such deed", 1).is_empty(), "an unknown deed does nothing")


func test_every_deed_is_complete() -> void:
	for id: String in Reputation.DEEDS:
		var d: Dictionary = Reputation.DEEDS[id]
		assert_true(str(d.why).length() in range(10, Reputation.WHY_LENGTH - 30), "%s has a reason that fits" % id)
		for v: String in d.moves:
			assert_true(v in Reputation.VALUES and int(d.moves[v]) != 0, "%s moves %s" % [id, v])
	for v in Reputation.VALUES:
		assert_true(Reputation.NAMES.has(v) and Reputation.MEANING.has(v) and Reputation.START.has(v))


func test_values_stay_in_range_and_only_real_moves_are_told() -> void:
	var r := Reputation.new()
	for i in 40:
		r.deed("road", i)
	assert_eq(r.of("trust"), Reputation.MOST, "never above the top")
	assert_true(r.deed("lodge", 50).is_empty(), "nothing moved, nothing told")
	for i in 60:
		r.deed("homes", i, "a place")
	assert_eq(r.of("trust"), 0, "never below nothing")
	assert_true(r.log.size() <= Reputation.KEPT and r.unshown().size() <= r.log.size(), "the list stays short")


func test_opinions_follow_honor_and_trust() -> void:
	for want: Array in [[0, "Hostile"], [24, "Hostile"], [25, "Wary"], [48, "Neutral"], [60, "Friendly"], [100, "Allied"]]:
		assert_eq(Reputation.opinion_at(want[0]), want[1], "at %d" % want[0])


func test_a_saved_reputation_is_checked() -> void:
	var r := Reputation.new()
	r.deed("medicine", 2)
	var raw: Variant = JSON.parse_string(JSON.stringify(r.to_dict()))
	var clean: Variant = Reputation.parse(raw)
	assert_true(clean != null, "a good one passes")
	var again := Reputation.new()
	again.from_dict(clean)
	assert_eq(again.to_dict(), r.to_dict(), "and comes back whole")
	assert_true(Reputation.parse({}) != null, "a save from before has the start")
	var bad: Array = [null, 4, [], {"values": {}}, {"values": {"trust": 5}, "log": [], "fresh": 0}]
	for k: Array in [["fresh", -1], ["fresh", 1e9], ["fresh", NAN], ["log", "x"], ["log", [4]], ["values", {"bravery": 101, "honor": 1, "loyalty": 1, "leadership": 1, "trust": 1}],
			["log", [{"value": "gold", "by": 1, "why": "x", "day": 1}]], ["log", [{"value": "trust", "by": 1.5, "why": "x", "day": 1}]],
			["log", [{"value": "trust", "by": 1, "why": "x".repeat(500), "day": 1}]]]:
		var d: Dictionary = (raw as Dictionary).duplicate(true)
		d[k[0]] = k[1]
		bad.append(d)
	for b: Variant in bad:
		assert_true(Reputation.parse(b) == null, "refused: %s" % str(b).left(80))


# --- on the map ------------------------------------------------------------

func test_a_mission_done_is_debriefed_and_saved() -> void:
	await _load(true)
	var c := rj.commander
	rj.mission.quests.states[QuestsRojan.ROAD] = {"step": 2, "count": 0, "done": false}
	assert_true(rj.mission.act("talk", "elder"))
	await frames(2)
	assert_eq(c.rep.of("trust"), Reputation.START.trust + 8, "the road is open")
	assert_eq(c.rep.of("honor"), Reputation.START.honor + 3, "a promise kept")
	var d := c.debrief
	assert_true(d != null and get_tree().paused, "a debrief, and the world waits")
	assert_eq(d.rows.get_child_count(), 4, "each value that moved")
	var words := "\n".join(d.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text))
	for w: String in ["The Road to the Village", "People's trust", "+8  You opened the road to the Old Village", "+3  You did what you promised the elder"]:
		assert_true(words.contains(w), "says: %s" % w)
	d.go_on.pressed.emit()
	await frames(2)
	assert_false(get_tree().paused, "the world goes on")
	assert_true(c.rep.unshown().is_empty(), "told")
	c.show_debrief("Again")
	assert_true(c.debrief == null, "nothing new, no debrief")
	var kept := c.rep.to_dict()
	rj.queue_free()
	rj = null
	await frames(4)
	await _load(true, true)
	assert_eq(rj.commander.rep.to_dict(), kept, "remembered after a load")


func test_leaving_with_a_debrief_open_does_not_stop_the_next_screen() -> void:
	await _load()
	rj.commander.deed("fort")
	rj.commander.show_debrief("x")
	assert_true(get_tree().paused)
	rj.queue_free()
	rj = null
	await frames(3)
	assert_false(get_tree().paused, "not stuck")


func test_a_shot_among_homes_is_minded_once_a_day() -> void:
	await _load()
	var c := rj.commander
	rj.player.teleport_to(rj.terrain.place_point("spring_hamlet"))
	rj.player.firearm.fired.emit(null, 0.0)
	rj.player.firearm.fired.emit(null, 0.0)
	assert_eq(c.rep.of("trust"), Reputation.START.trust - 3, "once")
	Campaign.world.day += 1
	rj.player.firearm.fired.emit(null, 0.0)
	assert_eq(c.rep.of("trust"), Reputation.START.trust - 6, "and again another day")
	rj.player.teleport_to(rj.terrain.place_point("hunting_lodge"))
	rj.player.firearm.fired.emit(null, 0.0)
	assert_eq(c.rep.of("trust"), Reputation.START.trust - 6, "nobody minds in the hunting grounds")
	var s: RojanSoldier = rj.forces.soldiers.filter(func(o: RojanSoldier) -> bool: return o.side == "militia")[0]
	Campaign.world.day += 1
	rj.player.teleport_to(rj.terrain.place_point("spring_hamlet"))
	s.global_position = rj.player.global_position + Vector3(60, 0, 0)
	rj.player.firearm.fired.emit(null, 0.0)
	assert_eq(c.rep.of("trust"), Reputation.START.trust - 6, "nor when there is someone to fight")


func test_the_profile_page_tells_the_truth_at_any_size() -> void:
	await _load()
	rj.commander.deed("medicine")
	rj._toggle_pause()
	rj.pause_menu.open_profile()
	await frames(3)
	var p := rj.pause_menu.profile
	var words := "\n".join(p.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text))
	for v in Reputation.VALUES:
		assert_true(words.contains(Reputation.NAMES[v]), "%s is there" % v)
	assert_true(words.contains("You brought the medicine in time"), "and why it moved")
	for shape: Vector2 in [Vector2(1200, 640), Vector2(640, 1200)]:
		p.set_anchors_preset(Control.PRESET_TOP_LEFT)
		p.size = shape
		await frames(2)
		assert_true(p.get_combined_minimum_size().x <= shape.x, "fits %s" % shape)
	rj._toggle_pause()
