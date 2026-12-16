extends TestCase
## Test swimming and climbing: floating at the surface, slower swimming,
## sprint-swimming burning stamina, hopping out; grabbing a wall, climbing
## up, mantling over the top, letting go when stamina runs out, kicking
## off; and that attacks, dodges and powers are off meanwhile.

var _root: Node3D


func before_each() -> void:
	Campaign.new_campaign()
	_root = Node3D.new()
	add_child(_root)


func after_each() -> void:
	if is_instance_valid(_root):
		_root.queue_free()
	Campaign.new_campaign()
	await frames(2)


func _box(center: Vector3, size: Vector3) -> void:
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	cs.shape = bs
	body.add_child(cs)
	body.position = center
	_root.add_child(body)


func _player(at: Vector3) -> Player:
	var p := Player.new()
	p.add_to_group("player")
	_root.add_child(p)
	p.global_position = at
	return p


## A pool: floor at y=-4, water surface at y=0, banks around it at y=0.
func _pool() -> WaterVolume:
	_box(Vector3(0, -4.5, 0), Vector3(40, 1, 40))
	var w := WaterVolume.make(Vector3(0, -2, 0), Vector3(12, 4, 12))
	_root.add_child(w)
	return w


func test_swim_floats_at_surface_and_is_slower() -> void:
	var w := _pool()
	var p := _player(Vector3(0, -0.5, 0))
	await physics_frames(60)
	assert_true(p.traversal.swimming, "deep water: swimming")
	assert_true(p.traversal.busy())
	assert_near(p.global_position.y, w.surface - PlayerTraversal.FLOAT_DEPTH, 0.2, "floats near the surface")
	p.move_override = Vector2(1, 0)
	await physics_frames(40)
	var v := Vector2(p.velocity.x, p.velocity.z).length()
	assert_near(v, PlayerTraversal.SWIM_SPEED, 0.3, "swims at swim speed")
	assert_true(v < Player.JOG_SPEED, "slower than jogging")


func test_sprint_swim_drains_stamina_and_jump_hops_out() -> void:
	var w := _pool()
	var p := _player(Vector3(0, -0.5, 0))
	await physics_frames(60)
	p.sprint_toggled = true
	p.move_override = Vector2(1, 0)
	var before := p.stats.stamina
	await physics_frames(30)
	assert_true(p.stats.stamina < before, "sprint-swimming costs stamina")
	assert_true(Vector2(p.velocity.x, p.velocity.z).length() > PlayerTraversal.SWIM_SPEED + 0.5, "faster")
	p.move_override = Vector2.ZERO
	p.sprint_toggled = false
	await physics_frames(20)
	p.request_jump()
	await physics_frames(4)
	assert_true(p.global_position.y > w.surface - PlayerTraversal.FLOAT_DEPTH + 0.3, "hop rises out of the water")


func test_no_combat_while_swimming() -> void:
	_pool()
	var p := _player(Vector3(0, -0.5, 0))
	await physics_frames(60)
	assert_true(p.traversal.busy())
	p.request_dodge()
	assert_eq(p._dodge_time, 0.0, "no dodge in water")
	assert_true(p.traversal.diving, "DODGE in water dives instead (P1)")
	p.combat.request_attack()
	await physics_frames(2)
	assert_false(p.combat.is_attacking(), "no attack in water")
	assert_false(p.blink.try_activate(), "no Blink in water")


func test_shallow_water_is_walked() -> void:
	_box(Vector3(0, -0.5, 0), Vector3(40, 1, 40))
	_root.add_child(WaterVolume.make(Vector3(0, 0.3, 0), Vector3(12, 0.6, 12)))
	var p := _player(Vector3(0, 0.1, 0))
	await physics_frames(30)
	assert_false(p.traversal.swimming, "knee-deep: walking")
	assert_true(p.is_on_floor())


## A wall 4 m tall whose face is at z=-3, facing +Z, with ivy on it.
func _wall() -> ClimbSurface:
	_box(Vector3(0, -0.5, 0), Vector3(40, 1, 40))
	_box(Vector3(0, 2, -4), Vector3(6, 4, 2))
	var c := ClimbSurface.make(Vector3(0, 0, -3), 3.0, 4.0, Vector3(0, 0, 1))
	_root.add_child(c)
	return c


func test_climb_up_and_mantle() -> void:
	var c := _wall()
	assert_near(c.top, 4.0, 0.05, "top edge")
	var p := _player(Vector3(0, 0.1, -1.5))
	await physics_frames(10)
	p.move_override = Vector2(0, -1)    # push into the wall (-Z)
	var grabbed := false
	var top_reached := false
	for i in 300:
		await physics_frames(1)
		if p.traversal.climbing:
			grabbed = true
		if grabbed and p.global_position.y > 3.8 and p.is_on_floor():
			top_reached = true
			break
	assert_true(grabbed, "pushing into ivy grabs it")
	assert_true(top_reached, "climbs and mantles onto the top (y=%.2f)" % p.global_position.y)
	assert_true(p.global_position.z < -3.0, "stands on the wall top")


func test_grip_gives_out_and_jump_kicks_off() -> void:
	_wall()
	var p := _player(Vector3(0, 0.1, -1.5))
	await physics_frames(10)
	p.move_override = Vector2(0, -1)
	for i in 60:
		await physics_frames(1)
		if p.traversal.climbing:
			break
	assert_true(p.traversal.climbing != null)
	assert_false(p.request_dodge(), "no dodge on a wall")
	p.request_jump()
	await physics_frames(3)
	assert_true(p.traversal.climbing == null, "jump lets go")
	assert_true(p.velocity.z > 0.0, "kicks away from the wall")
	# grip: drain stamina to empty while climbing
	p.move_override = Vector2.ZERO
	await physics_frames(60)
	p.global_position = Vector3(0, 0.1, -2.5)
	p.move_override = Vector2(0, -1)
	for i in 60:
		await physics_frames(1)
		if p.traversal.climbing:
			break
	assert_true(p.traversal.climbing != null, "grabbed again")
	p.stats.drain_stamina(p.stats.stamina)
	await physics_frames(3)
	assert_true(p.traversal.climbing == null, "empty stamina lets go")
