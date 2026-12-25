extends TestCase
## The player's camp on the Rojan map, the volunteers who wait in its diwan,
## the squad that walks along, and what is saved of them.

var rj: Rojan


func before_each() -> void:
	Campaign.new_campaign()
	RojanSave.on = false
	RojanFilm.on = false


func after_each() -> void:
	if is_instance_valid(rj):
		rj.queue_free()
	rj = null
	await frames(3)


func _load() -> void:
	rj = (load(Rojan.SCENE_PATH) as PackedScene).instantiate()
	add_child(rj)
	await physics_frames(8)


func _stand(p: Vector2) -> void:
	rj.chunks.build_all_now(rj.terrain.ground(p))
	rj.player.teleport_to(rj.terrain.ground(p) + Vector3.UP * 0.1)
	rj.rig.snap()


## The road is open, as after the mission.
func _open() -> void:
	for s in rj.forces.soldiers:
		if s.side == "militia" and s.place == RojanBase.PLACE:
			s.state = RojanSoldier.State.DEAD
	rj.commander.base._open()
	await physics_frames(3)


# --- the rules -----------------------------------------------------------------

func test_people_come_to_a_commander_they_believe_in() -> void:
	var r := Roster.new()
	var v := Reputation.START.duplicate()
	assert_eq(r.waiting(v), ["hawre"] as Array[String], "the young one asks for nothing")
	v.honor = 60
	v.trust = 60
	assert_true(r.waiting(v).has("azad") and r.waiting(v).has("dilan"))
	for k: String in v:
		v[k] = 100
	assert_eq(r.waiting(v).size(), Roster.WAITING_AT_ONCE, "never a crowd")


func test_everyone_is_described_in_full() -> void:
	for id: String in RecruitsRojan.PEOPLE:
		var p: Dictionary = RecruitsRojan.PEOPLE[id]
		for k: String in ["name", "role", "clan", "background", "come", "joined", "languages"]:
			assert_true(str(p[k]).length() > 2, "%s has a %s" % [id, k])
		assert_eq(p.skills.size(), 2)
		for s: String in p.skills:
			assert_true(RecruitsRojan.SKILLS.has(s))
		assert_true(RecruitsRojan.TRAITS.has(p["trait"]) and RojanSoldier.LEVELS.has(p.level))
		for v: String in p.asks:
			assert_true(Reputation.VALUES.has(v))


func test_leadership_decides_how_many_come_along() -> void:
	var r := Roster.new()
	for id: String in ["hawre", "azad", "dilan"]:
		assert_true(r.join(id, 40))
	assert_false(r.join("hawre", 40), "nobody joins twice")
	assert_eq(r.along.size(), 2)
	assert_false(r.take("dilan", true, 40, 0.0), "no room yet")
	assert_true(r.take("dilan", true, 47, 0.0), "a better leader takes three")
	r.trim(40)
	assert_eq(r.along, ["hawre", "azad"] as Array[String])


func test_the_hurt_rest_and_the_unhappy_leave() -> void:
	var r := Roster.new()
	r.join("hawre", 60)
	r.join("karwan", 60)
	r.fell("hawre", 100.0)
	assert_true(r.hurt("hawre", 105.0) and not r.along.has("hawre"))
	assert_false(r.take("hawre", true, 60, 105.0), "still in bed")
	assert_true(r.take("hawre", true, 60, 100.0 + Roster.HEAL_HOURS + 0.1), "and well again")
	var went := []
	r.left.connect(func(id: String, _why: String) -> void: went.append(id))
	r.all_feel(-24, 0)
	assert_eq(went, ["karwan"], "loyalty below the line: home")
	assert_false(r.members.has("karwan") or r.waiting({"bravery": 100, "loyalty": 100}).has("karwan"), "and does not come back")


func test_mood_moves_how_they_fight() -> void:
	var r := Roster.new()
	r.join("dilan", 60)
	assert_eq(r.level("dilan"), "regular")
	r.all_feel(0, 40)
	assert_eq(r.level("dilan"), "veteran")
	r.all_feel(0, -90)
	assert_eq(r.level("dilan"), "recruit")


func test_a_roster_survives_a_save_and_a_bad_one_is_refused() -> void:
	var r := Roster.new()
	r.join("hawre", 60)
	r.join("azad", 60)
	r.fell("azad", 30.0)
	var raw: Variant = JSON.parse_string(JSON.stringify(r.to_dict()))
	var clean: Variant = Roster.parse(raw)
	assert_true(clean != null)
	var again := Roster.new()
	again.from_dict(clean)
	assert_eq(again.to_dict(), r.to_dict())
	assert_true(Roster.parse({}) != null, "a save from before the camp")
	var member := {"loyalty": 50, "morale": 50, "well_at": 0.0}
	for bad: Variant in [null, 3, [], {"members": {}}, {"members": [], "along": [], "gone": []},
			{"members": {"nobody": member}, "along": [], "gone": []},
			{"members": {"hawre": {"loyalty": 900, "morale": 50, "well_at": 0.0}}, "along": [], "gone": []},
			{"members": {"hawre": {"loyalty": 50, "morale": 50, "well_at": INF}}, "along": [], "gone": []},
			{"members": {"hawre": {"loyalty": 50, "morale": 50, "well_at": "soon"}}, "along": [], "gone": []},
			{"members": {"hawre": member}, "along": ["hawre", "hawre"], "gone": []},
			{"members": {}, "along": ["hawre"], "gone": []},
			{"members": {"hawre": member}, "along": [], "gone": ["hawre"]},
			{"members": {}, "along": [7], "gone": []}]:
		assert_true(Roster.parse(bad) == null, "refused: %s" % str(bad))
	assert_true(RojanCommander.parse({"roster": 5}) == null, "and the commander with it")


# --- in the scene ----------------------------------------------------------------

func test_the_camp_opens_with_the_road_and_somebody_waits() -> void:
	await _load()
	var base := rj.commander.base
	assert_false(base.open or base.at_camp())
	assert_eq(base.word(), "")
	_stand(RojanBase.centre() + Vector2(0, 14))
	await _open()
	assert_true(base.at_camp())
	assert_true(base.guests.has("hawre"), "the first volunteer")
	assert_true(rj.hud.objective_label.text.contains("waits at your camp"))
	assert_eq(str(RojanMinimap.ours[RojanBase.PLACE]), "Your camp")
	assert_between(base.diwan.distance_to(RojanBase.centre()), 5.0, 24.0, "the guest place stands in the camp")
	assert_true(base.bed.distance_to(base.diwan) > 4.0, "and the tent beside it, not in it")


func test_a_volunteer_joins_and_walks_along() -> void:
	await _load()
	_stand(RojanBase.centre() + Vector2(0, 14))
	await _open()
	var com := rj.commander
	com.base.talk("hawre")
	await frames(2)
	assert_true(rj.mission.talking)
	for i in 40:
		if not rj.mission.talking:
			break
		if rj.hud.dialogue.has_choices():
			rj.hud.dialogue.pick(0)
		else:
			rj.hud.dialogue.advance()
		await frames(2)
	assert_true(com.roster.along.has("hawre"))
	assert_true(com.squad.people.has("hawre"), "on the map")
	assert_true(com.rep.log.any(func(e: Dictionary) -> bool: return str(e.why).contains("Hawre")), "and in the debrief")
	assert_false(com.base.guests.has("hawre"), "not in two places")


func test_the_squad_keeps_up_holds_and_catches_up() -> void:
	await _load()
	_stand(Vector2(-300, 420))
	var com := rj.commander
	com.roster.join("hawre", 60)
	await physics_frames(5)
	var f: RojanFollower = com.squad.people.hawre
	assert_eq(f.team, &"player")
	assert_false(rj.forces.soldiers.has(f), "the garrison's count does not change")
	_stand(Vector2(-300, 390))
	await physics_frames(60 * 9)
	assert_true(f.global_position.distance_to(rj.player.global_position) < 9.0, "came after: %.1f m" % f.global_position.distance_to(rj.player.global_position))
	com.squad.order()
	assert_true(com.squad.holding and com.squad.word("hawre") == "Holding")
	var stood := f.global_position
	_stand(Vector2(-300, 340))
	await physics_frames(120)
	assert_true(f.global_position.distance_to(stood) < 1.5, "holds")
	com.squad.order()
	_stand(Vector2(-300, 140))
	rj.rig.yaw += PI
	await physics_frames(60)
	assert_true(f.global_position.distance_to(rj.player.global_position) < 60.0, "lost and unseen: caught up")


func test_one_who_falls_is_hurt_not_dead() -> void:
	await _load()
	_stand(Vector2(-300, 420))
	var com := rj.commander
	com.roster.join("hawre", 60)
	await physics_frames(3)
	var f: RojanFollower = com.squad.people.hawre
	f.take_hit(Hit.make(500.0, Hit.Kind.LIGHT, null, Vector3.BACK))
	assert_false(com.squad.people.has("hawre") or com.roster.along.has("hawre"))
	assert_true(com.roster.hurt("hawre", RojanTracks.now_hours()))
	assert_true(com.rep.of("loyalty") < 50)


func test_the_fire_feeds_and_the_tent_heals() -> void:
	await _load()
	_stand(RojanBase.centre() + Vector2(0, 14))
	await _open()
	var com := rj.commander
	com.roster.join("hawre", 60)
	var was := int(com.roster.members.hawre.morale)
	com.base.cook()
	assert_eq(int(com.roster.members.hawre.morale), was, "nothing in the bag, nothing in the pot")
	rj.wildlife.carried = {"hare": 1}
	com.base.cook()
	assert_eq(int(com.roster.members.hawre.morale), was + RojanBase.MEAL_MORALE)
	assert_eq(rj.wildlife.carried_count(), 0)
	Campaign.world.hour = 20.0
	com.roster.fell("hawre", RojanTracks.now_hours())
	com.base.sleep()
	assert_eq(float(Campaign.world.hour), RojanHosts.MORNING)
	assert_false(com.roster.hurt("hawre", RojanTracks.now_hours()), "a night was enough")


func test_the_page_and_the_list_show_them() -> void:
	await _load()
	_stand(RojanBase.centre() + Vector2(0, 14))
	await _open()
	var com := rj.commander
	com.roster.join("hawre", 60)
	await frames(3)
	var list: SquadList = rj.minimap.get_parent().get_node("SquadList")
	assert_true(list.visible)
	var page := RojanProfilePanel.new().setup(rj)
	page.size = Vector2(1280, 720)
	add_child(page)
	await frames(2)
	var b: Button = page.find_child("Take_hawre", true, false)
	assert_true(b != null, "settled at the camp")
	b.pressed.emit()
	assert_false(com.roster.along.has("hawre"))
	await frames(2)
	assert_true(com.base.guests.has("hawre"), "stays in the diwan")
	page.queue_free()


func test_the_squad_is_there_again_after_a_save() -> void:
	await _load()
	_stand(Vector2(-300, 420))
	var com := rj.commander
	com.roster.join("hawre", 60)
	com.roster.join("azad", 60)
	com.roster.take("azad", false, 60, 0.0)
	var kept := RojanSave.parse(JSON.parse_string(JSON.stringify(RojanSave.capture(rj))))
	assert_false(kept.is_empty(), "the save is accepted")
	com.roster.from_dict(Roster.parse({}))
	await frames(2)
	assert_true(com.squad.people.is_empty())
	RojanSave.apply(rj, kept)
	await frames(2)
	assert_eq(com.squad.people.keys(), ["hawre"])
	assert_true(com.roster.members.has("azad"), "and the one who stayed behind")


func test_the_camp_stands_where_the_fallen_are_long_gone() -> void:
	await _load()
	_stand(RojanBase.centre() + Vector2(0, 14))
	var gone := range(1, 40).map(func(n: int) -> String: return "%s:%d" % [RojanBase.PLACE, n])
	rj.forces.lay_down(gone)      # as after a save, or half a minute after the fight
	await physics_frames(3)
	rj.commander.base._open()
	await physics_frames(2)
	assert_true(rj.commander.base.guests.has("hawre"))
	assert_between(rj.commander.base.diwan.distance_to(RojanBase.centre()), 5.0, 24.0)


func test_on_an_upright_phone_the_cards_stand_clear_of_each_other() -> void:
	Settings.set_value("ui/touch_controls", "on", false)
	await _load()
	_stand(RojanBase.centre() + Vector2(0, 14))
	await _open()
	rj.commander.roster.join("hawre", 60)
	rj.commander.roster.join("azad", 60)
	rj.hud.objective_label.text = "One line\nTwo lines\nThree lines\nFour lines"
	rj.hud._card_y = 188.0      # where an upright screen has it (WeaponCard.spot)
	rj._objective_t = 60.0
	rj.tracks.toggle()
	await frames(4)
	var o := rj.hud.objective_label.get_rect()
	var gun := Rect2(rj.hud.weapon_card.position, WeaponCard.SIZE)
	var list: SquadList = rj.minimap.get_parent().get_node("SquadList")
	assert_true(gun.position.y >= o.end.y, "the gun's card is under the objective")
	assert_false(list.get_rect().intersects(gun) or list.get_rect().intersects(o), "the list under both")
	Settings.set_value("ui/touch_controls", "auto", false)
