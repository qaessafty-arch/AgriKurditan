extends TestCase
## Rojan, S4 (docs/ROJAN_SLICE.md): the hill citadel. Its plan rings the
## hilltop with towers and puts the gate toward the village; the gateway is
## open and the walls are not; the stair climbs to the wall-walk in steps a
## player can take; in the map it stands on its levelled hill with houses
## inside and a walkable way down to the village.

var rj: Rojan
var ct: Node3D


func before_each() -> void:
	Campaign.new_campaign()


func after_each() -> void:
	if is_instance_valid(rj):
		rj.queue_free()
	rj = null
	if is_instance_valid(ct):
		ct.queue_free()
	ct = null
	get_tree().paused = false
	await frames(2)


func _hit(from: Vector3, to: Vector3) -> Dictionary:
	var q := PhysicsRayQueryParameters3D.create(from, to)
	return ct.get_world_3d().direct_space_state.intersect_ray(q)


func test_the_plan_rings_the_hill_and_the_gate_looks_at_the_village() -> void:
	var toward := Vector2(0.55, -0.83).normalized()
	var plan := RojanCitadel.layout(toward, 3)
	assert_eq((plan.towers as Array).size(), RojanCitadel.TOWERS, "seven towers")
	assert_eq((plan.walls as Array).size(), RojanCitadel.TOWERS, "a wall between each pair")
	for t: Vector2 in plan.towers:
		assert_near(t.length(), RojanCitadel.RADIUS, RojanCitadel.RADIUS * 0.09, "a tower on the ring")
	var g: Vector2 = plan.gate
	assert_true(g.normalized().dot(toward) > 0.9, "the gate faces the village")
	assert_eq(RojanCitadel.layout(toward, 3), plan, "the same seed, the same citadel")


func test_the_gate_is_open_the_walls_are_not_and_the_stair_climbs() -> void:
	ct = RojanCitadel.build(Vector2(0, 1), 3)
	add_child(ct)
	await physics_frames(4)
	var g: Vector3 = ct.get_meta("gate")
	var out := Vector3(g.x, 0, g.z).normalized()
	assert_true(_hit(g + out * 4.0 + Vector3.UP * 1.5, g - out * 4.0 + Vector3.UP * 1.5).is_empty(), "a ray through the gateway meets nothing")
	var plan := RojanCitadel.layout(Vector2(0, 1), 3)
	var w: Array = (plan.walls as Array)[1]
	var mid: Vector2 = ((w[0] as Vector2) + (w[1] as Vector2)) * 0.5
	var m3 := Vector3(mid.x, 2.0, mid.y)
	assert_false(_hit(m3 * 1.2, m3 * 0.8).is_empty(), "a ray through a wall is stopped")
	# the stair: from the plateau, each tread no more than one rise above the last
	var top: Vector3 = ct.get_meta("stair")
	assert_near(top.y, RojanCitadel.WALL_H, 0.05, "the stair reaches the wall-walk")
	var sw: Array = (plan.walls as Array)[plan.stair_wall]
	var dir := ((sw[1] as Vector2) - (sw[0] as Vector2)).normalized()
	var last := 0.0
	var steps := 0
	for i in int(ceil(RojanCitadel.WALL_H / RojanCitadel.STAIR_RISE)):
		var p := Vector3(top.x, 0, top.z) - Vector3(dir.x, 0, dir.y) * (RojanCitadel.STAIR_RUN * (i))
		var hit := _hit(p + Vector3.UP * 12.0, p + Vector3.DOWN)
		if hit.is_empty():
			break
		var y: float = (hit.position as Vector3).y
		if i > 0:
			assert_true(last - y <= RojanCitadel.STAIR_RISE + 0.02, "tread %d is one step below the next (%.2f)" % [i, last - y])
		last = y
		steps += 1
	assert_true(steps >= 25, "a long flight of treads (got %d)" % steps)
	# the wall-walk is there to stand on beside the top tread
	var wt := _hit(top + Vector3(0, 4, 0) + Vector3(dir.x, 0, dir.y) * RojanCitadel.STAIR_RUN, top + Vector3.DOWN * 0.5)
	assert_false(wt.is_empty(), "the stair's top meets something to stand on")


func test_the_citadel_stands_on_its_hill_above_the_village() -> void:
	rj = (load(Rojan.SCENE_PATH) as PackedScene).instantiate()
	add_child(rj)
	await physics_frames(30)
	var s := rj.settlements
	assert_true(s.citadel != null, "the citadel is built")
	var c: Vector2 = RojanTerrain.PLACES.hill_citadel.at
	var v: Vector2 = RojanTerrain.PLACES.old_village.at
	var hc := rj.terrain.height(c.x, c.y)
	assert_true(hc - rj.terrain.height(v.x, v.y) > 25.0, "it stands well above the village (%.1f m)" % (hc - rj.terrain.height(v.x, v.y)))
	var inside := 0
	for b in s.buildings:
		var p := Vector2(b.position.x, b.position.z)
		if p.distance_to(c) < RojanCitadel.RADIUS:
			inside += 1
			var size: Vector3 = b.get_meta("size")
			assert_true(p.distance_to(c) + maxf(size.x, size.y) * 0.75 < RojanCitadel.RADIUS * 0.92 - RojanCitadel.WALL_T, "%s keeps inside the walls" % b.name)
	assert_true(inside >= 5, "houses inside (got %d)" % inside)
	var road := s.get_node_or_null("Paths_citadel_road")
	assert_true(road != null and int(road.get_meta("stones")) > 150, "a stone road runs down to the village")
	# the way down is walkable: the ground never steeper than 40 degrees
	var g3: Vector3 = s.citadel.transform * (s.citadel.get_meta("gate") as Vector3)
	var a := Vector2(g3.x, g3.z)
	# (what is underfoot: the ramp where it stands, else the ground)
	var space := rj.get_world_3d().direct_space_state
	var under := func(p: Vector2) -> float:
		var y := rj.terrain.height(p.x, p.y)
		var q := PhysicsRayQueryParameters3D.create(Vector3(p.x, y + 15.0, p.y), Vector3(p.x, y - 0.2, p.y))
		var hit := space.intersect_ray(q)
		return maxf(y, (hit.position as Vector3).y) if not hit.is_empty() else y
	var steepest := 0.0
	var dir := (v - a).normalized()
	var n := int(a.distance_to(v) / 2.0)
	for i in n:
		var p := a + dir * (i * 2.0 + 1.0)
		var q := p + dir * 2.0
		var rise := absf(float(under.call(q)) - float(under.call(p))) / 2.0
		if rise >= tan(deg_to_rad(40.0)):
			print("  too steep %.0f m from the square, %.1f to %.1f (ground %.1f)" % [q.distance_to(v), under.call(p), under.call(q), rj.terrain.height(q.x, q.y)])
		steepest = maxf(steepest, rise)
	assert_true(steepest < tan(deg_to_rad(40.0)), "the way down is walkable (steepest %.0f deg)" % rad_to_deg(atan(steepest)))
	assert_eq(rj.terrain.place_at(c), "hill_citadel", "the hilltop is its place")
