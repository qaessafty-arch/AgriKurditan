extends TestCase
## The motor boat (F111): it floats at its mooring, lifts and then planes,
## turns the way the wheel is turned, goes no further than the shore, lets
## people out onto the jetty and in from the water, and is kept and shown to
## friends as the vehicles are.

var t: RojanTerrain
var c: Speedboat
var p: Player


func before_each() -> void:
	Campaign.new_campaign()
	if t == null:
		t = RojanTerrain.new()
	RideMount.terrain = t
	RideMount.surface_of = Callable()
	c = Car.make("speedboat") as Speedboat
	add_child(c)
	c.moor(Speedboat.mooring().origin, Speedboat.mooring().basis.get_euler().y)
	p = Player.new()
	add_child(p)
	p.global_position = c.global_position + Vector3(0, 0.4, 0)
	await physics_frames(4)


func after_each() -> void:
	RideMount.terrain = null
	for n: Node in [p, c]:
		if is_instance_valid(n):
			n.queue_free()
	await frames(2)


func _go(gas: float, helm: float, ticks: int) -> void:
	p.move_override = Vector2(helm, -gas)
	await physics_frames(ticks)


func _sit() -> void:
	assert_true(p.enter_vehicle(c), "somebody gets in")
	await physics_frames(100)
	assert_true(c.drive.running, "and the engine starts")


func test_it_lies_still_on_the_water_beside_the_jetty() -> void:
	var at := c.global_position
	await physics_frames(120)
	assert_near(c.global_position.y, t.lake2_level - Speedboat.LOW, 0.06, "afloat")
	assert_true(Vector2(c.global_position.x - at.x, c.global_position.z - at.z).length() < 0.15, "where it was moored")
	assert_true(c.global_basis.y.y > 0.99, "level")
	assert_false(c.aground)
	var j: Dictionary = RojanShore.jetties()[0]
	var row := RojanShore.mooring(j)
	assert_true(row.distance_to(Vector2(at.x, at.z)) > 2.6, "clear of the rowing boat")
	var from := Vector2(at.x, at.z) - (j.base as Vector2)
	assert_between(absf(from.dot((j.dir as Vector2).orthogonal())) - RojanShore.WIDE * 0.5 - SpeedboatShape.BEAM * 0.5, 0.1, 0.6, "alongside, not in it")


func test_it_lifts_its_bow_and_then_planes() -> void:
	assert_true(Speedboat.trim(5.0) > 0.10 and Speedboat.trim(15.0) < 0.05, "the hump, then the plane")
	await _sit()
	var bow := 0.0
	for i in 60:
		await _go(1.0, 0.0, 5)
		bow = maxf(bow, -c.global_basis.z.y)
	assert_true(bow > 0.07, "the bow comes up (%.2f)" % bow)
	assert_between(c.forward_speed(), 9.0, 16.0, "at speed")
	assert_true(-c.global_basis.z.y < bow * 0.75, "and settles (%.2f)" % -c.global_basis.z.y)
	assert_true(c.global_position.y > t.lake2_level - Speedboat.LOW + 0.03, "it rides higher than at rest")
	var v := c.forward_speed()
	await _go(0.0, 0.0, 150)
	assert_true(c.forward_speed() < v * 0.6, "the water slows it when the lever is back")
	await _go(-1.0, 0.0, 360)
	assert_between(c.forward_speed(), -7.0, -1.0, "and it goes astern")


func test_it_turns_the_way_the_wheel_is_turned_and_leans_in() -> void:
	assert_true(Speedboat.turning(1.0, 8.0, 1.0) > 0.0 and Speedboat.turning(1.0, -4.0, -1.0) < 0.0, "astern the other way")
	await _sit()
	await _go(1.0, 0.0, 200)
	var was := c.global_rotation.y
	await _go(0.8, 1.0, 45)
	assert_true(angle_difference(was, c.global_rotation.y) < -0.2, "to the right")
	assert_true(c.global_basis.x.y < -0.04, "leaning into it (%.2f)" % c.global_basis.x.y)


func test_the_shore_stops_it() -> void:
	await _sit()
	c.global_rotation.y += PI
	c.linear_velocity = Vector3.ZERO
	for i in 40:
		await _go(1.0, 0.0, 20)
		var q := Vector2(c.global_position.x, c.global_position.z)
		assert_true(RojanLake.off(q) < 0.0, "it never drives up the beach")
		if c.aground:
			break
	assert_true(c.aground, "it runs aground")
	await _go(0.0, 0.0, 200)
	assert_true(Speedboat.depth_at(Vector2(c.global_position.x, c.global_position.z)) > 0.25, "and floats off again")
	assert_true(c.global_basis.y.y > 0.9, "upright")


func test_out_onto_the_jetty_or_over_the_side_and_in_from_the_water() -> void:
	await _sit()
	assert_true(p.exit_vehicle(), "over the side where there is no jetty")
	assert_true(p.global_position.y < t.lake2_level + 0.2, "into the water")
	assert_true(absf(c.to_local(p.global_position).x) > 1.2, "beside it")
	p.traversal.swimming = true
	assert_true(p.enter_vehicle(c), "a swimmer gets back in")
	assert_false(p.traversal.swimming)
	var planks := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.9, 0.16, 8.0)
	cs.shape = box
	planks.add_child(cs)
	add_child(planks)
	planks.global_transform = c.global_transform * Transform3D(Basis.IDENTITY, Vector3(-2.4, 0.5, 0))
	await physics_frames(3)
	assert_true(p.exit_vehicle())
	assert_between(p.global_position.y, t.lake2_level + 0.4, t.lake2_level + 0.9, "up onto the planks")
	planks.queue_free()


func test_four_seats_on_its_floor() -> void:
	var seen: Array[Vector3] = []
	for i in 4:
		var at := c.global_transform.affine_inverse() * c.place(i).origin
		assert_true(absf(at.x) < 0.7 and absf(at.z) < 2.0, "place %d is inside" % i)
		assert_near(at.y + SeatFeet.FLOOR, SpeedboatShape.FLOOR, 0.01, "feet on the floor")
		for o in seen:
			assert_true(o.distance_to(at) > 0.8, "nobody in another's lap")
		seen.append(at)
	assert_true(c.wheel_plane().origin.distance_to(c.global_transform * SpeedboatShape.HUB) < 0.01, "the hands find the wheel")


func test_the_panel_and_a_save_know_it() -> void:
	var h := c.hud_state(5.0)
	assert_eq(h.title, "Motor boat")
	assert_true(h.boat and h.words.has("shoot"), "wheel and pedals")
	assert_false(h.words.has("jump"), "no handbrake")
	assert_true(RojanRides.parse({"speedboat": [-100.0, 30.0, 900.0, 0.0, 1.0]}) is Dictionary)
	for bad: Variant in [{"speedboat": [0.0]}, {"speedboat": [NAN, 0.0, 0.0, 0.0, 1.0]}, {"speedboat": [0.0, 0.0, 0.0, 0.0, 9.0]}, {"submarine": [0.0, 0.0, 0.0, 0.0, 1.0]}]:
		assert_eq(RojanRides.parse(bad), null, str(bad))
	c.moor(Vector3(1500, 0, 1500), 0.0)      # a save that puts it on dry land
	assert_true(Speedboat.depth_at(Vector2(c.global_position.x, c.global_position.z)) >= Speedboat.DRAUGHT, "it is at its mooring")


func test_a_friends_boat() -> void:
	assert_true(RemoteRide.fits("speedboat", "drive"))
	for bad: String in ["ground", "air", "leap", ""]:
		assert_false(RemoteRide.fits("speedboat", bad), bad)
	var r := RemotePlayer.new().setup(7, "Friend", 0, "peshmerga")
	add_child(r)
	r.set_state(Vector3.ZERO, 0.0, 0.0, true, 0.0, 1.0, Net.ROJAN)
	var at := c.global_position + Vector3(0, 0, 12)
	for i in 10:
		r.set_mount("speedboat", "drive", at + Vector3(i * 0.3, 0, 0), 0.0, 0.0, 0.0)
		await frames(2)
	assert_true(r.ride.node is Speedboat)
	assert_false((r.ride.node as Speedboat).can_enter(), "it is theirs")
	assert_true(r.global_position.distance_to(r.ride.node.global_position) < 1.5, "they sit in it")
	r.queue_free()
	await frames(2)


func test_what_it_costs_to_draw() -> void:
	var tris := 0
	var draws := 0
	for mi: MeshInstance3D in c.model.find_children("*", "MeshInstance3D", true, false):
		draws += mi.mesh.get_surface_count()
		for i in mi.mesh.get_surface_count():
			var a := mi.mesh.surface_get_arrays(i)
			tris += (a[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
	assert_true(tris < 14000 and draws <= 26, "%d triangles, %d draws" % [tris, draws])


func test_the_hull_faces_outward() -> void:
	var hull: ArrayMesh = SpeedboatShape.parts().hull
	for i in hull.get_surface_count():
		if hull.surface_get_material(i).resource_name != "bottom":
			continue
		var a := hull.surface_get_arrays(i)
		var wrong := 0
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
		for k in 4 * 25:
			if n[k].y > 0.05:
				wrong += 1
		assert_eq(wrong, 0, "the bottom looks down")
	var space := c.model.get_node("Hull") as MeshInstance3D
	var shape := space.mesh.create_trimesh_shape() as ConcavePolygonShape3D
	var f := shape.get_faces()
	var out := 0
	var back := 0
	for k in range(0, f.size(), 3):         # what is furthest out on each side must be seen from there
		var m := (f[k] + f[k + 1] + f[k + 2]) / 3.0
		if absf(m.x) > 0.95 and m.y > 0.05 and m.y < 0.5 and absf(m.z) < 1.0:
			var way := (f[k + 2] - f[k]).cross(f[k + 1] - f[k])
			if absf(way.normalized().x) > 0.7:
				if way.x * m.x > 0.0:
					out += 1
				else:
					back += 1
	assert_true(out > 20 and out > back, "the sides look outward (%d, %d)" % [out, back])


func test_no_lake_is_seen_inside_the_hull() -> void:
	var box := SpeedboatShape.lid().get_aabb()
	assert_true(SpeedboatShape.LID > Speedboat.LOW + 0.1 and SpeedboatShape.LID > SpeedboatShape.FLOOR, "the lid is over the lake and the floor")
	assert_true(SpeedboatShape.LID < SpeedboatShape.rail(0.3), "and under the sides")
	assert_true(box.size.x > 1.7 and box.size.z > 3.0, "it covers the inside (%s)" % box.size)
