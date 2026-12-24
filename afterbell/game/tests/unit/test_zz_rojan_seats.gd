extends TestCase
## Riding along in a friend's vehicle (F47): who is given a seat, what a
## client believes, and how a passenger sits, is carried and gets out.

const OK := {"drives": true, "busy": false, "alive": true, "same_side": true, "distance": 2.0, "speed": 0.0}

var nodes: Array[Node] = []


func after_each() -> void:
	for n in nodes:
		if is_instance_valid(n):
			n.queue_free()
	nodes.clear()
	await frames(2)


func _with(k: String, v: Variant) -> Dictionary:
	var d := OK.duplicate()
	d[k] = v
	return d


func test_the_host_gives_a_seat_only_when_it_may() -> void:
	var t := SeatTable.new()
	for bad: Dictionary in [{}, _with("drives", false), _with("busy", true), _with("alive", false), _with("same_side", false),
			_with("distance", 5.1), _with("distance", NAN), _with("speed", 9.0), _with("speed", NAN)]:
		assert_eq(t.ask(7, 1, bad), 0, str(bad))
	assert_eq(t.ask(7, 7, OK), 0, "not in one's own")
	assert_eq(t.ask(7, 1, OK), 1)
	assert_eq(t.ask(7, 1, OK), 0, "one seat each")
	assert_eq(t.ask(9, 7, OK), 0, "nobody rides with a passenger")
	assert_eq(t.ask(1, 9, OK), 0, "a driver with company stays with it")
	assert_eq(t.ask(8, 1, OK), 2)
	assert_eq(t.ask(9, 1, OK), 3)
	assert_eq(t.ask(10, 1, OK), 0, "full")
	assert_true(t.leave(8))
	assert_eq(t.ask(10, 1, OK), 2, "a seat left is free")
	assert_eq(SeatTable.unpack(t.pack()), t.rows, "the word sent is the word read")
	assert_true(t.empty(1) and t.rows.is_empty(), "the driver gone, all are out")


func test_a_clients_copy_leaves_out_nonsense() -> void:
	assert_eq(SeatTable.unpack(PackedInt32Array([5, 1, 9, 6, 1, 0, 7, 7, 1, 8, 1, 2, 4])), {8: [1, 2]})
	var long := PackedInt32Array()
	for i in 3000:
		long.append(i % 3 + 1)
	assert_true(SeatTable.unpack(long).size() <= 8)


func test_asks_are_counted() -> void:
	var p := {}
	var let := 0
	for i in 50:
		let += int(Net._asked_slowly(p, "seat_asks", Net.SEAT_ASKS_PER_SECOND))
	assert_eq(let, Net.SEAT_ASKS_PER_SECOND)


func _floor() -> void:
	var f := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	cs.shape = WorldBoundaryShape3D.new()
	f.add_child(cs)
	add_child(f)
	nodes.append(f)


func test_a_passenger_is_carried_and_gets_out_on_the_other_side() -> void:
	Campaign.new_campaign()
	RideMount.terrain = null
	_floor()
	for kind: String in Offroader.MADE:
		var c := Car.make(kind) as Offroader
		add_child(c)
		nodes.append(c)
		c.global_position = Vector3(0, 0.7, 0)
		var p := Player.new()
		add_child(p)
		nodes.append(p)
		p.global_position = Vector3(2.4, 0.1, 0)
		await physics_frames(40)
		assert_true(p.seat.ride(c, 1), "in beside the driver")
		assert_false(p.enter_vehicle(c), "not also behind the wheel")
		await physics_frames(50)
		var own := c.global_transform.affine_inverse() * p.global_position
		assert_true(own.x > 0.3 and own.distance_to(c.global_transform.affine_inverse() * c.place(1).origin) < 0.05, "in the seat (%s)" % own)
		c.freeze = true
		c.global_position += Vector3(0, 0, -20)
		await physics_frames(3)
		assert_true(p.global_position.z < -15.0, "carried along")
		p.seat.step(0.1, Vector3(1, 0, 0))
		assert_true(p.seat.on, "the stick does not throw them out")
		p.seat.leave()
		await physics_frames(5)
		var out := c.global_transform.affine_inverse() * p.global_position
		assert_true(out.x > 1.2, "out on their own side (%s)" % out)
		assert_eq(p.hold_mode, "")
		# the vehicle goes from under them
		p.global_position = c.global_position + Vector3(2.4, -0.6, 0)
		await physics_frames(20)
		assert_true(p.seat.ride(c, 2))
		c.free()
		await physics_frames(5)
		assert_false(p.seat.on or p.seat.carried, "nothing left to sit in")
		p.free()


func test_a_friend_is_drawn_in_their_place() -> void:
	var r := RemotePlayer.new().setup(7, "Friend", 0, "peshmerga")
	add_child(r)
	nodes.append(r)
	r.set_state(Vector3.ZERO, 0.0, 0.0, true, 0.0, 1.0, Net.ROJAN)
	var c := Car.make("pickup") as Offroader
	c.freeze = true
	add_child(c)
	nodes.append(c)
	c.global_position = Vector3(5, 0.6, 5)
	r.carrier = c
	r.carried_at = 3
	await frames(3)
	assert_true(r.global_position.distance_to(c.place(3).origin) < 0.02, "on the bed's side")
	c.free()
	await frames(20)
	assert_true(r.global_position.length() < 3.0, "and where they say they are after")


func test_the_host_puts_a_passenger_where_the_vehicle_is() -> void:
	var g := MoveGuard.new()
	assert_eq(g.accept(7, Vector3.ZERO, 0.0, false, "rojan"), Vector3.ZERO)
	g.place(7, Vector3(300, 0, 0), 0.1, "rojan")
	assert_eq(g.accept(7, Vector3(301, 0, 0), 0.2, false, "rojan"), Vector3(301, 0, 0), "from there they step out")
	assert_true(g.accept(7, Vector3(900, 0, 0), 0.3, false, "rojan").x < 320.0, "and no further than feet go")
