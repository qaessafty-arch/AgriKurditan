extends TestCase
## The backpack's own rules (Backpack, PackItems, Spyeye): room and stacks,
## nothing made or lost by moving it about, what a save may say, and what
## the helper tells.


func _total(b: Backpack) -> Dictionary:
	var out := {}
	for p in b.places:
		out[p.id] = int(out.get(p.id, 0)) + int(p.n)
	return out


func test_everything_in_the_table_is_whole() -> void:
	for id: String in PackItems.ALL:
		var it: Dictionary = PackItems.ALL[id]
		assert_true(id in PackItems.ORDER, "%s has its place in the order" % id)
		assert_true(float(it.weight) > 0.0 and int(it.stack) > 0 and int(it.price) > 0, id)
		assert_true(ResourceLoader.exists(BackpackPanel.PICTURE % id), "%s has a picture" % id)
		assert_true(PackDrop.SCANS.has(id), "%s can lie on the ground" % id)
		assert_true(it.kind == "ammo" or id == "torch" or PackItems.time_of(id) > 0.0, "%s does something" % id)
	for g: String in GunModels.ORDER:
		assert_true(PackItems.has(PackItems.FEEDS.get(g, "")), "%s is loaded with something" % g)


func test_the_start_fits_the_smallest_pack() -> void:
	var b := Backpack.fresh()
	assert_eq(_total(b), PackItems.START)
	assert_true(b.share() < Backpack.HEAVY, "and is not heavy")


func test_it_never_holds_more_than_its_room() -> void:
	var b := Backpack.new()
	var put := b.add("first_aid", 99)
	assert_eq(put, 10, "ten of twenty in two hundred")
	assert_eq(b.add("dressing", 1), 0, "then nothing more")
	assert_eq(b.places.size(), 4, "three to a place")
	assert_near(b.burden(), 1.0, 0.001)
	b.level = 1
	assert_eq(b.add("dressing", 1), 1, "a larger pack has room")
	assert_eq(b.add("nonsense", 5), 0)
	assert_eq(b.add("dressing", -4), 0)


func test_moving_splitting_and_sorting_make_and_lose_nothing() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var b := Backpack.fresh()
	b.level = 3
	b.add("rounds_rifle", 130)
	b.add("painkillers", 9)
	var had := _total(b)
	for i in 600:
		match rng.randi() % 4:
			0: b.split(rng.randi_range(-1, 32))
			1: b.sort()
			_: b.move(rng.randi_range(-1, 32), rng.randi_range(-1, 32))
		assert_eq(_total(b), had, "step %d" % i)
		for p in b.places:
			if int(p.n) < 1 or int(p.n) > int(PackItems.ALL[p.id].stack):
				fail("a place holds %s" % str(p))
		if b.places.size() > Backpack.PLACES:
			fail("too many places")


func test_taking_out() -> void:
	var b := Backpack.fresh()
	assert_eq(b.draw_rounds("rifle", 5), 5)
	assert_eq(b.rounds_for("rifle"), 55)
	assert_eq(b.draw_rounds("automatic", 100), 55, "only what there is")
	assert_eq(b.rounds_for("carbine"), 0)
	assert_eq(b.draw_rounds("carbine", 5), 0)


func test_a_gun_loads_only_what_is_there() -> void:
	var g := Firearm.new("rifle")
	g.pouch = Backpack.new()
	g.ammo = 1
	assert_false(g.start_reload(), "nothing to load")
	(g.pouch as Backpack).add("rounds_rifle", 2)
	assert_true(g.start_reload())
	for i in 200:
		g.step(0.05)
	assert_eq([g.ammo, g.reserve()], [3, 0], "two went in")
	var free := Firearm.new("rifle")
	free.ammo = 0
	assert_eq(free.reserve(), -1)
	free.start_reload()
	for i in 200:
		free.step(0.05)
	assert_eq(free.ammo, free.magazine(), "a gun without a pouch never runs out")


func test_a_save_goes_round() -> void:
	var b := Backpack.fresh()
	b.level = 2
	b.set_keep(1, true)
	var back := Backpack.new()
	back.from_dict(Backpack.parse(JSON.parse_string(JSON.stringify(b.to_dict()))))
	assert_eq(back.to_dict(), b.to_dict())
	assert_eq(Backpack.parse({}), Backpack.fresh().to_dict(), "a save from before: what everyone starts with")


func test_a_save_cannot_cheat_or_break_it() -> void:
	var ok := ["dressing", 1, false]
	var bad := [null, 5, [], {"level": 1}, {"places": []}, {"level": 4, "places": []}, {"level": -1, "places": []}, {"level": 0.5, "places": []},
		{"level": NAN, "places": []}, {"level": "2", "places": []}, {"level": 0, "places": "x"}, {"level": 0, "places": [5]}, {"level": 0, "places": [["dressing", 1]]},
		{"level": 0, "places": [["gold", 1, false]]}, {"level": 0, "places": [["dressing", 0, false]]}, {"level": 0, "places": [["dressing", 11, false]]},
		{"level": 0, "places": [["dressing", 1.5, false]]}, {"level": 0, "places": [["dressing", INF, false]]}, {"level": 0, "places": [["dressing", 1, 1]]},
		{"level": 0, "places": [[3, 1, false]]}, {"level": 0, "places": [["first_aid", 3, false], ["first_aid", 3, false], ["first_aid", 3, false], ["first_aid", 2, false]]}]
	var many := []
	for i in 31:
		many.append(ok)
	bad.append({"level": 3, "places": many})
	for v: Variant in bad:
		assert_true(Backpack.parse(v) == null, str(v).left(60))
	assert_false(Backpack.parse({"level": 0, "places": [ok]}) == null)


func test_the_helper_says_what_matters() -> void:
	var b := Backpack.fresh()
	assert_eq(Spyeye.advise(b, "rifle", 5, 1.0, ["rifle"], {}), [], "nothing to say when all is well")
	b.take("rounds_rifle", 999)
	assert_true("no rounds" in str(Spyeye.advise(b, "rifle", 0, 1.0, ["rifle"], {})[0][0]))
	assert_true("First-aid" in str(Spyeye.advise(b, "", 0, 0.3, [], {})[0][0]))
	b.add("first_aid", 9)
	assert_eq(Spyeye.drop_first(b, ["rifle"]), "rounds_pistol", "rounds for no gun of theirs go first")
	assert_true("Leave this first" in str(Spyeye.advise(b, "", 0, 1.0, ["rifle"], {})))
	assert_eq(Spyeye.best_heal(b, 1.0), "dressing")
	assert_true(Spyeye.advise(b, "rifle", 0, 0.2, ["rifle"], {"tea": 1}).size() <= Spyeye.MOST)
