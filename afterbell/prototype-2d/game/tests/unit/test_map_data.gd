extends TestCase
## Map parsing, dual-grid masks, collision merging and the shipped campus map.


func _sample() -> MapData:
	var m := MapData.new()
	m.parse({
		"id": "t", "legend": {".": "grass", "=": "path", "~": "water"},
		"terrain": ["....", ".==.", ".==.", "~~.."],
		"spawns": {"default": [1, 1]},
	})
	return m


func test_parses_grid() -> void:
	var m := _sample()
	assert_true(m.is_valid(), "errors: %s" % ", ".join(m.errors))
	assert_eq(m.width, 4)
	assert_eq(m.height, 4)
	assert_eq(m.terrain_at(1, 1), "path")
	assert_eq(m.terrain_at(0, 3), "water")
	assert_eq(m.terrain_at(9, 9), "", "out of bounds")
	assert_eq(m.spawn_point(), Vector2(64, 64))


func test_reports_errors() -> void:
	var m := MapData.new()
	m.parse({"legend": {".": "grass"}, "terrain": ["...", "..", ".x."]})
	assert_eq(m.errors.size(), 2, "short row + unknown char")


func test_corner_masks() -> void:
	var m := _sample()
	var path := m.terrain_id("path")
	# display tile (2,2) has corners at cells (1,1) (2,1) (1,2) (2,2): all path
	assert_eq(m.corner_mask(path, 2, 2), 15)
	# display tile (1,1): only its BR corner (cell 1,1) is path
	assert_eq(m.corner_mask(path, 1, 1), 8)
	# display tile (3,1): BL corner (cell 2,1) only
	assert_eq(m.corner_mask(path, 3, 1), 4)
	assert_eq(m.corner_mask(path, 0, 0), 0)


func test_blocked_rects_merge() -> void:
	var m := MapData.new()
	m.parse({"legend": {".": "grass", "~": "water"}, "terrain": ["~~~.", "~~~.", "....", "~..~"]})
	var rects := m.blocked_rects(PackedStringArray(["water"]))
	assert_eq(rects.size(), 3, "one 3x2 block plus two singles")
	assert_eq(rects[0], Rect2i(0, 0, 3, 2))
	var covered := 0
	for r in rects:
		covered += r.size.x * r.size.y
	assert_eq(covered, 8)


func test_campus_map_is_valid() -> void:
	var m := MapData.load_file("res://data/maps/campus.json")
	assert_true(m.is_valid(), "campus errors: %s" % ", ".join(m.errors))
	for obj: Dictionary in m.objects:
		var t := str(obj.get("type"))
		var known := t == "building" or t == "gate" or Assets.props_layout.has(t)
		assert_true(known, "unknown object type " + t)
		if t == "building":
			assert_true(Assets.buildings.has(str(obj["id"])), "unknown building " + str(obj["id"]))
		assert_true(obj.has("at") or obj.has("run") or obj.has("line"), "object without position: %s" % t)


func test_campus_spawn_is_clear() -> void:
	var m := MapData.load_file("res://data/maps/campus.json")
	for sname: String in m.spawns:
		var p: Vector2 = m.spawns[sname]
		assert_true(m.in_bounds(int(p.x), int(p.y)), "spawn %s out of bounds" % sname)
		for obj: Dictionary in m.objects:
			if obj.get("type") == "building":
				var spec: Dictionary = Assets.buildings[obj["id"]]
				var r := Rect2(obj["at"][0], obj["at"][1], spec["w"], spec["d"])
				assert_false(r.has_point(p), "spawn %s inside %s" % [sname, obj["id"]])
