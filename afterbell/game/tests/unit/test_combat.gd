extends TestCase
## The player's fists through real nodes and physics.

var p: Player


func before_each() -> void:
	TestWorld.floor(self)
	p = TestWorld.player(self, Vector3(0, 0.05, 0))
	await physics_frames(5)


func _attack_and_wait(n := 40) -> void:
	p.combat.request_attack()
	p.combat.release_attack()
	await physics_frames(n)


func test_the_chain_lands_blow_by_blow() -> void:
	var h := TestTarget.at(self, Vector3(0, 0.05, -1.3))
	await physics_frames(3)
	await _attack_and_wait(30)
	assert_near(h.health, 90.0, 0.01, "jab")
	await _attack_and_wait(30)
	assert_near(h.health, 78.0, 0.01, "cross continues the chain")
	h.global_position = p.global_position + p.facing * 1.4
	await _attack_and_wait(45)
	assert_near(h.health, 56.0, 0.01, "palm strike finisher")


func test_chain_resets_after_pause() -> void:
	TestTarget.at(self, Vector3(0, 0.05, -1.3))
	await physics_frames(3)
	await _attack_and_wait(30)
	await physics_frames(60)   # longer than the chain window
	p.combat.request_attack()
	await physics_frames(2)
	assert_eq(p.combat.combo_index, 0, "starts again with the jab")


func test_soft_aim_turns_player() -> void:
	var h := TestTarget.at(self, Vector3(1.0, 0.05, -0.8))
	await physics_frames(3)
	p.facing = Vector3.FORWARD
	await _attack_and_wait(30)
	assert_true(p.facing.x > 0.5, "turned toward the target")
	assert_true(h.health < 100.0, "and hit it")


func test_no_hit_through_walls() -> void:
	TestWorld.box(self, Vector3(0, 1.5, -0.75), Vector3(4, 3, 0.2))
	var h := TestTarget.at(self, Vector3(0, 0.05, -1.3))
	await physics_frames(3)
	await _attack_and_wait(30)
	assert_eq(h.health, 100.0, "wall blocks the blow")


func test_dodge_iframes_and_perfect_dodge() -> void:
	var hit := Hit.make(14.0, Hit.Kind.LIGHT, null, Vector3.ZERO)
	var perfect := []
	p.combat.perfect_dodge.connect(func() -> void: perfect.append(1))
	assert_true(p.request_dodge(), "dodge starts")
	await physics_frames(3)
	assert_false(p.take_hit(hit), "rolling through the blow")
	assert_eq(p.stats.health, PlayerStats.MAX_HEALTH)
	assert_eq(perfect.size(), 1, "early in the roll counts as a perfect dodge")
	await physics_frames(40)
	assert_true(p.take_hit(hit), "after the roll it lands")
	assert_near(p.stats.health, PlayerStats.MAX_HEALTH - 14.0, 0.01)
	assert_false(p.take_hit(hit), "brief mercy after being hit")


func test_lock_on_picks_target_and_clears_on_death() -> void:
	var h := TestTarget.at(self, Vector3(0, 0.05, -5.0))
	await physics_frames(2)
	p.combat.toggle_lock(Vector3.FORWARD)
	assert_eq(p.combat.lock_target, h)
	h.take_hit(Hit.make(200.0, Hit.Kind.HEAVY, p))
	await physics_frames(2)
	assert_eq(p.combat.lock_target, null, "lock released when the target dies")
	assert_eq(PlayerCombat.candidates_for(get_tree(), &"player").size(), 0, "the dead are no targets")
