extends TestCase
## Building on the player's land, the hands' part of it (F104): pieces that
## join, things that are moved, a gate that opens, lamps, seats, one mesh for
## a yard full of walls; and what a save and a stranger may say about them.

const R := preload("res://world/rojan/homestead/homestead_rules.gd")

var rj: Node3D
var land: Homestead


func before_each() -> void:
	RojanSave.on = false


func after_each() -> void:
	if is_instance_valid(rj):
		rj.queue_free()
		await frames(2)
	RojanSave.on = true


func _flat(_x: float, _z: float) -> float:
	return 100.0


func _load() -> void:
	rj = (load(Rojan.SCENE_PATH) as PackedScene).instantiate()
	add_child(rj)
	await physics_frames(20)
	land = rj.land
	land.claim()
	await _stand(R.AT)


func _stand(p: Vector2) -> void:
	await rj.chunks.build_all_now(rj.terrain.ground(p))
	rj.player.teleport_to(rj.terrain.ground(p) + Vector3.UP * 0.15)
	await physics_frames(12)


func _up(kind: String, at: Vector2, turn := 0.0) -> int:
	var no := ""
	for i in 160:
		no = land.place(kind, R.AT + at + Vector2.from_angle(i * 2.4) * sqrt(i) * 0.7, turn)
		if no == "":
			break
	assert_eq(no, "", "%s fits" % kind)
	var n := land.things.size() - 1
	land.things[n].done = int(R.BUILDS[kind].work)
	land.show_thing(n)
	return n


func test_a_wall_goes_on_from_the_end_of_the_last_and_turns_a_corner() -> void:
	var first := {"kind": "wall", "at": R.AT, "turn": 0.0}
	var on := R.snap("wall", R.AT + Vector2(4.5, 0.4), 0.08, [first])
	assert_true(on.joined)
	assert_near((on.at as Vector2).distance_to(R.AT + Vector2(4, 0)), 0.0, 0.001, "end to end")
	assert_near(on.turn, 0.0, 0.001, "in line")
	assert_eq(R.refusal("wall", on.at, on.turn, [first], _flat), "")
	var corner := R.snap("gate", R.AT + Vector2(2.4, 2.3), PI * 0.5 + 0.05, [first])
	assert_true(corner.joined)
	assert_near(corner.turn, PI * 0.5, 0.001)
	assert_near((corner.at as Vector2).distance_to(R.AT + Vector2(2, 2)), 0.0, 0.001, "round the corner")
	assert_eq(R.refusal("gate", corner.at, corner.turn, [first], _flat), "", "corners may touch")
	assert_true(R.refusal("fence", R.AT + Vector2(0.5, 0.0), 0.3, [first], _flat) != "", "never one on another")
	assert_false(R.snap("wall", R.AT + Vector2(12, 3), 0.3, [first]).joined, "far off it stands free")
	# a path runs on, and through the gate
	var laid := {"kind": "path", "at": R.AT, "turn": 0.0}
	var next := R.snap("path", R.AT + Vector2(0.3, 3.4), 0.1, [laid])
	assert_near((next.at as Vector2).distance_to(R.AT + Vector2(0, 3)), 0.0, 0.001)
	assert_eq(R.refusal("path", R.AT, 0.0, [{"kind": "gate", "at": R.AT, "turn": 0.0}], _flat), "")


func test_a_house_stands_square_with_its_neighbour() -> void:
	var house := {"kind": "house", "at": R.AT, "turn": 0.4}
	var to := R.snap("stable", R.AT + Vector2(11, 0), 0.4 + PI * 0.5 + 0.2, [house])
	assert_near(to.turn, 0.4 + PI * 0.5, 0.001)
	assert_eq(to.at, R.AT + Vector2(11, 0), "only its turn")
	assert_near(R.snap("stable", R.AT + Vector2(11, 0), 0.4 + PI * 0.25, [house]).turn, 0.4 + PI * 0.25, 0.001, "clearly askew is meant so")


func test_what_a_stranger_says_about_moving_is_checked() -> void:
	assert_true(HomesteadActs.clean("move", [5, 1.0, 2.0, 0.5]) != null)
	for bad: Array in [[], [5, 1.0, 2.0], [5, NAN, 2.0, 0.0], [5, 1.0, INF, 0.0], [5, 1.0, 2.0, 99.0], ["5", 1.0, 2.0, 0.0], [-1, 1.0, 2.0, 0.0], [5, 1e9, 2.0, 0.0], [5, 1.0, 2.0, 0.0, 1]]:
		assert_true(HomesteadActs.clean("move", bad) == null, "refused: %s" % [bad])
	# a save with every kind comes back; an older save (40 things) still fits
	var d := R.empty()
	d.claimed = true
	d.things = R.ORDER.map(func(k: String) -> Dictionary:
		return R.written({"kind": k, "at": R.AT, "turn": 0.0, "done": 1, "seed": 3, "crop": "", "grown": 0.0, "wet": 0.0}))
	var back: Variant = R.parse(JSON.parse_string(JSON.stringify(d)))
	assert_true(back != null and back.things.size() == R.ORDER.size())
	assert_eq(R.ORDER.size(), R.BUILDS.size())


func test_pieces_go_on_one_after_another_and_a_thing_is_moved() -> void:
	await _load()
	var plan := land.planner
	plan.start("fence")
	var put := 0
	for i in 40:
		rj.rig.yaw = i * TAU / 13.0
		await physics_frames(2)
		if plan.why == "":
			plan.put()
			put += 1
			assert_true(plan.active(), "the next piece is in hand")
			if put == 2:
				break
	assert_eq(land.things.size(), 2)
	plan.stop()
	assert_false(plan.active())
	# moving: the work in it goes along, the old one is not there twice
	var i := _up("bench", Vector2(12, 4))
	var id := int(land.things[i].seed)
	plan.move(id)
	assert_false(land.nodes[i].visible, "it is in the hand")
	plan.stop()
	assert_true(land.nodes[i].visible, "put back when given up")
	var from: Vector2 = land.things[i].at
	assert_true(land.act("move", [id, from.x + 0.6, from.y, 0.3]), "even onto its own old place")
	i = land.index_of(id)
	assert_near((land.things[i].at as Vector2).distance_to(from), 0.6, 0.01)
	assert_true(land.whole(land.things[i]))
	assert_eq(land.things.size(), 3)
	assert_eq(rj.settlements.clear.filter(func(k: Array) -> bool: return k.size() > 4 and is_same(k[4], land.things[i])).size(), 1, "one clearing")
	assert_false(land.act("move", [id, R.AT.x + 110.0, R.AT.y, 0.0]), "not off the land")
	# a field with something growing stays
	var f := _up("field", Vector2(-14, 8))
	land.things[f].crop = "wheat"
	assert_true(land.acts.refusal("move", [int(land.things[f].seed), R.AT.x, R.AT.y, 0.0]) != "")


func test_a_gate_opens_one_sits_at_the_table_and_the_lamp_burns() -> void:
	await _load()
	var lamps := rj.get_node("Lamps") as RojanLamps
	var spots := lamps.spots.size()
	for i in 4:
		_up("wall", Vector2(-20 + i * 9, 14))
	var g := _up("gate", Vector2(0, -8))
	var l := _up("lamp", Vector2(6, -4))
	var b := _up("table", Vector2(-6, -4))
	var fire := _up("fire", Vector2(-10, 2))
	_up("woodpile", Vector2(10, -10))
	_up("path", Vector2(4, 6))
	await frames(2)
	# five laid pieces drawn as one, each still solid
	assert_true(is_instance_valid(land._laid), "drawn together")
	assert_eq(land.nodes.filter(func(n: Node3D) -> bool: return n.has_node("Built") and not n.get_node("Built").visible).size(), 5)
	assert_true(land.nodes[0].has_node("Body"))
	assert_eq(lamps.spots.size(), spots + 1, "one more lamp for the night")
	assert_near((lamps.spots[-1].at as Vector3).distance_to(land.nodes[l].to_global(land.nodes[l].get_meta("flame"))), 0.0, 0.01)
	# the way through is shut, then open
	var n := land.nodes[g]
	var space := rj.get_world_3d().direct_space_state
	var across := PhysicsRayQueryParameters3D.create(n.transform * Vector3(0, 0.9, 1.5), n.transform * Vector3(0, 0.9, -1.0), 1)
	await physics_frames(3)
	assert_false(space.intersect_ray(across).is_empty(), "shut")
	assert_eq(land.chores.prompt(land.things[g]), "Open the gate")
	await land.chores.use(g)
	await physics_frames(75)
	assert_true(space.intersect_ray(across).is_empty(), "open")
	assert_eq(land.chores.prompt(land.things[g]), "Shut the gate")
	# a meal needs no house where there is a hearth
	assert_eq(land.acts.refusal("cook", []), "")
	assert_true(land.chores.prompt(land.things[fire]).begins_with("Cook"))
	# taken down, its lamp goes too
	land.act("down", [int(land.things[l].seed)])
	await frames(2)
	assert_eq(lamps.spots.size(), spots)
	b = land.index_of(int(land.things[b if b < l else b - 1].seed))
	var at: Vector3 = land.nodes[b].to_global(land.nodes[b].get_meta("seat").out)
	await _stand(Vector2(at.x, at.z))
	await land.chores.use(b)
	assert_true(rj.player.seat.on, "sits at the table")


## F109: standing still, the camera alone says where a thing goes.
func test_the_camera_holds_what_is_built() -> void:
	await _load()
	var plan := land.planner
	var rig: CameraRig = rj.rig
	var me := Vector2(rj.player.global_position.x, rj.player.global_position.z)
	rig.yaw = 0.0
	rig.pitch = -40.0
	plan.start("bench")
	await physics_frames(3)
	var near := plan.at
	rig.pitch = -8.0
	await physics_frames(3)
	assert_true(plan.at.distance_to(me) > near.distance_to(me) + 3.0, "looking further takes it further: %s, %s" % [near - me, plan.at - me])
	rig.yaw = PI * 0.5
	await physics_frames(3)
	assert_true((plan.at - me).normalized().dot(Vector2(-1, 0)) > 0.7, "and it goes round with the look")
	assert_true((plan.at - me).length() <= HomesteadPlanner.HOST_REACH + HomesteadRules.NEAR[-1] * 0.5, "within the host's reach")
	# most of the land takes a house, where one only stands and looks about
	var fits := 0
	plan.start("house")
	for i in 24:
		rig.yaw = i * TAU / 24.0
		rig.pitch = -14.0
		await physics_frames(2)
		fits += 1 if plan.why == "" else 0
	print("LAND house fits %d of 24 ways" % fits)
	assert_true(fits >= 17, "a house fits %d of 24 ways" % fits)
	plan.stop()
