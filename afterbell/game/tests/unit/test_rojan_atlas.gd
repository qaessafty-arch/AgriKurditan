extends TestCase
## The map's data (F78): one way from the world to the map and back, marks
## that are never twice there, mist that lifts and is kept, the way along
## the roads, and saves nobody can break it with.


func test_world_and_picture_agree() -> void:
	var half := RojanTerrain.HALF
	assert_eq(MapSpace.uv(Vector2.ZERO), Vector2(0.5, 0.5), "the middle")
	assert_eq(MapSpace.uv(Vector2(-half, -half)), Vector2.ZERO, "the north-west corner")
	assert_eq(MapSpace.uv(Vector2(half, half)), Vector2.ONE, "the south-east corner")
	for p: Vector2 in [Vector2(-half, half), Vector2(half, -half), Vector2(385, 762), Vector2(-1300.5, 900.25)]:
		assert_near(MapSpace.world(MapSpace.uv(p)).distance_to(p), 0.0, 0.01, "there and back")
	assert_false(MapSpace.on_map(Vector2(half + 1.0, 0)), "past the edge")
	assert_false(MapSpace.on_map(Vector2(NAN, 0)))
	assert_eq(MapSpace.part_of(RojanTerrain.PLACES.market_town.at), "The Lake Plain")
	assert_eq(MapSpace.part_of(RojanTerrain.PLACES.old_village.at), "The Old Valley")


## Baked for this ground: bake again (tools/assets/build_map.py) when it fails.
func test_the_relief_is_of_this_ground() -> void:
	var t := RojanTerrain.new()
	var worst := 0.0
	for id: String in RojanTerrain.PLACES:
		var p: Vector2 = RojanTerrain.PLACES[id].at
		worst = maxf(worst, absf(MapSpace.height(p) - t.height(p.x, p.y)))
	for p: Vector2 in [RojanLake.AT, Vector2(500, 300), Vector2(-1500, 1200), Vector2(900, 1500)]:
		worst = maxf(worst, absf(MapSpace.height(p) - t.height(p.x, p.y)))
	assert_true(worst < 6.0, "the map's heights are the land's (%.1f m off)" % worst)
	var img := (load(MapSpace.PICTURE) as Texture2D).get_image()
	if img.is_compressed():
		img.decompress()
	var at := MapSpace.uv(RojanLake.AT + Vector2(40, 40)) * img.get_width()
	var c := img.get_pixelv(Vector2i(at))
	assert_true(c.b > c.r * 1.8, "the lake is water on the picture %s" % c)


func test_a_leaning_eye_sees_and_hits_the_same_ground() -> void:
	var e := MapSpace.Eye.new()
	for lean: float in [0.0, 0.5, RojanMap.LEAN]:
		e.lean = lean
		e.tall = RojanMap.RAISED if lean > 0.0 else 0.0
		for far: float in [900.0, 3000.0]:
			e.far = far
			e.centre = Vector2(300, 700)
			for off: Vector2 in [Vector2.ZERO, Vector2(120, 60), Vector2(-150, 90)]:
				var p := e.centre + off * far / 900.0
				var got := e.hit(e.see(p))
				# what stands behind a hill is hidden by it: then the hill is hit, nearer
				assert_true(got.distance_to(p) < 4.0 * far / 900.0 or e.ground(got).distance_to(e.origin()) < e.ground(p).distance_to(e.origin()), "lean %.2f from %d m: %s for %s" % [lean, far, got, p])
	assert_eq(e.hit(Vector2(640, -20000)), Vector2.INF, "the sky is no place")


func test_marks_are_added_moved_and_taken_once() -> void:
	var m := MapMarks.new()
	assert_true(m.put("a", "well", Vector2(10, 10)))
	assert_true(m.put("a", "well", Vector2(20, 20)), "the same id again moves it")
	assert_eq(m.all.size(), 1, "and is not there twice")
	assert_eq(m.all.a.at, Vector2(20, 20))
	assert_false(m.put("", "well", Vector2.ZERO), "no id")
	assert_false(m.put("b", "dragon", Vector2.ZERO), "no such kind")
	assert_false(m.put("b", "well", Vector2(9000, 0)), "not on the map")
	assert_false(m.put("b", "well", Vector2(INF, 0)))
	m.put("car", "car", Vector2.ZERO)
	m.only(["car", "horse"], [])
	assert_false(m.all.has("car"), "a ride that is gone is gone from the map")
	assert_true(m.take("a") and not m.take("a"), "taken once")
	for k: String in MapMarks.KINDS:
		assert_true(MapMarks.LAYERS.any(func(l: Array) -> bool: return l[0] == MapMarks.KINDS[k].layer), "%s is on a layer" % k)


func test_layers_search_and_what_is_not_known() -> void:
	var m := MapMarks.new()
	var seen := MapExplored.new()
	m.put("town", "town", Vector2.ZERO, "Market Town")
	m.put("hall", "market", Vector2(5, 5), "Covered market")
	m.put("car", "car", Vector2.ZERO, "Car", {"secret": false})
	assert_eq(m.shown(["places", "services", "rides"], seen).size(), 1, "only the car before anything is found")
	assert_true(m.search("market", seen).is_empty(), "nor is the unknown found by its name")
	seen.find("town")
	seen.find("hall")
	assert_eq(m.shown(["places"], seen).size(), 1, "a layer put away is away")
	var hits := m.search("  MARKET ", seen)
	assert_eq(hits.size(), 2)
	assert_eq(hits[0].id, "town", "what begins with it first")
	assert_eq(m.nearest(Vector2(6, 6), 3.0, hits).id, "hall")
	assert_true(m.nearest(Vector2(500, 0), 3.0, hits).is_empty())


func test_mist_lifts_and_is_kept() -> void:
	var a := MapExplored.new()
	assert_eq(a.share(), 0.0)
	assert_true(a.reveal(Vector2(300, 700), 170.0), "something new")
	assert_false(a.reveal(Vector2(300, 700), 170.0), "not twice")
	assert_true(a.is_seen(Vector2(300, 700)) and not a.is_seen(Vector2(-900, 700)))
	a.reveal(Vector2(-RojanTerrain.HALF, RojanTerrain.HALF), 200.0)      # a corner breaks nothing
	assert_true(a.find("lake") and not a.find("lake"), "found once")
	a.hear("ridge")
	a.hear("lake")
	assert_true(a.has_found("ridge") and not a.has_been("ridge") and a.has_been("lake"), "to hear of a place is not to have been there")
	var d: Variant = MapExplored.parse(JSON.parse_string(JSON.stringify(a.to_dict())))
	var b := MapExplored.new()
	b.from_dict(d)
	assert_near(b.share(), a.share(), 0.00001, "as much is seen after loading")
	assert_true(b.is_seen(Vector2(300, 700)) and b.has_been("lake") and b.has_found("ridge") and not b.has_been("ridge") and not b.is_seen(Vector2(900, -900)))
	assert_eq(b.to_dict(), a.to_dict())


func test_broken_maps_are_refused() -> void:
	var good := MapExplored.new().to_dict()
	assert_eq(MapExplored.parse({}), {}, "a save from before there was one")
	assert_true(MapExplored.parse(good) != null)
	for bad: Variant in [5, [], {"seen": "zz", "places": []}, {"seen": good.seen}, {"seen": good.seen, "places": [5]},
			{"seen": good.seen + "00", "places": []}, {"seen": "x".repeat(1024), "places": []}, {"seen": good.seen, "places": ["a".repeat(80)]}]:
		assert_eq(MapExplored.parse(bad), null, "refused: %s" % str(bad).left(40))


func test_the_way_keeps_to_the_roads() -> void:
	var r := MapRoute.new()
	var a: Vector2 = RojanTerrain.PLACES.peshmerga_base.at
	var b: Vector2 = RojanTerrain.PLACES.lake_landing.at
	var way := r.find(a, b)
	assert_eq(way[0], a)
	assert_eq(way[-1], b)
	assert_true(MapRoute.length(way) >= a.distance_to(b), "never shorter than it is")
	var strong := r.find(a, RojanTerrain.PLACES.militia_stronghold.at)
	assert_true(strong.size() > 20, "bend by bend up to the stronghold (%d)" % strong.size())
	var t := RojanTerrain.new()
	var on := 0
	for p in strong:
		on += 1 if t.road_distance(p) < 5.0 else 0
	assert_true(on > strong.size() - 4, "on the road all the way")
	assert_eq(r.find(Vector2(-1800, 1800), Vector2(-1700, 1800)).size(), 2, "a short walk far from any road is straight")


func test_woods_are_where_they_are_named() -> void:
	RojanForest.plan(RojanTerrain.new())
	for w: Array in RojanAtlas.WOODS:
		assert_true(RojanForest.weight(w[1]) > 0.3, "%s stands in a wood (%.2f)" % [w[2], RojanForest.weight(w[1])])
