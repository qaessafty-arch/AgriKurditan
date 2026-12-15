extends TestCase
## Blades, generated enemies, bosses and every power, through real nodes.

var p: Player


func before_each() -> void:
	Campaign.new_campaign()
	TestWorld.floor(self)
	var d := CombatDirector.new()
	add_child(d)
	p = TestWorld.player(self, Vector3(0, 0.05, 0))
	await physics_frames(5)


func after_each() -> void:
	Campaign.new_campaign()
	Enemy.time_scale = 1.0


func _enemy(kind: String, pos: Vector3) -> Enemy:
	var e := Enemy.new().setup(kind, 1.0, Color(0.6, 0.4, 1.0))
	add_child(e)
	e.global_position = pos
	e.home = pos
	return e


func _hold(e: Enemy) -> void:
	e.status["root"] = 99.0
	e.state = Enemy.State.STAGGER
	e._t = -99.0


func test_blade_replaces_fists() -> void:
	assert_eq(p.combat.chain(), PlayerCombat.ATTACKS, "bare hands before the blade")
	Campaign.unlock_weapon("veil_blade")
	await physics_frames(1)
	assert_true(p.sword.visible, "blade in hand")
	assert_eq(p.combat.chain(), WeaponFamily.chain("sword"), "sword chain")
	assert_eq(p.combat.chain_length(), 3, "three cuts without Fourth Verse")


func test_blade_cut_damages_enemy_and_charges_toll() -> void:
	Campaign.unlock_weapon("veil_blade")
	Campaign.unlock_power("afterbell_toll")
	Campaign.equip_power("ult", "afterbell_toll")
	var e := _enemy("brute", Vector3(0, 0.05, -1.6))
	_hold(e)
	await physics_frames(3)
	p.combat.request_attack()
	await physics_frames(30)
	assert_true(e.health < e.max_health, "cut landed")
	assert_true(p.toll > 0.0, "toll charges on hits")


func test_status_burn_ticks() -> void:
	var e := _enemy("grunt", Vector3(4, 0.05, 0))
	_hold(e)
	await physics_frames(2)
	var hit := Hit.make(1.0, Hit.Kind.LIGHT, p)
	hit.status = {"burn": 2.0}
	e.take_hit(hit)
	_hold(e)
	var before := e.health
	await physics_frames(70)
	assert_true(e.health < before - 3.0, "burn deals damage over time")


func test_every_archetype_spawns_and_dies() -> void:
	for kind in Enemy.ARCHETYPES:
		var e := _enemy(kind, Vector3(6, 0.05, 6))
		await physics_frames(3)
		assert_true(e.is_alive(), kind)
		var hit := Hit.make(9999.0, Hit.Kind.HEAVY, p)
		e.take_hit(hit)
		assert_false(e.is_alive(), "%s dies" % kind)
		await physics_frames(2)


func test_enemies_attack_the_player() -> void:
	_enemy("grunt", Vector3(0, 0.05, -2.5)).aggro()
	await physics_frames(150)
	assert_true(p.stats.health < p.stats.max_health, "grunt lands a blow")


func test_caster_bolts_reach_the_player() -> void:
	var e := _enemy("caster", Vector3(0, 0.05, -8))
	e.aggro()
	await physics_frames(200)
	assert_true(p.stats.health < p.stats.max_health, "bolts hit")


func test_boss_enters_phase_two_and_summons() -> void:
	var data: Dictionary = ChapterData.get_chapter(2).boss
	var b := Boss.new().setup_boss(data, 1.0)
	add_child(b)
	b.global_position = Vector3(0, 0.05, -10)
	var summoned := [0]
	b.summon_requested.connect(func(_b: Boss, n: int) -> void: summoned[0] += n)
	await physics_frames(3)
	b.take_hit(Hit.make(b.max_health * 0.55, Hit.Kind.HEAVY, p))
	assert_eq(b.phase, 2, "phase two at half health")
	assert_true(b.is_alive(), "still standing")
	b._since_summon = 99.0
	b._execute(Boss.PATTERNS.summon, p)
	assert_true(summoned[0] >= 3, "summons adds")


func test_every_power_fires() -> void:
	Campaign.unlock_weapon("veil_blade")
	for id in Arsenal.POWERS:
		Campaign.unlock_power(id)
	var e := _enemy("brute", Vector3(0, 0.05, -2.5))
	_hold(e)
	await physics_frames(3)
	for id in Arsenal.POWERS:
		if id == "pulse":
			continue
		var slot := "ult" if Arsenal.is_ultimate(id) else "a"
		Campaign.equip_power(slot, id)
		await physics_frames(1)
		var a: Ability = p.power_ult if slot == "ult" else p.power_a
		assert_true(a != null, "%s slotted" % id)
		p.stats.heal_full()
		p.stats.add_energy(999.0)
		p.toll = Player.TOLL_MAX
		p.global_position = Vector3(0, 0.05, 0)
		p.facing = Vector3.FORWARD
		e.health = e.max_health
		await physics_frames(2)
		assert_true(a.try_activate(), "%s activates" % id)
		await physics_frames(20)
		_hold(e)
	assert_eq(Enemy.time_scale, 0.25, "stillness slows enemies")


func test_skills_raise_maxima() -> void:
	Campaign.skill_points = 10
	assert_true(Campaign.buy_skill("iron_lungs"), "bought")
	await physics_frames(1)
	assert_near(p.stats.max_health, PlayerStats.MAX_HEALTH + 20.0, 0.01, "max health")
