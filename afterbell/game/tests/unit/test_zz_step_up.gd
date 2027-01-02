extends TestCase
## StepUp: on to a doorstep without a jump, not on to a wall.

var land: Node3D


func _walk_at(high: float, step: float) -> float:
	land = Node3D.new()
	add_child(land)
	_box(Vector3(20, 1, 20), Vector3(0, -0.5, 0))
	_box(Vector3(6, high, 6), Vector3(0, high * 0.5, -5))
	var p := Player.new()
	p.peaceful = true
	land.add_child(p)
	p.step_height = step
	p.global_position = Vector3(0, 0.05, 0)
	await physics_frames(10)
	Input.action_press(InputActions.MOVE_FORWARD)
	var top := 0.0
	for i in 90:
		await physics_frames(1)
		top = maxf(top, p.global_position.y)
	Input.action_release(InputActions.MOVE_FORWARD)
	var ends := p.global_position.y
	await physics_frames(30)
	assert_true(absf(p.model.position.y) < 0.05, "the body has come up after the feet")
	land.queue_free()
	await frames(2)
	assert_true(top < ends + 0.06, "no hop on the way")
	return ends


func _box(size: Vector3, at: Vector3) -> void:
	var b := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = size
	cs.shape = s
	b.add_child(cs)
	b.position = at
	land.add_child(b)


func test_a_doorstep_is_walked_on_to() -> void:
	assert_near(await _walk_at(0.40, 0.45), 0.40, 0.05, "on the step")


func test_a_wall_is_not() -> void:
	assert_near(await _walk_at(0.70, 0.45), 0.0, 0.05, "still before the wall")


func test_nothing_changes_where_it_is_off() -> void:
	assert_near(await _walk_at(0.30, 0.0), 0.0, 0.05, "as in Rojan")
