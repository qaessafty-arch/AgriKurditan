extends TestCase
## The player's own land (HomesteadRules): costs, room, crops, animals and
## what a save may say about them.

const R := preload("res://world/rojan/homestead/homestead_rules.gd")


func _flat(_x: float, _z: float) -> float:
	return 100.0


func test_the_turns_of_work_add_up_to_the_cost() -> void:
	for kind: String in R.BUILDS:
		var all := {}
		for t in int(R.BUILDS[kind].work):
			assert_false(R.share(kind, t).is_empty(), "%s: turn %d takes something" % [kind, t])
			R.gain(all, R.share(kind, t))
		assert_eq(all, R.BUILDS[kind].cost, kind)
		assert_true(R.ORDER.has(kind), "%s is offered" % kind)


func test_the_first_day_is_enough_for_a_field_and_a_start() -> void:
	var goods := R.first_goods()
	assert_true(R.affords(goods, R.BUILDS.field.cost), "a field")
	R.pay(goods, R.BUILDS.field.cost)
	assert_true(R.affords(goods, R.share("house", 0)), "and the house's first stones")
	assert_true(int(goods.wheat) >= R.SEED and int(goods.greens) >= R.SEED, "and seed for both crops")
	assert_false(R.affords(goods, R.BUILDS.yard_house.cost), "not a great house")


func test_things_keep_apart_and_on_the_land() -> void:
	var h := _flat
	assert_eq(R.refusal("house", R.AT, 0.4, [], h), "", "the middle is free")
	var stands := [{"kind": "house", "at": R.AT, "turn": 0.4}]
	assert_true(R.refusal("well", R.AT + Vector2(2, 1), 0.0, stands, h) != "", "not inside the house")
	assert_eq(R.refusal("well", R.AT + Vector2(9, 0), 0.0, stands, h), "", "beside it")
	assert_eq(R.refusal("house", R.AT + Vector2(R.RADIUS - 1.0, 0), 0.0, [], h), "Off your land")
	var hill := func(x: float, _z: float) -> float: return x * 0.6
	assert_eq(R.refusal("house", R.AT, 0.0, [], hill), "The ground is too steep")
	# end to end, walls may touch
	assert_eq(R.refusal("wall", R.AT + Vector2(4.0, 0.0), 0.0, [{"kind": "wall", "at": R.AT, "turn": 0.0}], h), "")
	# a yard needs the room in front of its door
	var before := [{"kind": "well", "at": R.AT + Vector2(0, 6.5), "turn": 0.0}]
	assert_true(R.refusal("yard_house", R.AT, 0.0, before, h) != "", "the well stands in the yard")
	assert_eq(R.refusal("house", R.AT, 0.0, before, h), "")


func test_a_footprint_turns_with_the_house_as_the_scene_turns_it() -> void:
	var turn := 0.7
	var b := Basis(Vector3.UP, turn)
	var s: Vector2 = R.BUILDS.house.size
	var p := b * Vector3(s.x * 0.5, 0, s.y * 0.5)
	var c := R.corners("house", Vector2.ZERO, turn)
	assert_near(c[2].distance_to(Vector2(p.x, p.z)), 0.0, 0.001, "front corner")


func test_crops_ripen_by_the_hour_faster_when_wet_and_not_in_winter() -> void:
	var dry := {"crop": "greens", "grown": 0.0, "wet": 0.0}
	var wet := {"crop": "greens", "grown": 0.0, "wet": R.WATERED}
	R.grow(dry, 20.0, false)
	R.grow(wet, 20.0, false)
	assert_near(R.ripeness(dry), 0.5, 0.001)
	assert_true(R.ripe(wet), "watered greens are ready after their hours")
	assert_near(float(wet.wet), 4.0, 0.001)
	# the same hours in many small steps come to the same
	var slow := {"crop": "wheat", "grown": 0.0, "wet": 10.0}
	var fast := slow.duplicate()
	for i in 300:
		R.grow(slow, 0.1, false)
	R.grow(fast, 30.0, false)
	assert_near(float(slow.grown), float(fast.grown), 0.01)
	var cold := {"crop": "wheat", "grown": 5.0, "wet": 24.0}
	R.grow(cold, 24.0, true)
	assert_near(float(cold.grown), 5.0, 0.001, "winter")
	var rained := {"crop": "wheat", "grown": 0.0, "wet": 0.0}
	R.grow(rained, 6.0, false, true)
	assert_near(float(rained.grown), 6.0, 0.001, "rain waters it")


func test_farming_pays_for_itself() -> void:
	for c: String in R.CROPS:
		assert_true(int(R.CROPS[c].gives) > R.SEED * 2, "%s gives more than its seed" % c)
	assert_eq(R.fodder({"sheep": 3, "goat": 3}), {"greens": 2})
	assert_eq(R.tended({"sheep": 3, "goat": 1}), {"wool": 3, "milk": 1})
	assert_eq(R.fodder({"sheep": 0, "goat": 0}), {})


func test_taking_down_gives_half_of_what_went_in() -> void:
	assert_eq(R.back("house", 0), {})
	assert_eq(R.back("house", 3), {"wood": 12, "stone": 18})
	assert_true(int(R.back("house", 1).stone) < 18, "a house just begun gives less")


func test_a_save_comes_back_as_it_was_and_a_wrong_one_is_refused() -> void:
	var d := R.empty()
	d.claimed = true
	d.clock = 40.5
	d.stock = {"sheep": 2, "goat": 1}
	var things := [{"kind": "fold", "at": R.AT + Vector2(12, 0), "turn": 0.5, "done": 2, "seed": 7},
		{"kind": "field", "at": R.AT - Vector2(12, 0), "turn": 0.0, "done": 1, "seed": 8, "crop": "wheat", "grown": 12.5, "wet": 3.0}]
	d.things = things.map(R.written)
	var back: Variant = R.parse(JSON.parse_string(JSON.stringify(d)))
	assert_true(back != null, "read back")
	assert_eq(back.things.size(), 2)
	assert_eq(back.things[1].crop, "wheat")
	assert_near(back.things[1].grown, 12.5, 0.001)
	assert_near((back.things[0].at as Vector2).distance_to(things[0].at), 0.0, 0.01)
	assert_eq(R.parse({}), R.empty(), "a save from before the land")
	for wrong: Array in [["claimed", 1], ["goods", {"gold": 5}], ["goods", {"wood": -1}], ["goods", {"wood": INF}], ["goods", {"wood": "9"}],
			["things", [{"kind": "castle"}]], ["things", [3]], ["things", "x"], ["stock", {"sheep": 50}], ["stock", {"wolf": 1}], ["clock", NAN], ["tended", -1],
			["things", [{"kind": "house", "x": 9999.0, "z": 750.0, "turn": 0.0, "done": 0, "seed": 1}]],
			["things", [{"kind": "house", "x": -950.0, "z": 750.0, "turn": 0.0, "done": 99, "seed": 1}]],
			["things", [{"kind": "field", "x": -950.0, "z": 750.0, "turn": 0.0, "done": 1, "seed": 1, "crop": "gold"}]]]:
		var bad: Dictionary = d.duplicate(true)
		bad[wrong[0]] = wrong[1]
		assert_true(R.parse(bad) == null, "refused: %s" % [wrong])
	assert_true(R.parse([]) == null, "not even a dictionary")


func test_a_house_steps_aside_to_where_it_fits() -> void:
	var well := [{"kind": "well", "at": R.AT + Vector2(3.6, 0), "turn": 0.0}]
	assert_true(R.refusal("house", R.AT, 0.0, well, _level) != "", "the well is in its way")
	var to := R.settle("house", R.AT, 0.0, well, _level)
	assert_eq(to.why, "")
	assert_true((to.at as Vector2).distance_to(R.AT) <= R.NEAR[-1] + 0.01, "no further than it must")
	assert_eq(R.refusal("house", to.at, to.turn, well, _level), "")
	# and says why where nothing near fits
	assert_eq(R.settle("house", R.AT + Vector2(R.RADIUS + 20.0, 0), 0.0, [], _level).why, "Off your land")
	assert_eq(R.refusal("house", R.AT, 0.0, [], _level, func(_x: float, _z: float) -> float: return 2.0), "The road runs here")


func _level(_x: float, _z: float) -> float:
	return 0.0
