extends TestCase
## What the ground does to a vehicle and the vehicle to the ground: grip,
## braking, sinking, dust, clods and tracks; and its sounds are there.

var c: Offroader
var plate: StaticBody3D


func after_each() -> void:
	for n: Node in [c, plate]:
		if is_instance_valid(n):
			if n is Offroader and (n as Offroader).driver:
				(n as Offroader).driver.free()
			n.free()
	Weather.set_wetness(0.0)


func _car(kind: String, ground: StringName) -> void:
	plate = StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(2000, 2, 2000)
	cs.shape = box
	cs.position.y = -1.0
	plate.add_child(cs)
	add_child(plate)
	c = Car.make(kind) as Offroader
	c.bench_ground = ground
	add_child(c)
	c.global_position = Vector3(0, c.ride + 0.1, 0)
	c.driver = Player.new()
	await physics_frames(30)
	c.drive.running = true
	c._starting = 0.0


func _speed(v: float) -> void:
	c.drive_input(1.0, 0.0, false)
	var n := 0
	while c.forward_speed() < v and n < 1500:
		n += 1
		await physics_frames(1)


func _stop() -> float:
	var from := c.global_position
	var n := 0
	while c.forward_speed() > 0.7 and n < 900:
		n += 1
		c.drive_input(-1.0, 0.0, false)
		await physics_frames(1)
	return c.global_position.distance_to(from)


## It once stopped as short in snow as on a road and cornered at twice its
## weight on both.
func test_snow_is_slippery_to_stop_and_to_turn_on() -> void:
	var stop := {}
	var turn := {}
	for g: StringName in [&"road", &"snow"]:
		await _car("offroader", g)
		await _speed(12.0)
		stop[g] = await _stop()
		await _speed(10.0)
		var most := 0.0
		for i in 150:
			c.drive_input(0.4, 1.0, false)
			await physics_frames(1)
			if i > 60:
				most = maxf(most, absf(c.angular_velocity.y) * c.linear_velocity.length() / 9.8)
		turn[g] = most
		assert_true(c.global_basis.y.y > 0.95, "on its wheels on %s" % g)
		after_each()
	assert_true(stop[&"snow"] > stop[&"road"] * 1.35, "stops in %.0f m on snow, %.0f m on a road" % [stop[&"snow"], stop[&"road"]])
	assert_true(turn[&"road"] < 1.2, "no more than a tyre holds (%.2f g)" % turn[&"road"])
	assert_true(turn[&"snow"] < turn[&"road"] * 0.6, "%.2f g on snow, %.2f g on a road" % [turn[&"snow"], turn[&"road"]])


func test_the_loaded_truck_is_the_slow_one_and_the_body_leans() -> void:
	var t := {}
	for k: String in ["pickup", "truck"]:
		await _car(k, &"road")
		c.drive_input(1.0, 0.0, false)
		var n := 0
		while c.forward_speed() < 12.0 and n < 1500:
			n += 1
			await physics_frames(1)
		t[k] = n / 60.0
		var lean := 0.0
		for i in 120:
			c.drive_input(0.3, 1.0, false)
			await physics_frames(1)
			lean = maxf(lean, rad_to_deg(asin(clampf(absf(c.global_basis.x.y), 0.0, 1.0))))
		assert_between(lean, 2.0, 12.0, "%s leans %.1f degrees in a bend" % [k, lean])
		after_each()
	assert_true(t["truck"] > t["pickup"] * 1.5, "truck %.1f s, pickup %.1f s" % [t["truck"], t["pickup"]])


func test_wheels_sink_when_slow_and_ride_over_when_fast() -> void:
	assert_eq(TyreGrip.sink(&"road", 0.0, 1.0), 0.0)
	assert_true(TyreGrip.sink(&"mud", 0.0, 0.0) > TyreGrip.sink(&"mud", 12.0, 0.0) * 2.0)
	assert_true(TyreGrip.sink(&"mud", 0.0, 1.0) > TyreGrip.sink(&"mud", 0.0, 0.0), "a spinning wheel digs")
	assert_eq(TyreGrip.wetted(&"dust", 1.0), &"mud", "rain makes mud of dry ground")
	assert_eq(TyreGrip.wetted(&"road", 1.0), &"road")
	assert_eq(TyreGrip.dust_of(&"dust", 1.0), 0.0, "and no dust flies in it")


func test_dust_flies_on_dry_ground_clods_in_mud_and_none_from_a_parked_one() -> void:
	var cam := Camera3D.new()
	add_child(cam)
	cam.current = true
	for g: Array in [[&"dust", true, false], [&"rock", true, false], [&"mud", true, true], [&"snow", true, true]]:
		await _car("pickup", g[0])
		await physics_frames(15)
		assert_false(c.spray.dust[0].emitting or c.spray.clods[0].emitting, "standing, nothing on %s" % g[0])
		await _speed(9.0)
		await physics_frames(10)
		assert_eq(c.spray.dust[0].emitting, g[1], "dust on %s" % g[0])
		assert_true(c.spray.clods[0].emitting or not g[2], "clods on %s" % g[0])
		var laid := TyreTracks.of(self).laid
		assert_true(laid > 10 or g[0] == &"rock", "tracks on %s (%d)" % [g[0], laid])
		after_each()
		TyreTracks.of(self).free()
	cam.free()


func test_tracks_are_one_ring_that_never_grows() -> void:
	var t := TyreTracks.new()
	add_child(t)
	assert_false(t.lay(Vector3.ZERO, Vector3(0, 0, -0.7), Vector3.UP, &"rock"), "none on rock")
	assert_false(t.lay(Vector3.ZERO, Vector3(0, 0, -50.0), Vector3.UP, &"mud"), "none across a jump")
	for i in TyreTracks.MOST + 25:
		assert_true(t.lay(Vector3(0, 0, -0.7 * i), Vector3(0, 0, -0.7 * (i + 1)), Vector3.UP, &"mud"))
	assert_eq(t.multimesh.instance_count, TyreTracks.MOST)
	assert_eq(t.multimesh.visible_instance_count, TyreTracks.MOST)
	t.free()


func test_low_range_comes_in_when_it_labours_and_goes_out_again() -> void:
	var d := Drivetrain.new()
	d.running = true
	for i in 60:
		d.step(1.0 / 60.0, 1.0, 0.1, false)
	assert_true(d.in_low(), "held on a slope")
	var strong := d.step(1.0 / 60.0, 1.0, 0.5, false)
	for i in 120:
		d.step(1.0 / 60.0, 1.0, 6.0, false)
	assert_false(d.in_low(), "away again")
	assert_true(strong > 340.0 * 3.9 * 4.1 / 0.405, "it pulls harder than first gear can (%.0f N)" % strong)


func test_every_vehicle_sound_is_there_and_loops_where_it_must() -> void:
	for id in CarVoice.files():
		var s := Sfx.stream(id) as AudioStreamWAV
		assert_true(s != null, str(id))
		if s and String(id).ends_with("_loop"):
			assert_eq(s.loop_mode, AudioStreamWAV.LOOP_FORWARD, str(id))
	await _car("truck", &"road")
	assert_eq(c.voice.word("start"), &"diesel_start")
