extends TestCase
## The horse race's rules: a course a horse can ride, gates, places, prizes.

const R := preload("res://world/rojan/race/race_rules.gd")


func test_the_course_is_rideable_and_the_same_every_time() -> void:
	var t := RojanTerrain.new()
	RojanForest.plan(t)
	var gates := R.course(t)
	assert_eq(gates.size(), R.GATES)
	assert_eq(gates, R.course(RojanTerrain.new()), "the same land, the same course")
	var long := 0.0
	for i in gates.size():
		var a: Vector2 = gates[i].at
		var b: Vector2 = gates[(i + 1) % gates.size()].at
		long += a.distance_to(b)
		assert_eq(t.place_at(a), "", "gate %d is outside the hamlet" % i)
		assert_true(t.river_distance(a) > 20.0, "and dry")
		var h := t.height(a.x, a.y)
		for k in range(1, 21):
			var p := a.lerp(b, k / 20.0)
			var to := t.height(p.x, p.y)
			assert_true(absf(to - h) / (a.distance_to(b) / 20.0) < RojanHorse.CLIMB, "gate %d to %d: no horse stops at %s" % [i, i + 1, p])
			assert_true(t.river_distance(p) > 8.0, "no river between %d and %d" % [i, i + 1])
			h = to
	assert_between(long, 700.0, 1600.0, "a ride of a minute or two (%d m)" % long)


func test_a_gate_counts_only_ridden_through_the_right_way() -> void:
	var g := {"at": Vector2(10, 0), "way": Vector2(1, 0)}
	assert_true(R.passed(g, Vector2(9, 1), Vector2(11, 1)))
	assert_false(R.passed(g, Vector2(11, 1), Vector2(9, 1)), "not backwards")
	assert_false(R.passed(g, Vector2(9, 9), Vector2(11, 9)), "not round it")
	assert_false(R.passed(g, Vector2(5, 0), Vector2(6, 0)), "not yet there")


func test_places_prizes_and_the_clock() -> void:
	assert_eq(R.standing([3.2, 4.0, 1.0], 3.2), 2)
	assert_eq(R.standing([3.2], 3.2), 1)
	var gates := [{"at": Vector2(0, 0)}, {"at": Vector2(100, 0)}, {"at": Vector2(100, 100)}]
	assert_true(R.along(gates, 1, 0, Vector2(80, 0)) > R.along(gates, 1, 0, Vector2(20, 0)), "nearer the next is further on")
	assert_true(R.along(gates, 2, 0, Vector2(100, 1)) > R.along(gates, 1, 0, Vector2(99, 0)))
	assert_true(int(R.prize(1).wood) > int(R.prize(2).wood))
	assert_eq(R.prize(4), {})
	for p: Dictionary in R.PRIZES:
		for g: String in p:
			assert_true(HomesteadRules.GOODS.has(g), g)
	assert_eq(R.clock(75.5), "1:15.5")
	assert_eq(R.clock(5.0), "0:05.0")
	assert_true(R.spur(0.5, 90.0, 0.0, 0.0) and not R.spur(0.5, 5.0, 0.0, 0.0) and not R.spur(0.5, 90.0, 1.0, 0.0))


func test_a_wrong_record_is_refused() -> void:
	assert_eq(R.parse({}), {"best": 0.0, "won": 0})
	assert_eq(R.parse({"best": 81.5, "won": 2.0}), {"best": 81.5, "won": 2})
	for bad: Variant in [[], {"best": -1.0, "won": 0}, {"best": NAN, "won": 0}, {"best": "x", "won": 0}, {"best": 4.0}]:
		assert_true(R.parse(bad) == null, str(bad))
