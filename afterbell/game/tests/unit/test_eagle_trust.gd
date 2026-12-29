extends TestCase
## The rules of winning the wild eagle (EagleTrust, F117), without a scene.


func test_it_cannot_be_won_in_one_visit() -> void:
	var t := EagleTrust.new()
	assert_eq(t.eat("stag", 10.0), 36.0)
	assert_eq(t.eat("stag", 10.1), 0.0, "it is full")
	assert_eq(t.eat("stag", 10.0 + EagleTrust.FULL_FOR - 0.1), 0.0)
	var now := 10.0
	var visits := 1
	while not t.ready():
		now += EagleTrust.FULL_FOR
		assert_true(t.eat("stag", now) > 0.0)
		visits += 1
	assert_eq(visits, 3, "the best game there is, three times")
	assert_false(t.tame, "and then it still waits for a hand")
	var h := EagleTrust.new()
	for i in 6:
		h.eat("hare", i * EagleTrust.FULL_FOR)
	assert_true(h.ready(), "or six hares")


func test_only_game_feeds_it() -> void:
	var t := EagleTrust.new()
	for what: String in ["", "wolf", "goat", "bread"]:
		assert_eq(t.eat(what, 5.0), 0.0, what)
	assert_eq(t.meals, 0)


func test_how_near_it_lets_a_hunter_come() -> void:
	var t := EagleTrust.new()
	assert_true(t.frightened(14.0, 1.0, false), "a stranger upright")
	assert_false(t.frightened(14.0, 1.0, true), "crouching it stays")
	assert_true(t.frightened(6.0, 1.0, true))
	assert_true(t.frightened(30.0, 5.0, false), "someone running, from far off")
	assert_true(t.frightened_by_shot(120.0))
	t.trust = 60.0
	assert_false(t.frightened(9.0, 1.0, false), "it knows them now")
	assert_true(t.keep_off(false) < EagleTrust.NEAR.x * 0.6)
	t.trust = 100.0
	assert_false(t.frightened(0.5, 1.0, false))
	t.befriend()
	assert_false(t.frightened(1.0, 6.0, false))
	assert_false(t.frightened_by_shot(1.0))
	t.lose(50.0)
	assert_eq(t.trust, 100.0, "a friend is not lost")


func test_the_save_field() -> void:
	assert_eq(EagleTrust.parse({}), {}, "from before it was wild")
	var t := EagleTrust.new()
	t.eat("doe", 31.5)
	var d: Variant = EagleTrust.parse(JSON.parse_string(JSON.stringify(t.to_dict())))
	var again := EagleTrust.new()
	again.from_dict(d)
	assert_eq([again.trust, again.meals, again.full_until, again.tame], [30.0, 1, 36.0, false])
	for bad: Variant in [null, 4, [], {"trust": 10.0}, {"trust": 500.0, "meals": 1, "full": 0.0, "tame": false}, {"trust": NAN, "meals": 1, "full": 0.0, "tame": false},
			{"trust": 1.0, "meals": -1, "full": 0.0, "tame": false}, {"trust": 1.0, "meals": 1, "full": INF, "tame": false}, {"trust": 1.0, "meals": 1, "full": 0.0, "tame": 1}]:
		assert_eq(EagleTrust.parse(bad), null, str(bad))
