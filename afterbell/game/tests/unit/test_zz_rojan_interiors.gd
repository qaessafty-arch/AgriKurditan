extends TestCase
## Rojan, architecture kit (S3, docs/ROJAN_SLICE.md): the house plans have
## doorways you can walk through, walls you cannot, a partition with its
## own doorway, and a yard with a gate. Checked with physics rays, so the
## collision is what the player meets.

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


func test_the_doorway_is_open_and_the_wall_is_not() -> void:
	var root := await _build("stone", 6.0, 5.0, 3.0, "hall")
	var door: Vector3 = root.get_meta("door")
	assert_false(_hit(door + Vector3(0, 1.0, 3.0), door + Vector3(0, 1.0, -0.5)), "a ray through the doorway meets nothing")
	var wall := door + Vector3(-1.6, 0.0, 0.0)
	assert_true(_hit(wall + Vector3(0, 1.0, 3.0), wall + Vector3(0, 1.0, -0.5)), "a ray through the wall beside the door is stopped")


func test_a_two_room_house_has_a_doorway_between_its_rooms() -> void:
	var root := await _build("stone", 6.0, 7.0, 3.0, "two_room")
	var px: float = (root.get_meta("partition") as Vector3).x
	assert_false(_hit(Vector3(px, 1.0, 1.5), Vector3(px, 1.0, -1.5)), "the partition's doorway is open")
	var x := px + 0.9 if px + 0.9 < 3.0 - 0.5 else px - 0.9
	assert_true(_hit(Vector3(x, 1.0, 1.5), Vector3(x, 1.0, -1.5)), "the partition beside its doorway is solid")


func test_a_yard_has_a_gate_and_walls() -> void:
	var root := await _build("stone", 6.0, 5.0, 3.0, "yard")
	var gate: Vector3 = root.get_meta("gate")
	assert_false(_hit(gate + Vector3(0, 1.0, 3.0), gate + Vector3(0, 1.0, -0.5)), "a ray through the gate meets nothing")
	var wall := gate + Vector3(1.6, 0.0, 0.0)
	assert_true(_hit(wall + Vector3(0, 1.0, 3.0), wall + Vector3(0, 1.0, -0.5)), "the yard wall beside the gate stops a ray")


func test_a_room_has_a_floor_and_fittings() -> void:
	var root := await _build("plaster", 6.0, 6.0, 3.0, "hall")
	var meshes := root.find_children("Mesh", "MeshInstance3D", true, false)
	assert_true(meshes.size() == 1, "one mesh per house")
	var mesh := meshes[0] as MeshInstance3D
	var surfaces := mesh.mesh.get_surface_count()
	assert_true(surfaces >= 4, "the house has its walls, roof, floor and fittings (got %d surfaces)" % surfaces)
	assert_true(_hit(Vector3(0, 0.5, 0.0), Vector3(0, -2.0, 0.0)), "the floor is solid under the room")
