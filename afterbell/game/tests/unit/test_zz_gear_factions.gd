extends TestCase
## Phase 4: equipment as one kind of record, the sidearm (rules and the
## real Player firing it), and factions with quest standing.

var p: Player


func before_each() -> void:
	Campaign.new_campaign()
	TestWorld.floor(self)
	add_child(CombatDirector.new())
	p = TestWorld.player(self, Vector3(0, 0.05, 10))
	await physics_frames(5)


func after_each() -> void:
	Campaign.new_campaign()


func _enemy(pos: Vector3) -> Enemy:
	var e := Enemy.new().setup("brute", 1.0, Color(0.6, 0.4, 1.0))
	add_child(e)
	e.global_position = pos
	e.home = pos
	e.status["root"] = 99.0   # hold still
	return e


func test_firearm_rules() -> void:
	var g := Firearm.new("sidearm")
	var k := g.def()
	assert_eq(g.ammo, int(k.magazine), "starts loaded")
	var first := g.trigger()
	assert_near(first, float(k.spread), 0.001, "the first shot is accurate")
	assert_eq(g.trigger(), -1.0, "not before the interval")
	g.step(float(k.interval))
	var second := g.trigger()
	assert_true(second > first, "recoil widens the next shot (%.2f > %.2f)" % [second, first])
	g.step(5.0)
	assert_near(g.kick, 0.0, 0.001, "and settles back")
	while g.ammo > 0:
		g.step(float(k.interval))
		g.trigger()
	assert_true(g.reloading > 0.0, "an empty magazine reloads by itself")
	g.step(float(k.reload) + 0.01)
	assert_eq(g.ammo, int(k.magazine), "full again after the reload time")
	assert_near(g.damage_at(5.0), float(k.damage), 0.001, "full damage close in")
	assert_near(g.damage_at(float(k.range)), float(k.damage) * float(k.min_damage), 0.01, "less at the edge of range")
	assert_eq(g.damage_at(float(k.range) + 1.0), 0.0, "none beyond")


func test_spread_and_pick() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in 50:
		var d := Firearm.spread_dir(Vector3.FORWARD, 3.0, rng)
		assert_true(rad_to_deg(d.angle_to(Vector3.FORWARD)) <= 3.0001, "inside the cone")
	var near := Node3D.new()
	var far := Node3D.new()
	var behind := Node3D.new()
	for n: Node3D in [near, far, behind]:
		add_child(n)
	near.global_position = Vector3(0.3, 0, -5)
	far.global_position = Vector3(0, 0, -12)
	behind.global_position = Vector3(0, 0, 4)
	var got := Firearm.pick(Vector3(0, 1.1, 0), Vector3.FORWARD, 40.0, [far, behind, near])
	assert_eq(got.get("node"), near, "the first one along the line")
	got = Firearm.pick(Vector3(0, 1.1, 0), Vector3.FORWARD, 8.0, [far, behind])
	assert_true(got.is_empty(), "nothing behind, nothing past the wall")


func test_equipment_is_one_kind_of_record() -> void:
	var blade := Equipment.get_def("veil_blade")
	assert_eq(blade.slot, "main")
	assert_eq(blade.behaviour, "melee")
	assert_eq(blade.family, "sword")
	var gun := Equipment.get_def("sidearm")
	assert_eq(gun.slot, "sidearm")
	assert_eq(gun.behaviour, "firearm")
	for id in Equipment.all_ids():
		var d := Equipment.get_def(id)
		for key in ["slot", "weight", "behaviour", "presentation"]:
			assert_true(d.has(key), "%s has %s" % [id, key])
	var flags := {}
	assert_false(Equipment.owns(flags, "sidearm"))
	assert_true(Equipment.grant(flags, "sidearm"))
	assert_true(Equipment.owns(flags, "sidearm"))
	assert_false(Equipment.grant(flags, "veil_blade"), "blades stay in Campaign.weapons")


func test_the_player_shoots_once_it_owns_the_sidearm() -> void:
	var e := _enemy(Vector3(0, 0.05, 0))
	p.facing = Vector3(0, 0, -1)
	await physics_frames(2)
	assert_true(p.firearm.shoot().is_empty(), "no sidearm, no shot")
	Equipment.grant(Campaign.world.flags, "sidearm")
	var hp := e.health
	var got := p.firearm.shoot()
	assert_eq(got.get("target"), e, "the shot hits the enemy ahead")
	assert_true(e.health < hp, "and hurts it (%.1f -> %.1f)" % [hp, e.health])
	assert_eq(p.firearm.gun.ammo, p.firearm.gun.magazine() - 1, "one round spent")
	assert_true(e.senses.sees, "the shot alerts the enemy")


func test_a_wall_stops_a_shot() -> void:
	var e := _enemy(Vector3(0, 0.05, 0))
	TestWorld.box(self, Vector3(0, 1.5, 5), Vector3(4, 3, 0.4))
	p.facing = Vector3(0, 0, -1)
	Settings.set_value("gameplay/aim_assist", 0.0, false)
	await physics_frames(2)
	Equipment.grant(Campaign.world.flags, "sidearm")
	var hp := e.health
	assert_true(p.firearm.shoot().is_empty(), "the wall takes it")
	assert_eq(e.health, hp, "unhurt")
	Settings.set_value("gameplay/aim_assist", 1.0, false)


func test_the_sidearm_empties_and_reloads_in_play() -> void:
	Equipment.grant(Campaign.world.flags, "sidearm")
	p.facing = Vector3(0, 0, -1)
	var f := p.firearm
	var states: Array = []
	Events.firearm_changed.connect(func(a: int, _m: int, r: float) -> void: states.append([a, r]))
	for i in f.gun.magazine():
		f.shoot()
		await physics_frames(int(ceil(float(f.gun.def().interval) * 60.0)) + 1)
	assert_true(f.gun.reloading > 0.0 or f.gun.ammo == f.gun.magazine(), "empty: reloading")
	var dry := [0]
	f.dry_fired.connect(func() -> void: dry[0] += 1)
	f.shoot()
	await physics_frames(int(ceil(float(f.gun.def().reload) * 60.0)) + 2)
	assert_eq(f.gun.ammo, f.gun.magazine(), "reloaded")
	assert_true(states.any(func(s: Array) -> bool: return float(s[1]) > 0.0), "the HUD heard about the reload")


func test_shoot_button_shows_once_owned() -> void:
	var hud := HUD.new()
	add_child(hud)
	await physics_frames(2)
	assert_eq(hud.btn_shoot.icon_name, "shoot", "a line icon of its own")
	assert_true(Icons.has("shoot"))
	assert_true(HudLayout.OPTIONAL.has("shoot"), "can be hidden")
	hud._layout()
	assert_false(hud.btn_shoot.visible, "hidden without a sidearm")
	Equipment.grant(Campaign.world.flags, "sidearm")
	hud._layout()
	assert_eq(hud.btn_shoot.visible, Settings.touch_controls_visible(), "shown with one, on touch")


func test_factions_standing() -> void:
	var flags := {}
	assert_eq(Factions.standing(flags, "villagers"), 0)
	assert_eq(Factions.tier_of(flags, "villagers"), "neutral")
	assert_eq(Factions.change(flags, "villagers", 30), 30)
	assert_eq(Factions.tier_of(flags, "villagers"), "friendly")
	assert_eq(Factions.change(flags, "villagers", 500), Factions.MAX, "clamped")
	assert_eq(Factions.tier_of(flags, "villagers"), "trusted")
	assert_eq(Factions.change(flags, "hollow", 50), -100, "the Hollow never warms")
	assert_true(Factions.is_hostile(flags, "hollow"))
	assert_true(Factions.meets(flags, {"villagers": 50}))
	assert_false(Factions.meets(flags, {"hollow": 0}))
	assert_eq(Factions.change(flags, "nobody", 5), 0, "unknown factions are ignored")


func test_quests_move_standing() -> void:
	var side := ""
	var main := ""
	for id in QuestDB.all_ids():
		if QuestDB.quest(id).get("main", false):
			main = id if main == "" else main
		elif side == "":
			side = id
	assert_eq(QuestDB.standing_reward(side), {"villagers": Factions.QUEST_DEFAULT}, "a side quest earns its people's trust")
	assert_true(QuestDB.standing_reward(main).is_empty(), "a main quest gives none")
	var flags := {}
	var moved := Factions.apply(flags, QuestDB.standing_reward(side))
	assert_eq(moved, {"villagers": [0, Factions.QUEST_DEFAULT]})


func test_gear_and_standing_survive_a_save() -> void:
	Equipment.grant(Campaign.world.flags, "sidearm")
	Factions.change(Campaign.world.flags, "villagers", 25)
	var v := Campaign.parse_save(JSON.parse_string(JSON.stringify(Campaign.to_dict())))
	assert_false(v.is_empty(), "the save is valid")
	assert_true(Equipment.owns(v.world.flags, "sidearm"), "sidearm kept")
	assert_eq(Factions.standing(v.world.flags, "villagers"), 25, "standing kept")


func test_coop_shot_limits() -> void:
	assert_true(Net.shots_per_second() >= int(1.0 / float(Firearm.KINDS.sidearm.interval)), "the host allows the gun's own rate")
	assert_true(Net.shots_per_second() < Net.HITS_PER_SECOND, "and no more than a blade")
	assert_true(Firearm.MAX_RANGE > Net.HIT_RANGE, "shots are range-checked on their own terms")
