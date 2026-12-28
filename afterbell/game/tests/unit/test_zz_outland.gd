extends TestCase
## The land beyond the first map (F113): what was there has not moved, the
## ways through the mountains can be driven, the new camps and patrols stand
## where people can, and an old save's map of what was seen still holds.

## Heights of the first map, taken before it grew (0.15.0zza).
const BEFORE := preload("res://tests/data/heights_before_outland.gd").AT


func test_the_first_country_has_not_moved() -> void:
	var t := RojanTerrain.new()
	for p: Vector2 in BEFORE:
		if t.road_distance(p) < 60.0:
			continue             # the new roads are cut into it
		assert_near(t.height(p.x, p.y), BEFORE[p], 0.01, "the ground at %s" % p)


func test_every_new_road_can_be_driven_and_is_dry() -> void:
	var t := RojanTerrain.new()
	for chain: Array in RojanTerrain.ROADS.slice(9):
		var pts := chain.map(func(q: Variant) -> Vector2: return RojanTerrain.PLACES[q].at if q is String else q)
		var was := NAN
		for i in pts.size() - 1:
			var n := maxi(1, int((pts[i] as Vector2).distance_to(pts[i + 1]) / 6.0))
			for k in n:
				var p: Vector2 = (pts[i] as Vector2).lerp(pts[i + 1], float(k) / n)
				var h := t.height(p.x, p.y)
				if not is_nan(was):
					assert_true(absf(h - was) < 6.0 * 0.62, "the road at %s climbs %.2f" % [p, absf(h - was) / 6.0])
				was = h
				assert_true(t.river_distance(p) > 12.0, "dry at %s" % p)


func test_a_road_is_told_as_near_as_it_is() -> void:
	var t := RojanTerrain.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 113
	for i in 400:
		var p := Vector2(rng.randf_range(-3000, 3000), rng.randf_range(-3000, 3000))
		var best := INF
		for s: Array in t._road_segments:
			best = minf(best, p.distance_to(Geometry2D.get_closest_point_to_segment(p, s[0], s[1])))
		assert_near(t.road_distance(p), best, 0.001, "at %s" % p)


func test_the_patrols_walk_dry_ground_away_from_homes() -> void:
	var t := RojanTerrain.new()
	for id: String in RojanForces.BEATS:
		assert_true(RojanForces.SQUADS.has(id), id)
		var b: Dictionary = RojanForces.BEATS[id]
		for place: String in RojanTerrain.PLACES:
			if RojanTerrain.PLACES[place].side == "militia":
				continue
			assert_true((b.at as Vector2).distance_to(RojanTerrain.PLACES[place].at) > float(b.radius) + 240.0 or place == "river_crossing", "%s is near %s" % [id, place])
		var steep := 0
		for k in 16:
			var p := (b.at as Vector2) + Vector2.from_angle(TAU * k / 16.0) * float(b.radius) * 0.85
			assert_true(t.river_distance(p) > 14.0, "%s: dry at %s" % [id, p])
			steep += int(t.normal(p.x, p.y).y < 0.72)
		assert_true(steep <= 5, "%s can be walked (%d steep)" % [id, steep])
	assert_true(RojanForces.SQUADS.keys().slice(0, 7) == ["peshmerga_base", "valley_checkpoint", "old_village", "militia_outpost", "sniper_ridge", "militia_stronghold", "high_pass"], "the first posts keep their places in the save")


func test_what_was_seen_before_is_still_seen() -> void:
	var bits := PackedByteArray()
	bits.resize(64 * 64 / 8)
	bits[(32 * 64 + 10) >> 3] |= 1 << ((32 * 64 + 10) & 7)
	var d: Variant = MapExplored.parse({"seen": bits.hex_encode(), "places": ["old_village"]})
	assert_true(d is Dictionary, "an old save is good")
	var m := MapExplored.new()
	m.from_dict(d)
	var at := Vector2(10.5, 32.5) * 64.0 - Vector2.ONE * 2048.0
	assert_true(m.is_seen(at), "the same ground")
	assert_false(m.is_seen(at + Vector2(200, 0)))
	assert_true(m.has_found("old_village"))
	var again := MapExplored.new()
	again.from_dict(MapExplored.parse(m.to_dict()))
	assert_true(again.is_seen(at), "and in a new save")
	assert_eq(MapExplored.parse({"seen": "ab", "places": []}), null)


func test_the_land_beyond_is_varied() -> void:
	var t := RojanTerrain.new()
	assert_true(t.normal(-2350, 300).y > 0.96, "the Long Valley's floor is level")
	# the gorge: sheer sides and a floor well under the ground either side
	var deep := 0.0
	for z in range(-600, 700, 100):
		var low := INF
		var rim := -INF
		for x in range(2150, 2480, 6):
			low = minf(low, t.height(x, z))
			rim = maxf(rim, minf(t.height(x - 110.0, z), t.height(x + 110.0, z)))
		deep = maxf(deep, rim - low)
	assert_true(deep > 60.0, "the gorge is %d m deep" % deep)
