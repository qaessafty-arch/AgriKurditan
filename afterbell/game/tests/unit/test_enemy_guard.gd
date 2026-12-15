extends TestCase
## Transformation milestone D: enemies raise a guard, block light hits from
## the front, break on heavy hits, and counter when the guard holds.

var _root: Node3D
var _src: Node3D


func before_each() -> void:
	_root = Node3D.new()
	add_child(_root)
	var floor_body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(40, 1, 40)
	cs.shape = bs
	cs.position.y = -0.5
	floor_body.add_child(cs)
	_root.add_child(floor_body)
	_src = Node3D.new()
	_root.add_child(_src)


func after_each() -> void:
	if is_instance_valid(_root):
		_root.queue_free()
	await frames(2)


func _enemy(kind := "grunt", chance := 1.0) -> Enemy:
	var e := Enemy.new()
	e.archetype = kind
	e.guard_chance = chance
	_root.add_child(e)
	e.facing = Vector3(0, 0, 1)
	return e


## A hit from a source in front of (+z) or behind (-z) the enemy.
func _hit(e: Enemy, amount: float, kind := Hit.Kind.LIGHT, front := true) -> Hit:
	_src.global_position = e.global_position + Vector3(0, 0, 2.0 if front else -2.0)
	var h := Hit.make(amount, kind, _src, Vector3.ZERO, 0.3)
	h.point = e.global_position + Vector3.UP
	return h


func _guarding(e: Enemy) -> void:
	e.take_hit(_hit(e, 5.0))
	for i in 60:
		await physics_frames(1)
		if e.is_guarding():
			return


func test_light_hit_can_raise_guard() -> void:
	var e := _enemy()
	await physics_frames(1)
	await _guarding(e)
	assert_true(e.is_guarding(), "guard raised after the stagger")
	assert_true(e._ward.visible, "ward shown")
	await physics_frames(2)
	assert_near(float(e._skins[0].get_shader_parameter("guard")), 1.0, 0.001, "guard rim on the outfit")


func test_never_guards_at_zero_chance() -> void:
	var e := _enemy("grunt", 0.0)
	await physics_frames(1)
	e.take_hit(_hit(e, 5.0))
	await physics_frames(40)
	assert_false(e.is_guarding(), "no guard")


func test_front_light_hit_is_blocked() -> void:
	var e := _enemy()
	await physics_frames(1)
	await _guarding(e)
	e.facing = Vector3(0, 0, 1)
	var hp := e.health
	var got := []
	e.guarded.connect(func(_en: Enemy, _h: Hit) -> void: got.append(true))
	var landed := e.take_hit(_hit(e, 10.0))
	assert_false(landed, "the blow does not land")
	assert_eq(got.size(), 1, "guarded signal")
	assert_near(hp - e.health, 10.0 * Enemy.GUARD_CHIP, 0.01, "chip damage only")
	assert_true(e.is_guarding(), "still guarding")


func test_hit_from_behind_lands() -> void:
	var e := _enemy()
	await physics_frames(1)
	await _guarding(e)
	e.facing = Vector3(0, 0, 1)
	var hp := e.health
	assert_true(e.take_hit(_hit(e, 10.0, Hit.Kind.LIGHT, false)), "lands from behind")
	assert_near(hp - e.health, 10.0, 0.01, "full damage")
	assert_false(e.is_guarding(), "guard dropped")


func test_heavy_hit_breaks_guard() -> void:
	var e := _enemy()
	await physics_frames(1)
	await _guarding(e)
	e.facing = Vector3(0, 0, 1)
	var broke := []
	e.guard_broken.connect(func(_en: Enemy) -> void: broke.append(true))
	assert_true(e.take_hit(_hit(e, 12.0, Hit.Kind.HEAVY)), "heavy lands")
	assert_eq(broke.size(), 1, "guard_broken signal")
	assert_eq(e.state, Enemy.State.STAGGER, "staggered")
	assert_true(e._t <= -Enemy.GUARD_BREAK_STUN + 0.05, "long stagger")
	assert_false(e._ward.visible, "ward gone")


func test_soak_runs_out() -> void:
	var e := _enemy()
	await physics_frames(1)
	await _guarding(e)
	e.facing = Vector3(0, 0, 1)
	var blocked := 0
	for i in 10:
		if not e.is_guarding():
			break
		if not e.take_hit(_hit(e, 8.0)):
			blocked += 1
	assert_true(blocked >= 1 and blocked < 10, "a few blows blocked, then broken (%d)" % blocked)
	assert_false(e.is_guarding(), "guard broken by the soak")


func test_guard_ends_and_cooldown_applies() -> void:
	var e := _enemy()
	await physics_frames(1)
	await _guarding(e)
	await get_tree().create_timer(Enemy.GUARD_TIME + 0.3).timeout
	assert_false(e.is_guarding(), "guard ends")
	e.take_hit(_hit(e, 1.0))
	await physics_frames(40)
	assert_false(e.is_guarding(), "no new guard during the cooldown")
