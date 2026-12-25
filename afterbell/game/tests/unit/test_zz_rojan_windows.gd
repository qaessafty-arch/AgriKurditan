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


func test_the_windows_behind_are_real_openings_with_a_pane() -> void:
	var root := await _build("plaster", 7.0, 5.0, 3.0, "hall")
	var mesh: ArrayMesh = (root.get_node("Mesh") as MeshInstance3D).mesh
	var panes := 0
	var behind := 0
	for s in mesh.get_surface_count():
		var m := mesh.surface_get_material(s) as ShaderMaterial
		if m == null or not m.get_shader_parameter("timber"):
			continue
		var a := mesh.surface_get_arrays(s)
		for i in (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size():
			if (a[Mesh.ARRAY_COLOR][i] as Color).a < 0.75:
				panes += 1
				behind += int((a[Mesh.ARRAY_VERTEX][i] as Vector3).z < -1.0)
	assert_true(panes >= 24 * 4, "a pane in every window (%d corners)" % panes)
	assert_true(behind >= 24, "also behind the house")


func test_lamplight_shows_after_dark_only() -> void:
	var m := RojanSurfaces.surface("wood") as ShaderMaterial
	RojanSurfaces.set_night(RojanLight.at(12.0, "clear").dark)
	assert_eq(float(m.get_shader_parameter("night")), 0.0, "dark windows at noon")
	RojanSurfaces.set_night(RojanLight.at(23.0, "clear").dark)
	assert_true(float(m.get_shader_parameter("night")) > 0.9, "lit at night")
	RojanSurfaces.set_night(0.0)


func test_a_house_stays_within_its_triangles() -> void:
	for plan: String in ["hall", "two_room", "yard"]:
		var root := RojanHouse.build("plaster", 8.5, 7.0, 3.2, 5, plan, {"upper": 1.0, "stair": 1.0})
		var mesh: ArrayMesh = (root.get_node("Mesh") as MeshInstance3D).mesh
		var tris := 0
		for s in mesh.get_surface_count():
			tris += mesh.surface_get_array_index_len(s) / 3
		print("    %s: %d triangles" % [plan, tris])
		assert_true(tris <= 8000, "%s: %d triangles" % [plan, tris])
		root.free()
