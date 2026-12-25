extends TestCase
## Rojan as a game (slice stage 4): people to talk to, the mission from the
## elder's request to the reward, failing and trying again, the map marker,
## and Rojan's own save, whole, partial and hostile.

const ROAD := QuestsRojan.ROAD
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
	DirAccess.remove_absolute(ProjectSettings.globalize_path(RojanSave.path + ".refused"))
	await frames(3)


func _load(saving := false, resume := false) -> void:
	RojanSave.on = saving
	RojanSave.resume = resume
	rj = (load(Rojan.SCENE_PATH) as PackedScene).instantiate()
	add_child(rj)
	await physics_frames(8)


func _close() -> void:
	rj.queue_free()
	rj = null
	await frames(4)


## Walks up to `id` and talks, taking the choice `option` when there is one.
func _talk(id: String, option := 0) -> void:
	var p: RojanPerson = rj.mission.people[id]
	var to := Vector3(sin(p._home_yaw), 0, cos(p._home_yaw)) * 1.3
	rj.chunks.build_all_now(p.global_position)
	rj.player.teleport_to(rj.terrain.ground(Vector2(p.position.x + to.x, p.position.z + to.z)) + Vector3.UP * 0.1)
	rj.player.facing = -to.normalized()
	rj.rig.snap()
	await physics_frames(40)   # people wake when the camera is near
	assert_eq(rj.player.interaction.current, p.talk, "the action button offers to talk to the %s" % id)
	rj.player.interaction.interact()
	await _read(option)


## Reads the open conversation to its end.
func _read(option := 0) -> void:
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
	assert_false(box.is_open(), "the conversation ends")
	await frames(2)


## A mission done ends in a debrief (alone): read, and the world goes on.
func _debrief() -> void:
	await frames(2)
	assert_true(rj.commander.debrief != null and get_tree().paused, "a debrief, and the world waits")
	if rj.commander.debrief:
		rj.commander.debrief.close()
	await frames(2)
	assert_false(get_tree().paused, "read: the world goes on")


func _clear(place: String, but := 0) -> void:
	var left := rj.forces.alive("militia", place)
	for s in rj.forces.soldiers.duplicate():
		if is_instance_valid(s) and s.is_alive() and s.place == place and left > but:
			s.take_hit(Hit.make(999.0, Hit.Kind.LIGHT, rj.player, Vector3.FORWARD))
			left -= 1
	await frames(2)


# --- the rules -------------------------------------------------------------

func test_the_mission_is_rojans_not_the_storys() -> void:
	assert_false(QuestDB.quest(ROAD).is_empty(), "found by its id")
	assert_false(QuestDB.all_ids().has(ROAD), "and in no story list")
	for id in QuestsRojan.ORDER:
		var steps: Array = QuestDB.quest(id).steps
		for s: Dictionary in steps:
			assert_true(RojanMission.PEOPLE.has(s.target) or RojanTerrain.PLACES.has(s.target) or RojanMission.THINGS.has(s.target)
				or RojanMission.SPOTS.has(s.target), "%s exists" % s.target)
		for who: String in QuestsRojan.SAYS[id]:
			assert_eq((QuestsRojan.SAYS[id][who] as Array).size(), steps.size(), "%s has a word at every step of %s" % [who, id])
			for kind: String in QuestsRojan.SAYS[id][who]:
				assert_false(QuestsRojan.lines(id, kind).is_empty(), "%s %s is written" % [id, kind])
		assert_true(RojanMission.TRIES.has(id) and RojanMission.TITLES.has(id))
		for kind: String in QuestsRojan.LINES[id]:
			for l: Variant in _flat(QuestsRojan.lines(id, kind)):
				assert_true(str(l).length() <= 170, "a line fits the box: %s" % l)


## Every text in `lines`, those behind a choice too.
func _flat(lines: Array) -> Array:
	var out := []
	for l: Variant in lines:
		if l is Dictionary:
			out.append(l.text)
			for c: Dictionary in l.get("choices", []):
				out.append(c.text)
				out.append_array(_flat(c.get("then", [])))
		else:
			out.append(l[1])
	return out


func test_a_save_is_read_back_and_a_bad_one_refused() -> void:
	var good := {"version": 1, "hour": 9.5, "day": 3, "at": [10.0, 200.0, 20.0], "yaw": 1.0, "health": 0.5, "ammo": 3,
		"car": [1.0, 200.0, 2.0, 0.5], "fallen": ["militia_outpost:1"],
		"hunt": {"carried": {"hare": 1}, "delivered": {}, "taken": [4]}, "mission": {ROAD: {"step": 1, "count": 0, "done": false}}}
	assert_eq(RojanSave.parse(JSON.parse_string(JSON.stringify(good))).get("day"), 3, "a good save passes")
	var bad := {"version": 2, "hour": -1, "day": "x", "at": [1e9, 0, 0], "yaw": null, "health": 7, "ammo": -4,
		"car": [1, 2, 3], "fallen": ["nowhere:1"], "hunt": {"carried": {"dragon": 1}, "delivered": {}, "taken": []},
		"mission": {"q_lost_flock": {"step": 0, "count": 0, "done": false}}}
	for k: String in bad:
		var d := good.duplicate(true)
		d[k] = bad[k]
		assert_true(RojanSave.parse(d).is_empty(), "a bad %s is refused" % k)
		d.erase(k)
		assert_true(RojanSave.parse(d).is_empty(), "a missing %s is refused" % k)
	var more: Array = [["health", NAN], ["hour", INF], ["fallen", [5]], ["at", {"x": 1}], ["mission", {ROAD: {"step": 9, "count": 0, "done": false}}],
		["mission", {ROAD: 4}], ["hunt", {"carried": {"hare": 1e12}, "delivered": {}, "taken": []}], ["hunt", {"carried": {}, "delivered": {}, "taken": ["a"]}]]
	for m: Array in more:
		var d := good.duplicate(true)
		d[m[0]] = m[1]
		assert_true(RojanSave.parse(d).is_empty(), "%s = %s is refused" % m)
	for junk: Variant in [null, 4, "text", [], {}]:
		assert_true(RojanSave.parse(junk).is_empty(), "junk is refused")


func test_the_marker_and_distance_read_well() -> void:
	assert_eq(Rojan.distance_text(1432.0), "1.4\u00a0km", "kept on one line")
	assert_eq(Rojan.distance_text(238.0), "240\u00a0m")


# --- played ------------------------------------------------------------------

func test_the_mission_from_request_to_reward_with_a_save_half_way() -> void:
	await _load(true)
	var m := rj.mission
	assert_eq(rj.minimap.marker, RojanMission.person_at("elder"), "the map points at the elder")
	await _talk("elder", 1)
	assert_false(m.quests.is_started(ROAD), "saying no leaves it be")
	assert_true(rj.player.input_enabled, "and hands the player back")
	await _talk("elder", 0)
	assert_true(m.quests.is_active(ROAD), "saying yes starts it")
	assert_eq(rj.minimap.marker, RojanMission.person_at("commander"), "now the commander")
	await _talk("commander")
	assert_true(m.attacking(), "sent to the outpost")
	assert_true(rj.car.global_position.distance_to(rj.player.global_position) < 40.0, "the car was brought")
	await _clear("militia_outpost", 2)
	rj.wildlife.carried["hare"] = 2
	rj.wildlife.hand_in()
	rj.player.stats.health = 40.0
	var stood := rj.player.global_position
	assert_true(rj.saver.save(), "saved half way")
	var story := Campaign.quests.to_dict()
	await _close()

	await _load(true, true)
	m = rj.mission
	assert_true(m.attacking(), "loaded: still the attack")
	assert_eq(rj.forces.alive("militia", "militia_outpost"), 2, "the fallen stay fallen")
	assert_eq(rj.wildlife.delivered_count(), 2, "the lodge kept its count")
	assert_near(rj.player.stats.health, 40.0, 1.5, "as hurt as before")
	assert_true(rj.player.global_position.distance_to(stood) < 1.5, "in the same place")
	assert_true(rj.hud.objective_label.text.contains("2 left"), "the card counts them")
	await _clear("militia_outpost")
	assert_eq(rj.minimap.marker, RojanMission.person_at("elder"), "back to the elder")
	await _talk("elder")
	assert_true(m.quests.is_done(ROAD), "done")
	await _debrief()
	assert_near(rj.player.combat.armor, Campaign.stat("armor") + RojanMission.VEST_ARMOR, 0.001, "the vest is worn")
	assert_eq(rj.minimap.marker, m.where("nurse"), "the map now points at who asks next")
	assert_eq(Campaign.quests.to_dict(), story, "the story's quests are untouched")
	await _close()

	await _load(true, true)
	assert_true(rj.mission.quests.is_done(ROAD), "still done after another load")
	assert_near(rj.player.combat.armor, Campaign.stat("armor") + RojanMission.VEST_ARMOR, 0.001, "and still worn")


## Mission two, without a shot: past the ridge on foot, up to the hamlet.
func test_the_medicine_reaches_the_hamlet() -> void:
	await _load(true)
	var m := rj.mission
	var q := QuestsRojan.MEDICINE
	assert_false(m.quests.can_start(q), "not before the road is open")
	assert_false((m.things.medicine as Node3D).visible, "nor is there a box to take")
	m.quests.fail(ROAD)
	m.quests.states[ROAD].erase("failed")
	m.changed.emit()
	assert_true(m.objective().contains("nurse in the Old Village"), m.objective())
	await _talk("nurse")
	assert_true(m.quests.is_active(q), "taken on")
	var box: Node3D = m.things.medicine
	assert_true(box.visible, "the box waits")
	var at: Vector2 = RojanMission.THINGS.medicine.at
	assert_eq(rj.minimap.marker, at)
	# low by the car nobody up there sees; standing, somebody would from there
	var ridge: Vector2 = RojanTerrain.PLACES.sniper_ridge.at
	for s in rj.forces.soldiers:
		if s.place == "sniper_ridge":
			var d := Vector2(s.global_position.x, s.global_position.z).distance_to(at)
			assert_true(d > s.sight_range() * RojanSoldier.LOW_SIGHT, "%s cannot see a crouching player by the car" % s.role)
	assert_true(at.distance_to(ridge) < 361.0, "though it is under their eyes")
	rj.chunks.build_all_now(box.position)
	rj.player.teleport_to(box.position + Vector3(-1.2, 0.2, 0.0))
	rj.player.facing = Vector3(1, 0, 0)
	rj.player.set_crouch(true)
	rj.rig.snap()
	await physics_frames(20)
	assert_true(m.attack_lost(), "falling here is the attempt failing")
	assert_eq(rj.player.interaction.current, box.get_node("Take"), "the action button takes it")
	rj.player.interaction.interact()
	assert_false(box.visible, "taken")
	assert_eq(rj.forces.alive("militia", "sniper_ridge"), 3, "and nobody had to be fought")
	assert_false(m.attack_lost(), "with the box in hand a fall loses nothing")
	assert_eq(rj.minimap.marker, m.where("carer"))
	assert_true(rj.saver.save())
	var kept := RojanSave.read()
	assert_eq(int(kept.mission[q].step), 1, "the save knows")
	await _talk("carer")
	await _talk("nurse")
	assert_true(m.quests.is_done(q), "done")
	await _debrief()
	assert_true(rj.recover.after < RojanRecover.AFTER and rj.recover.rate > RojanRecover.RATE, "the field kit works")


## Mission three: look, clear the fort, find them, and they get home.
func test_the_people_in_the_fort_come_home() -> void:
	await _load()
	var m := rj.mission
	for id: String in [ROAD, QuestsRojan.MEDICINE]:
		m.quests.states[id] = {"step": 3, "count": 0, "done": true}
	m.changed.emit()
	var q := QuestsRojan.FORT
	await _talk("commander")
	assert_eq(str(m.step().get("type")), "reach", "first look")
	var spot: Vector2 = RojanMission.SPOTS.lookout.at
	rj.chunks.build_all_now(rj.terrain.ground(spot))
	rj.player.teleport_to(rj.terrain.ground(spot) + Vector3.UP * 0.2)
	rj.rig.snap()
	await get_tree().create_timer(0.8).timeout
	assert_true(m.attacking(), "seen: now the fort")
	assert_true(m.attack_lost(), "a fall here is the attack failing")
	await _clear("militia_stronghold", 1)
	assert_true(rj.hud.objective_label.text.contains("1 left"), "the card counts them")
	m.wake_at()
	await _read(0)
	assert_eq(rj.forces.alive("militia", "militia_stronghold"), 11, "failed: the fort is held again")
	await _clear("militia_stronghold")
	assert_eq(str(m.step().target), "teacher")
	assert_true(rj.settlements.fort.position.distance_to((m.people.teacher as RojanPerson).position) < RojanSettlements.FORT_HALF, "inside the walls")
	await _talk("teacher")
	assert_true(m.freed(), "free")
	assert_true(m.where("teacher").distance_to(RojanTerrain.PLACES.militia_stronghold.at) < 40.0, "nobody vanishes before your eyes")
	await _talk("commander")
	assert_true(m.done(), "all three are done")
	await _debrief()
	assert_near(rj.player.firearm.steady, RojanMission.SLING_STEADY, 0.001, "the sling is worn")
	await get_tree().create_timer(1.6).timeout
	assert_true(m.where("teacher").distance_to(RojanTerrain.PLACES.old_village.at) < 20.0, "the teacher is home")
	assert_eq(rj.minimap.marker, rj.hosts.target(Vector2(rj.player.global_position.x, rj.player.global_position.z)), "the map now points at the nearest hamlet not yet met")
	await _talk("teacher")


func test_a_fort_cleared_early_counts() -> void:
	await _load()
	var m := rj.mission
	for id: String in [ROAD, QuestsRojan.MEDICINE]:
		m.quests.states[id] = {"step": 3, "count": 0, "done": true}
	await _clear("militia_stronghold")
	assert_true(m.act("start", QuestsRojan.FORT))
	assert_true(m.act("reach", "lookout"))
	assert_eq(str(m.step().target), "teacher", "straight on to the teacher")
	assert_false(m.act("talk", "nurse"), "and nothing else counts")


func test_a_failed_attack_can_be_tried_again() -> void:
	await _load()
	var m := rj.mission
	m.quests.start(ROAD)
	m.quests.notify("talk", "commander")
	await _clear("militia_outpost", 1)
	var g := rj.terrain.ground(Vector2(720, -180))
	rj.chunks.build_all_now(g)
	rj.player.teleport_to(g + Vector3.UP * 0.2)
	await physics_frames(3)
	assert_true(m.attack_lost(), "falling here is the attack failing")
	rj.player.stats.damage(999.0, true)
	rj.player.combat.downed.emit()
	await get_tree().create_timer(2.6, true, false, true).timeout
	assert_true(rj.hud.dialogue.is_open(), "asked what next")
	assert_eq(rj.forces.alive("militia", "militia_outpost"), 6, "the outpost is held again")
	await _read(0)
	await physics_frames(4)
	assert_true(Vector2(rj.player.global_position.x, rj.player.global_position.z).distance_to((RojanMission.TRIES[ROAD].rally as Vector2)) < 5.0, "up at the bend")
	assert_true(rj.player.is_alive() and rj.player.input_enabled, "alive, and free to move")
	assert_true(m.attacking(), "the mission goes on")
	await _clear("militia_outpost")
	assert_false(m.attacking(), "and can still be won")


func test_an_outpost_cleared_early_counts() -> void:
	await _load()
	await _clear("militia_outpost")
	rj.mission.quests.start(ROAD)
	await _talk("commander")
	assert_eq(str(rj.mission.quests.current_step(ROAD).target), "elder", "straight on to telling the elder")


func test_a_refused_save_starts_fresh_and_is_kept_aside() -> void:
	var f := FileAccess.open(RojanSave.path, FileAccess.WRITE)
	f.store_string("{\"version\": 1, \"at\": \"everywhere\"}")
	f.close()
	await _load(true, true)
	assert_false(rj.mission.quests.is_started(ROAD), "a fresh map")
	assert_eq(rj.forces.alive("militia"), rj.forces.soldiers.filter(func(s: RojanSoldier) -> bool: return s.side == "militia").size(), "everyone at their post")
	assert_true(FileAccess.file_exists(RojanSave.path + ".refused"), "the file is kept aside")


func test_no_save_while_down_and_none_unasked() -> void:
	await _load()
	assert_eq(rj.saver, null, "a visit that does not save has no saver")
	await _close()
	await _load(true)
	var n := rj.saver.saves
	rj._down = true
	assert_false(rj.saver.save(), "not while down")
	assert_eq(rj.saver.saves, n)
	rj._down = false
	var day := int(Campaign.world.day)
	Campaign.world.day = day + 40
	await _close()
	assert_eq(int(Campaign.world.day), day, "the story gets its own clock back")


func test_people_stand_clear_and_on_the_ground() -> void:
	await _load()
	for id: String in rj.mission.people:
		var p: RojanPerson = rj.mission.people[id]
		await _room(p.position, p, id)
		if RojanMission.PEOPLE[id].has("home"):
			await _room(rj.terrain.ground(RojanMission._at(RojanMission.PEOPLE[id].home)), p, id + " at home")


func _room(at: Vector3, p: RojanPerson, id: String) -> void:
	var g := Vector2(at.x, at.z)
	assert_near(at.y, rj.terrain.height(g.x, g.y), 0.05, "%s stands on the ground" % id)
	rj.chunks.build_all_now(at)
	await physics_frames(3)
	var q := PhysicsShapeQueryParameters3D.new()
	var sh := SphereShape3D.new()
	sh.radius = 0.5
	q.shape = sh
	q.transform.origin = at + Vector3.UP * 1.0
	q.collision_mask = 1
	var ex: Array[RID] = []
	for b in p.find_children("*", "StaticBody3D", true, false):
		ex.append((b as StaticBody3D).get_rid())
	q.exclude = ex
	assert_true(p.get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty(), "%s has room round them" % id)
	for hs in rj.settlements.buildings:
		assert_true(Vector2(hs.position.x, hs.position.z).distance_to(g) > 3.0, "%s is not in a house" % id)


## The ground is solid only round the player: a car left behind must wait
## where it stands, not fall out of the world and spoil the next save.
func test_a_car_left_behind_stays_on_the_ground() -> void:
	await _load(true)
	rj.player.teleport_to(rj.terrain.ground(RojanTerrain.PLACES.militia_outpost.at))
	rj.rig.snap()
	var c := rj.car.global_position
	await physics_frames(150)
	assert_false(rj.chunks.is_solid(c.x, c.z), "the car is off the solid ground")
	assert_near(rj.car.global_position.y, c.y, 1.0, "the car waits where it was left")
	assert_false(RojanSave.parse(RojanSave.capture(rj)).is_empty(), "and the save is good")
	rj.car.freeze = true
	rj.car.global_position.y = -500.0
	assert_false(RojanSave.parse(RojanSave.capture(rj)).is_empty(), "even from under the ground")
	rj.player.teleport_to(rj.terrain.ground(Vector2(c.x + 5.0, c.z)))
	rj.car.global_position = c + Vector3.UP * 0.2
	await physics_frames(120)
	assert_false(rj.car.freeze, "back beside it, it can drive")
	assert_near(rj.car.global_position.y, c.y, 1.0, "and stands on the ground")


func test_only_the_words_show_while_people_talk() -> void:
	await _load()
	var hud := rj.hud
	assert_true(hud.btn_shoot.visible and hud.vitals.visible)
	rj.mission.say([{"who": "Village elder", "text": "Welcome."}])
	await frames(2)
	assert_true(hud.dialogue.is_open())
	hud._layout()   # a fight nearby or a turned phone lays the HUD out again
	assert_false(hud.btn_shoot.visible or hud.toast_label.visible or hud.vitals.visible, "nothing over the words")
	await _read()
	await frames(2)
	assert_true(hud.btn_shoot.visible and hud.vitals.visible, "and it all comes back")


func test_the_elder_is_old_and_points_the_right_way() -> void:
	var e: Dictionary = RojanMission.PEOPLE.elder
	assert_eq(FieldClothes.HEADS[e.outfit][int(e.look)], "elder", "an old face")
	var way: Vector2 = RojanTerrain.PLACES.valley_checkpoint.at - RojanTerrain.PLACES.old_village.at
	assert_true(way.x > 300.0 and way.y > 300.0, "the checkpoint lies south-east")
	for kind: String in ["offer", "remind"]:
		assert_true(str(QuestsRojan.lines(QuestsRojan.ROAD, kind)).contains("south-east"), "%s says so" % kind)
