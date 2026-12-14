extends TestCase
## The player must never pass through walls, props or buildings.

var player: Player


func before_each() -> void:
	player = Player.new()
	add_child(player)


func after_each() -> void:
	player.queue_free()
	for c in get_children():
		c.queue_free()


func _wall(rect: Rect2) -> void:
	var body := StaticBody2D.new()
	add_child(body)
	Prop.add_shape(body, {"rect": [rect.position.x, rect.position.y, rect.size.x, rect.size.y]})


func test_blocked_by_wall() -> void:
	_wall(Rect2(100, -200, 40, 400))
	player.run_override = true
	player.input_override = Vector2.RIGHT
	await physics_frames(90)
	assert_true(player.global_position.x < 100.0 - 10.0, "stopped before wall at x=%.1f" % player.global_position.x)
	assert_true(player.global_position.x > 70.0, "reached the wall")


func test_slides_along_wall() -> void:
	_wall(Rect2(60, -400, 40, 800))
	player.input_override = Vector2(1, 1).normalized()
	await physics_frames(60)
	assert_true(player.global_position.y > 60.0, "slid down along the wall: %.1f" % player.global_position.y)
	assert_true(player.global_position.x < 60.0, "did not enter wall")


func test_blocked_by_prop_footprint() -> void:
	var bench := Prop.create("bench")
	bench.position = Vector2(0, -60)
	add_child(bench)
	player.input_override = Vector2.UP
	await physics_frames(60)
	# bench footprint bottom edge at y = -60 - 6 = -66
	assert_true(player.global_position.y > -66.0, "stopped below the bench at y=%.1f" % player.global_position.y)


func test_blocked_by_building() -> void:
	var b := Building.create("gym", Assets.buildings["gym"])
	b.position = Vector2(-200, -40)
	add_child(b)
	player.run_override = true
	player.input_override = Vector2.UP
	await physics_frames(90)
	assert_true(player.global_position.y > -40.0, "stayed in front of the building: %.1f" % player.global_position.y)


func test_fast_motion_does_not_tunnel() -> void:
	_wall(Rect2(80, -100, 8, 200))  # thin wall
	player.run_override = true
	player.input_override = Vector2.RIGHT
	await physics_frames(120)
	assert_true(player.global_position.x < 80.0, "no tunnelling through thin wall")
