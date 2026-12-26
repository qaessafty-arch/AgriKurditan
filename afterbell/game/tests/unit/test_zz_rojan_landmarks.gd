extends TestCase
## Fires, and the wells, camps and tall stones in the open land.

var rj: Rojan
var land: RojanTerrain


func after_each() -> void:
	if is_instance_valid(rj):
		rj.queue_free()
	rj = null
	get_tree().paused = false
	await frames(2)


func _towns() -> RojanSettlements:
	Campaign.new_campaign()
	rj = (load(Rojan.SCENE_PATH) as PackedScene).instantiate()
	add_child(rj)
	await physics_frames(10)
	land = rj.terrain
	return rj.settlements


func test_wells_camps_and_stones_stand_in_the_open() -> void:
	var s: RojanSettlements = await _towns()
	var l := s.landmarks
	for kind: Array in [["well", 5], ["camp", 8], ["stones", 6]]:
		var n := l.spots.filter(func(o: Array) -> bool: return o[0] == kind[0]).size()
		assert_true(n >= int(kind[1]), "%s: %d" % [kind[0], n])
	for o: Array in l.spots:
		var p: Vector2 = o[1]
		assert_true(land.river_distance(p) > 20.0 and land.road_distance(p) > 5.0, "%s is off the road and out of the water" % o[0])
		for id: String in RojanTerrain.PLACES:
			assert_true(p.distance_to(RojanTerrain.PLACES[id].at) > float(RojanTerrain.PLACES[id].radius), "%s is not in %s" % [o[0], id])
	var course := RaceRules.course(land)
	for i in course.size():
		var a: Vector2 = course[i].at
		var b: Vector2 = course[(i + 1) % course.size()].at
		for o: Array in l.spots:
			if o[0] != "camp":
				assert_true((o[1] as Vector2).distance_to(Geometry2D.get_closest_point_to_segment(o[1], a, b)) > 6.0, "%s is not on the race's course" % o[0])


func test_tall_stones_are_set_in_the_ground() -> void:
	var s: RojanSettlements = await _towns()
	var n := 0
	for st: Node in s.landmarks.get_children():
		if not st.has_meta(&"high"):
			continue
		n += 1
		var box: AABB = (st as MeshInstance3D).global_transform * (st as MeshInstance3D).get_aabb()
		var ground := land.height(box.get_center().x, box.get_center().z)
		assert_true(box.position.y < ground - 0.05, "its foot is in the ground")
		assert_true(box.end.y > ground + float(st.get_meta(&"high")) * 0.6, "and it stands up")
	assert_true(n >= 18, "%d stones" % n)


func test_every_fire_pit_burns() -> void:
	var s: RojanSettlements = await _towns()
	var pits := s.props.filter(func(p: Node3D) -> bool: return str(p.name).begins_with("stone_fire_pit") or (p as MeshInstance3D).mesh.resource_path.contains("stone_fire_pit")).size()
	var fires := s.get_children().filter(func(c: Node) -> bool: return c is RojanFire).size()
	assert_true(fires > 15 and fires >= pits, "%d fires, %d pits" % [fires, pits])


func test_firelight_is_for_the_night() -> void:
	for t in 40:
		assert_true(RojanFire.energy(t * 0.37, 1.0) > RojanFire.energy(t * 0.37, 0.0) * 3.0, "stronger in the dark")
		assert_true(RojanFire.energy(t * 0.37, 1.0) < 2.6, "and never a flash")
