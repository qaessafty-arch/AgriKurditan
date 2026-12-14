extends TestCase
## Combat through real nodes: player, Hollows, physics.

var p: Player


func before_each() -> void:
	TestWorld.floor(self)
	var d := CombatDirector.new()
	add_child(d)
	p = TestWorld.player(self, Vector3(0, 0.05, 0))
	await physics_frames(5)


func after_each() -> void:
	Engine.time_scale = 1.0


func _hollow(pos: Vector3) -> Hollow:
	var h := Hollow.new()
	add_child(h)
	h.global_position = pos
	h.home = pos
	return h


func _attack_and_wait(frames := 40) -> void:
	p.combat.request_attack()
	await physics_frames(frames)


func test_combo_damages_and_staggers() -> void:
	var h := _hollow(Vector3(0, 0.05, -1.3))
	h.state = Hollow.State.STAGGER   # keep it still for a deterministic test
	await physics_frames(3)
	await _attack_and_wait(30)
	assert_near(h.health, Hollow.MAX_HEALTH - 10.0, 0.01, "jab")
	await _attack_and_wait(30)
	assert_near(h.health, Hollow.MAX_HEALTH - 22.0, 0.01, "cross continues the chain")
	h.global_position = p.global_position + p.facing * 1.4
	await _attack_and_wait(45)
	assert_near(h.health, Hollow.MAX_HEALTH - 44.0, 0.01, "palm strike finisher")


func test_chain_resets_after_pause() -> void:
	var h := _hollow(Vector3(0, 0.05, -1.3))
	h.state = Hollow.State.STAGGER
	await physics_frames(3)
	await _attack_and_wait(30)
	await physics_frames(60)   # longer than the chain window
	p.combat.request_attack()
	await physics_frames(2)
	assert_eq(p.combat.combo_index, 0, "starts again with the jab")


func test_soft_aim_turns_player() -> void:
	var h := _hollow(Vector3(1.6, 0.05, -1.0))
	h.state = Hollow.State.STAGGER
	await physics_frames(3)
	p.facing = Vector3.FORWARD
	await _attack_and_wait(30)
	assert_true(p.facing.x > 0.5, "turned toward the enemy")
	assert_true(h.health < Hollow.MAX_HEALTH, "and hit it")


func test_no_hit_through_walls() -> void:
	TestWorld.box(self, Vector3(0, 1.5, -0.75), Vector3(4, 3, 0.2))
	var h := _hollow(Vector3(0, 0.05, -1.3))
	h.state = Hollow.State.STAGGER
	await physics_frames(3)
	await _attack_and_wait(30)
	assert_eq(h.health, Hollow.MAX_HEALTH, "wall blocks the blow")


func test_hollow_chases_attacks_and_hurts_player() -> void:
	var h := _hollow(Vector3(0, 0.05, -6.0))
	await physics_frames(150)   # sees, chases, winds up, strikes
	assert_true(h.global_position.distance_to(p.global_position) < 2.2, "closed the distance")
	await physics_frames(60)
	assert_true(p.stats.health < PlayerStats.MAX_HEALTH, "landed a blow")


func test_dodge_iframes_and_perfect_dodge() -> void:
	var hit := Hit.make(14.0, Hit.Kind.LIGHT, null, Vector3.ZERO)
	var perfect := []
	p.combat.perfect_dodge.connect(func() -> void: perfect.append(1))
	p.stats.energy = 50.0
	assert_true(p.request_dodge(), "dodge starts")
	await physics_frames(3)
	assert_false(p.take_hit(hit), "rolling through the blow")
	assert_eq(p.stats.health, PlayerStats.MAX_HEALTH)
	assert_eq(perfect.size(), 1, "early in the roll counts as a perfect dodge")
	assert_true(p.stats.energy > 50.0, "perfect dodge restores energy")
	await physics_frames(40)
	assert_true(p.take_hit(hit), "after the roll it lands")
	assert_near(p.stats.health, PlayerStats.MAX_HEALTH - 14.0, 0.01)
	assert_false(p.take_hit(hit), "brief mercy after being hit")


func test_pulse_hits_everyone_near_and_costs_energy() -> void:
	var near1 := _hollow(Vector3(2.0, 0.05, 0))
	var near2 := _hollow(Vector3(-2.0, 0.05, 1.0))
	var far := _hollow(Vector3(0, 0.05, -8.0))
	for h in [near1, near2, far]:
		h.state = Hollow.State.STAGGER
	await physics_frames(3)
	assert_true(p.pulse.try_activate())
	assert_near(near1.health, Hollow.MAX_HEALTH - Pulse.DAMAGE, 0.01)
	assert_near(near2.health, Hollow.MAX_HEALTH - Pulse.DAMAGE, 0.01)
	assert_eq(far.health, Hollow.MAX_HEALTH, "out of range")
	assert_near(p.stats.energy, PlayerStats.MAX_ENERGY - Pulse.ENERGY_COST, 0.01)
	assert_false(p.pulse.try_activate(), "cooldown")


func test_hollow_dies_and_frees() -> void:
	var h := _hollow(Vector3(0, 0.05, -1.3))
	var died := []
	h.died.connect(func(_x: Hollow) -> void: died.append(1))
	h.take_hit(Hit.make(100.0, Hit.Kind.HEAVY, p))
	assert_false(h.is_alive())
	assert_eq(died.size(), 1)
	assert_false(h.take_hit(Hit.make(10.0, Hit.Kind.LIGHT, p)), "no hits on the dead")
	assert_eq(PlayerCombat.candidates_for(get_tree(), &"player").size(), 0, "not targetable")
	await get_tree().create_timer(2.8, false, true).timeout
	assert_false(is_instance_valid(h), "removed after dissolving")


func test_hollow_does_not_walk_off_ledge() -> void:
	# player across a gap: the Hollow must stop at the edge
	for c in get_children():
		if c is StaticBody3D:
			c.queue_free()
	await physics_frames(1)
	TestWorld.box(self, Vector3(0, -0.5, -6), Vector3(8, 1, 8))    # z -10..-2 (hollow side)
	TestWorld.box(self, Vector3(0, -0.5, 4), Vector3(8, 1, 4))     # z 2..6 (player side)
	p.global_position = Vector3(0, 0.05, 3.0)
	var h := _hollow(Vector3(0, 0.05, -5.0))
	await physics_frames(180)
	assert_true(h.global_position.y > -0.5, "still on its ground (y=%.2f)" % h.global_position.y)
	assert_true(h.global_position.z < -1.6, "stopped at the edge (z=%.2f)" % h.global_position.z)


func test_only_two_attack_at_once() -> void:
	var hs: Array[Hollow] = []
	for i in 4:
		hs.append(_hollow(Vector3(cos(i * 1.57) * 4.0, 0.05, sin(i * 1.57) * 4.0)))
	p.stats.health = 1000.0   # survive the test
	var max_seen := 0
	for f in 240:
		await get_tree().physics_frame
		var n := 0
		for h in hs:
			if h.state == Hollow.State.WINDUP or h.state == Hollow.State.STRIKE:
				n += 1
		max_seen = maxi(max_seen, n)
	assert_true(max_seen >= 1, "someone attacked")
	assert_true(max_seen <= 2, "never more than two attackers (saw %d)" % max_seen)


func test_lock_on_picks_target_and_clears_on_death() -> void:
	var h := _hollow(Vector3(0, 0.05, -5.0))
	h.state = Hollow.State.STAGGER
	await physics_frames(2)
	p.combat.toggle_lock(Vector3.FORWARD)
	assert_eq(p.combat.lock_target, h)
	h.take_hit(Hit.make(100.0, Hit.Kind.HEAVY, p))
	await physics_frames(2)
	assert_eq(p.combat.lock_target, null, "lock released when the target dies")
