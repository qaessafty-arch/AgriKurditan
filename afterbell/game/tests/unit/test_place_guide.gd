extends TestCase
## What the guide tells of each place (PlaceGuide, F143), and the way the
## drone flies there: every place has its words, and no flight meets the land.


func test_every_place_has_something_to_say() -> void:
	var all := PlaceGuide.all()
	assert_true(all.size() >= RojanTerrain.PLACES.size() + 11, "%d places" % all.size())
	for id: String in all:
		assert_true(PlaceGuide.name_of(id) != "", id)
		assert_true(PlaceGuide.about(id).length() > 12, "%s: what it is" % id)
		assert_true(PlaceGuide.special(id).length() > 12, "%s: what is special" % id)
		assert_true(PlaceGuide.to_do(id, false).length() > 20, "%s: what to do" % id)
		assert_eq(PlaceGuide.to_do(id, true), PlaceGuide.DO.camp)
		assert_eq(PlaceGuide.to_do(id, false, true), PlaceGuide.DO_STORY)
		assert_true(PlaceGuide.at(PlaceGuide.centre(id)) != "", "%s is found by standing in it" % id)
		if RojanTerrain.PLACES.has(id):
			assert_eq(PlaceGuide.at(PlaceGuide.centre(id)), id)
	for id: String in all.filter(func(s: String) -> bool: return s.begins_with("wood")):
		assert_true(PlaceGuide.to_do(id, false).contains("Hunting"), "%s is hunting country" % id)
	assert_true(PlaceGuide.special("hunting_lodge").contains("eagle"))
	assert_eq(PlaceGuide.at(Vector2(99999, 0)), "")


func test_no_flight_meets_the_land() -> void:
	var t := RojanTerrain.new()
	for id: String in PlaceGuide.all():
		var total := 0.0
		for s: Dictionary in PlaceGuide.shots(id, t, false):
			total += float(s.time)
			assert_true(str(s.say) != "", id)
			var o: Dictionary = s.orbit
			var look := Vector3((o.at as Vector2).x, o.look, (o.at as Vector2).y)
			for k in 25:
				var p := PlaceGuide.fly(o, k / 24.0)
				assert_true(p.y > t.height(p.x, p.z) + 6.0, "%s: over the ground at %s" % [id, p])
				for j in range(1, 9):
					var q := p.lerp(look, j / 10.0)
					assert_true(q.y > t.height(q.x, q.z), "%s: the land hides it" % id)
		assert_true(total < 30.0, "%s: %.0f s" % [id, total])


func test_the_map_remembers_what_was_told() -> void:
	var m := MapExplored.new()
	m.tell("old_village")
	var d: Variant = MapExplored.parse(JSON.parse_string(JSON.stringify(m.to_dict())))
	var again := MapExplored.new()
	again.from_dict(d)
	assert_true(again.is_told("old_village"))
	assert_false(again.is_told("north_hamlet"))
	var old := m.to_dict()
	old.erase("told")
	assert_eq(MapExplored.parse(old).told, [], "a save from before still opens")
	for bad: Variant in [4, "x", [3], ["x".repeat(41)]]:
		old.told = bad
		assert_eq(MapExplored.parse(old), null, str(bad))
