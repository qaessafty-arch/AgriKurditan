extends TestCase
## Rojan, houses that look authentic (ROJAN_SLICE.md, progress section):
## the front windows are set back in the wall with a closed shutter, and
## they are solid; the doorway with its timber and leaf stays open. Checked
## with physics rays, so what the player meets is what is tested.

var house: Node3D


func after_each() -> void:
	if is_instance_valid(house):
		house.queue_free()
	house = null
	await frames(2)


func _build(kind: String, w: float, d: float, h: float, plan: String) -> Node3D:
	house = RojanHouse.build(kind, w, d, h, 77, plan)
	add_child(house)
	await physics_frames(4)
	return house


func _hit(from: Vector3, to: Vector3) -> bool:
	var q := PhysicsRayQueryParameters3D.create(from, to, 1)
	return not house.get_world_3d().direct_space_state.intersect_ray(q).is_empty()


func test_a_front_window_is_set_back_in_the_wall() -> void:
	var root := await _build("stone", 7.0, 5.0, 3.0, "hall")
	var windows: Array = root.get_meta("windows")
	assert_true(windows.size() >= 1, "a seven metre house has a front window")
	var front: float = (root.get_meta("door") as Vector3).z
	for win: Vector3 in windows:
		# the shutter sits inside the wall, between its outer and inner faces
		assert_true(win.z < front and win.z > front - RojanHouse.WALL, "the window's shutter is inside the wall (z %.2f)" % win.z)


func test_a_front_window_is_closed_to_the_player() -> void:
	var root := await _build("stone", 7.0, 5.0, 3.0, "hall")
	var windows: Array = root.get_meta("windows")
	for win: Vector3 in windows:
		assert_true(_hit(win + Vector3(0, 0, 3.0), win + Vector3(0, 0, -0.5)), "a ray through a window meets its shutter or wall")


func test_the_doorway_with_its_timber_is_still_open() -> void:
	var root := await _build("stone", 6.0, 5.0, 3.0, "hall")
	var door: Vector3 = root.get_meta("door")
	assert_false(_hit(door + Vector3(0, 1.0, 3.0), door + Vector3(0, 1.0, -0.5)), "a ray through the doorway meets nothing")
