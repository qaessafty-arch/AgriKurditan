extends TestCase
## The Long Lake as rules (F77): its shape holds its water, the ground round
## it is dry, the roads and places keep off it, and fishing counts right.

var t: RojanTerrain


func before_each() -> void:
	if t == null:
		t = RojanTerrain.new()


func test_the_basin_holds_its_water() -> void:
	var low := INF
	for i in 90:
		var dir := Vector2.from_angle(TAU * i / 90.0)
		var shore := RojanLake.shore(RojanLake.AT + dir)
		assert_true(shore <= RojanLake.MOST, "the shore stays inside MOST (%.0f)" % shore)
		for k in 14:
			var p := RojanLake.AT + dir * (shore + 3.0 + k * 1.0)
			if (p - RojanLake.AT).length() < RojanLake.MOST + 4.0 and t.height(p.x, p.y) < t.lake2_level:
				assert_true(false, "dry ground under the surface at %s" % p)
		for k in range(1, 9):
			var p := RojanLake.AT + dir * shore * k / 9.0
			if RojanLake.off(p) < -4.0:
				low = minf(low, t.height(p.x, p.y))
				assert_true(t.height(p.x, p.y) < t.lake2_level, "water at %s" % p)
	assert_true(t.lake2_level - low > 6.0, "deep enough to dive in (%.1f m)" % (t.lake2_level - low))


func test_water_is_known_everywhere() -> void:
	assert_near(t.water_level(RojanLake.AT, 8.0), t.lake2_level, 0.001, "the lake's surface")
	assert_eq(t.river_distance(RojanLake.AT + Vector2(30, 40)), 0.0, "in the water")
	var off := RojanLake.AT + Vector2.from_angle(1.0) * (RojanLake.shore(RojanLake.AT + Vector2.from_angle(1.0)) + 20.0)
	assert_near(t.river_distance(off), 20.0, 0.5, "metres from the shore")
	assert_true(t.height(RojanLake.ISLAND.x, RojanLake.ISLAND.y) > t.lake2_level + 2.0, "the island stands out of it")


func test_nothing_of_the_map_lies_in_it() -> void:
	for id: String in RojanTerrain.PLACES:
		assert_true(RojanLake.off(RojanTerrain.PLACES[id].at) > float(RojanTerrain.PLACES[id].radius), "%s is on dry land" % id)
	for s: Array in t._road_segments:
		for k in 11:
			var p := (s[0] as Vector2).lerp(s[1], k / 10.0)
			assert_true(RojanLake.off(p) > 6.0, "a road runs dry at %s" % p)
	RojanForest.plan(t)
	for st: Array in RojanForest.stands:
		assert_true(RojanLake.off(st[0]) > 0.0, "no wood in the water")


func test_every_device_has_the_same_lake() -> void:
	var other := RojanTerrain.new()
	assert_eq(other.lake2_level, t.lake2_level)
	assert_eq(RojanShore.jetties().hash(), RojanShore.jetties().hash())


func test_boats_lie_on_water_and_jetties_reach_it() -> void:
	for j: Dictionary in RojanShore.jetties():
		var tip: Vector2 = j.base + (j.dir as Vector2) * float(j.long)
		assert_true(t.lake2_level - t.height(tip.x, tip.y) > 0.8, "%s: water at the end (%.1f)" % [j.id, t.lake2_level - t.height(tip.x, tip.y)])
		if j.has("boat"):
			var m := RojanShore.mooring(j)
			assert_true(t.lake2_level - t.height(m.x, m.y) > RowBoat.DRAUGHT * 2.0, "%s: the boat floats" % j.id)
			assert_true(RojanShore.stool(j).distance_to(m) > 1.2, "and is clear of the stool")


func test_fishing_rules() -> void:
	assert_eq(FishingRules.pull("carp", -1.0), "early")
	assert_eq(FishingRules.pull("carp", 0.5), "caught")
	assert_eq(FishingRules.pull("trout", 1.5), "gone", "a trout lets go sooner")
	assert_true(FishingRules.wait(6.0, false, 0.5) < FishingRules.wait(12.0, false, 0.5), "they bite at dawn")
	assert_true(FishingRules.wait(12.0, true, 0.5) < FishingRules.wait(12.0, false, 0.5), "and in the rain")
	var seen := {}
	for i in 100:
		seen[FishingRules.which(i / 100.0)] = true
	assert_eq(seen.size(), FishingRules.FISH.size(), "every kind can be caught")
	for id: String in FishingRules.FISH:
		var k: Vector2 = FishingRules.FISH[id].kilos
		assert_true(FishingRules.kilos(id, 0.0) >= k.x - 0.05 and FishingRules.kilos(id, 1.0) <= k.y + 0.05)


func test_a_swimmer_is_not_put_on_the_bed() -> void:
	var at := RojanSave.standing({"at": [RojanLake.AT.x + 40.0, t.lake2_level - 1.0, RojanLake.AT.y]}, t)
	assert_true(at.y > t.lake2_level - 1.5, "back at the surface")


## The level ground round the Old Village had been laid over the river: 240 m
## of it lay dry under up to 17 m of earth (F120).
func test_the_river_is_never_buried() -> void:
	var t := RojanTerrain.new()
	var line := RojanTerrain.river_line()
	var dry := 0
	for i in line.size() - 1:
		var a: Vector2 = line[i]
		var b: Vector2 = line[i + 1]
		for k in int(a.distance_to(b) / 5.0) + 1:
			var p := a.move_toward(b, k * 5.0)
			var level := t.water_level(p, 16.0)
			if not is_nan(level) and t.road_distance(p) > 25.0 and t.height(p.x, p.y) > level:
				dry += 1
	assert_eq(dry, 0, "every spot of its bed is under water, fords aside")
