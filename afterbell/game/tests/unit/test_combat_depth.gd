extends TestCase
## Stage 2: guard, parry, charged and aerial strikes, weapon families.

var p: Player


func before_each() -> void:
	Campaign.new_campaign()
	TestWorld.floor(self)
	add_child(CombatDirector.new())
	p = TestWorld.player(self, Vector3(0, 0.05, 0))
	await physics_frames(5)


func after_each() -> void:
	Campaign.new_campaign()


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


# ---------------------------------------------------------------- rules

func test_guard_outcome_rules() -> void:
	var f := Vector3.FORWARD
	var front := Vector3(0, 0, -2)
	var r := CombatResolver.guard_outcome(f, front, 0.1, 0.18, 100.0, 20.0, false)
	assert_eq(r.result, "parry")
	r = CombatResolver.guard_outcome(f, front, 0.5, 0.18, 100.0, 20.0, false)
	assert_eq(r.result, "block")
	assert_near(float(r.damage), 4.0, 0.001, "20% chip")
	assert_near(float(r.stamina), 18.0, 0.001)
	r = CombatResolver.guard_outcome(f, front, 0.5, 0.18, 100.0, 20.0, true)
	assert_near(float(r.stamina), 36.0, 0.001, "heavy hits cost double")
	r = CombatResolver.guard_outcome(f, front, 0.5, 0.18, 10.0, 20.0, false)
	assert_eq(r.result, "break", "not enough stamina")
	r = CombatResolver.guard_outcome(f, Vector3(0, 0, 2), 0.0, 0.18, 100.0, 20.0, false)
	assert_eq(r.result, "open", "hits from behind ignore the guard")
	r = CombatResolver.guard_outcome(f, front, 0.5, 0.18, 100.0, 20.0, false, 0.6)
	assert_near(float(r.stamina), 18.0 * 0.6, 0.001, "Warden Stance discount")


func test_charge_multiplier() -> void:
	assert_near(PlayerCombat.charge_multiplier(0.0), 1.0, 0.001)
	assert_near(PlayerCombat.charge_multiplier(PlayerCombat.CHARGE_FULL), 1.8, 0.001)
	assert_near(PlayerCombat.charge_multiplier(5.0), 1.8, 0.001, "capped")


func test_every_weapon_has_a_complete_family() -> void:
	var fams := {}
	for id: String in Arsenal.WEAPONS:
		var fam := Arsenal.family(id)
		assert_true(WeaponFamily.NAMES.has(fam), "%s family %s known" % [id, fam])
		fams[fam] = true
		var c := WeaponFamily.chain(fam)
		assert_true(c.size() >= 3, "%s chain" % fam)
		for m: Dictionary in c + [WeaponFamily.charged(fam), WeaponFamily.air(fam), WeaponFamily.plunge(fam)]:
			assert_true(float(m.hit_t) <= float(m.end_t) and float(m.damage) > 0.0 and float(m.reach) > 0.0, "%s move sane" % fam)
	assert_eq(fams.size(), 5, "sword, spear, axe, twin blades and staff are all in use")
	assert_true(WeaponFamily.chain("spear")[0].reach > WeaponFamily.chain("sword")[0].reach, "spear outranges sword")
	assert_true(WeaponFamily.chain("axe")[0].damage > WeaponFamily.chain("twin")[0].damage, "axe hits harder than twin blades")
	assert_eq(WeaponFamily.chain("twin").size(), 4, "twin blades chain four cuts")


# ---------------------------------------------------------------- in the game

func test_parry_negates_damage_and_stuns_attacker() -> void:
	var e := _enemy("grunt", Vector3(0, 0.05, -1.5))
	await physics_frames(2)
	p.facing = Vector3.FORWARD
	p.combat.set_guard(true)
	assert_true(p.combat.guarding)
	var hp := p.stats.health
	var energy_before := p.stats.energy
	p.stats.energy = 50.0
	var hit := Hit.make(20.0, Hit.Kind.LIGHT, e)
	assert_false(p.take_hit(hit), "parried hit does not land")
	assert_near(p.stats.health, hp, 0.001, "no damage")
	assert_true(float(e.status.get("stun", 0.0)) >= PlayerCombat.PARRY_STUN - 0.01, "attacker stunned")
	assert_true(p.stats.energy > 50.0, "parry restores energy")
	p.stats.energy = energy_before


func test_block_takes_chip_and_stamina_then_breaks() -> void:
	var e := _enemy("grunt", Vector3(0, 0.05, -1.5))
	await physics_frames(2)
	p.facing = Vector3.FORWARD
	p.combat.set_guard(true)
	await physics_frames(20)   # past the parry window
	var hp := p.stats.health
	assert_true(p.take_hit(Hit.make(20.0, Hit.Kind.LIGHT, e)), "blocked hit counts as landed")
	assert_near(hp - p.stats.health, 4.0, 0.01, "chip damage only")
	assert_true(p.stats.stamina < 90.0, "stamina paid")
	p.combat._mercy = 0.0
	p.stats.stamina = 5.0
	hp = p.stats.health
	p.take_hit(Hit.make(20.0, Hit.Kind.HEAVY, e))
	assert_false(p.combat.guarding, "guard broken")
	assert_true(hp - p.stats.health > 10.0, "a broken guard lets the hit through")


func test_guard_does_not_cover_the_back() -> void:
	var e := _enemy("grunt", Vector3(0, 0.05, 1.5))
	await physics_frames(2)
	p.facing = Vector3.FORWARD
	p.combat.set_guard(true)
	var hp := p.stats.health
	p.take_hit(Hit.make(20.0, Hit.Kind.LIGHT, e))
	assert_true(hp - p.stats.health > 15.0, "full hit from behind")


func test_guarding_slows_movement() -> void:
	assert_near(p.combat.move_factor(), 1.0, 0.001)
	p.combat.set_guard(true)
	assert_near(p.combat.move_factor(), PlayerCombat.GUARD_MOVE, 0.001)
	p.combat.set_guard(false)


func test_holding_attack_charges_a_stronger_strike() -> void:
	Campaign.unlock_weapon("veil_blade")
	await physics_frames(2)
	var e := _enemy("brute", Vector3(0, 0.05, -1.6))
	_hold(e)
	await physics_frames(3)
	p.combat.request_attack()      # held
	await physics_frames(60)       # first cut ends, charging begins
	assert_true(p.combat.charging, "charging after the swing while held")
	await physics_frames(60)
	assert_true(p.combat.charge >= PlayerCombat.CHARGE_FULL - 0.01, "fully charged")
	var before := e.health
	p.combat.release_attack()
	assert_eq(p.combat._move_kind, "charged")
	await physics_frames(50)
	var dealt := before - e.health
	var base: float = WeaponFamily.charged("sword").damage
	assert_true(dealt >= base * 1.8 * 0.99, "charged strike dealt %.1f (base %.1f)" % [dealt, base])


func test_air_strikes_then_plunge() -> void:
	Campaign.unlock_weapon("veil_blade")
	var e := _enemy("brute", Vector3(0, 0.05, -1.8))
	_hold(e)
	await physics_frames(3)
	p.global_position = Vector3(0, 4.0, 0)
	p.velocity = Vector3.ZERO
	await physics_frames(2)
	p.combat.request_attack()
	p.combat.release_attack()
	await physics_frames(2)
	assert_eq(p.combat._move_kind, "air", "first aerial strike")
	await physics_frames(30)
	p.combat.request_attack()
	p.combat.release_attack()
	await physics_frames(30)
	var hp := e.health
	p.combat.request_attack()
	p.combat.release_attack()
	await physics_frames(2)
	assert_true(p.combat._move_kind.begins_with("plunge"), "third press in the air plunges")
	await physics_frames(60)
	assert_true(p.is_on_floor(), "landed")
	assert_true(e.health < hp, "plunge damaged the enemy below")


func test_spear_reaches_further_than_sword() -> void:
	Campaign.unlock_weapon("bronze_lance")
	var e := _enemy("brute", Vector3(0, 0.05, -3.2))
	_hold(e)
	await physics_frames(3)
	p.facing = Vector3.FORWARD
	p.combat.request_attack()
	p.combat.release_attack()
	await physics_frames(30)
	assert_true(e.health < e.max_health, "a spear thrust lands at 3.2 m")


func test_staff_hits_restore_energy() -> void:
	Campaign.unlock_weapon("sunreed_staff")
	var e := _enemy("brute", Vector3(0, 0.05, -1.6))
	_hold(e)
	await physics_frames(3)
	p.stats.energy = 10.0
	p.stats.energy_regen = 0.0
	p.combat.request_attack()
	p.combat.release_attack()
	await physics_frames(30)
	assert_true(p.stats.energy >= 10.0 + PlayerCombat.STAFF_ENERGY_PER_HIT - 0.01, "energy from a staff hit")
