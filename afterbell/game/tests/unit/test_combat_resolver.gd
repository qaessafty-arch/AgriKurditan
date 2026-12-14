extends TestCase
## Pure combat rules (no scene).

func _c(pos: Vector3, id: Variant) -> Dictionary:
	return {"pos": pos, "radius": 0.35, "id": id}


func test_cone_hits_front_not_behind() -> void:
	var cands := [_c(Vector3(0, 0, -1.2), "front"), _c(Vector3(0, 0, 1.2), "behind"), _c(Vector3(1.0, 0, -0.4), "side")]
	var hits := CombatResolver.cone_targets(Vector3.ZERO, Vector3.FORWARD, 1.5, 110.0, cands)
	var ids := hits.map(func(h: Dictionary) -> Variant: return h.id)
	assert_true("front" in ids, "front hit")
	assert_false("behind" in ids, "behind missed")
	assert_true("side" in ids, "within wide arc thanks to target radius")


func test_cone_respects_reach_and_height() -> void:
	var cands := [_c(Vector3(0, 0, -2.5), "far"), _c(Vector3(0, 2.5, -1.0), "above")]
	assert_eq(CombatResolver.cone_targets(Vector3.ZERO, Vector3.FORWARD, 1.5, 110.0, cands).size(), 0)


func test_cone_sorted_nearest_first() -> void:
	var cands := [_c(Vector3(0, 0, -1.4), "b"), _c(Vector3(0.1, 0, -0.8), "a")]
	var hits := CombatResolver.cone_targets(Vector3.ZERO, Vector3.FORWARD, 1.5, 110.0, cands)
	assert_eq(hits[0].id, "a")


func test_radius_targets() -> void:
	var cands := [_c(Vector3(3.0, 0, 0), "in"), _c(Vector3(-4.5, 0, 0), "out")]
	var hits := CombatResolver.radius_targets(Vector3.ZERO, 3.6, cands)
	assert_eq(hits.size(), 1)
	assert_eq(hits[0].id, "in")


func test_lock_prefers_view_direction() -> void:
	var cands := [_c(Vector3(4, 0, 0), "right_close"), _c(Vector3(0, 0, -7), "ahead_far"), _c(Vector3(0, 0, 5), "behind")]
	var i := CombatResolver.pick_lock_target(Vector3.ZERO, Vector3.FORWARD, 14.0, cands)
	assert_eq(cands[i].id, "ahead_far", "looking ahead beats a closer target off to the side")
	assert_eq(CombatResolver.pick_lock_target(Vector3.ZERO, Vector3.BACK, 3.0, cands), -1, "nothing within range behind")


func test_soft_aim_turns_toward_enemy() -> void:
	var dir := CombatResolver.soft_aim(Vector3.ZERO, Vector3.FORWARD, 3.5, 120.0, [_c(Vector3(1.5, 0, -1.5), "x")])
	assert_near(dir.angle_to(Vector3(1, 0, -1).normalized()), 0.0, 0.01, "aims at enemy")
	var none := CombatResolver.soft_aim(Vector3.ZERO, Vector3.FORWARD, 3.5, 120.0, [])
	assert_eq(none, Vector3.FORWARD)


func test_damage_rules() -> void:
	assert_eq(CombatResolver.apply_damage(50.0, 20.0, false).health, 30.0)
	assert_eq(CombatResolver.apply_damage(10.0, 20.0, false).applied, 10.0, "never below zero")
	assert_eq(CombatResolver.apply_damage(50.0, 20.0, true).health, 50.0, "invulnerable")


func test_director_limits_attackers() -> void:
	var d := CombatDirector.new()
	add_child(d)
	var a := Node.new(); var b := Node.new(); var c := Node.new()
	for n in [a, b, c]:
		add_child(n)
	assert_true(d.request_token(a))
	assert_true(d.request_token(b))
	assert_false(d.request_token(c), "third attacker waits")
	d.release_token(a)
	assert_true(d.request_token(c), "token freed")
