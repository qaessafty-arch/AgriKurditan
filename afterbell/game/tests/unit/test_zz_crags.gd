extends TestCase
## The mountains' rock (F117, F119): the same for everybody, off the roads and
## out of the camps, closed, turned the right way, and never a change to the ground.

const WALL := Vector2i(82, 57)          # a square of the gorge's side with much steep ground


func after_each() -> void:
	Settings.as_phone = OS.has_feature("mobile")
	Settings.set_value("graphics/quality", "medium", false)


func _square(c: Vector2i, fine: bool, t := RojanTerrain.new()) -> RojanCragMesh:
	RojanBeds.ready()
	var mid := RojanCrags._middle(c)
	return RojanCragMesh.build(t, Vector2(mid.x, mid.z) - Vector2.ONE * RojanCrags.CELL * 0.5, RojanCrags.CELL, mid, fine)


## A square near `c` that has rock on it.
func _full(t: RojanTerrain) -> Vector2i:
	for d in 8:
		for e in 8:
			var c := WALL + Vector2i(d, e)
			if _square(c, false, t).verts.size() > 3000:
				return c
	return WALL


func test_the_table_of_noise_is_the_shaders() -> void:
	RojanBeds.ready()
	var image := (load(RojanGrass.NOISE) as Texture2D).get_image()
	assert_near(RojanBeds.noise(Vector2(5, 9)), image.get_pixel(5, 9).r, 0.003)
	assert_near(RojanBeds.noise(Vector2(-1, 256 + 9)), image.get_pixel(255, 9).r, 0.003, "round the edges")
	var half := (image.get_pixel(5, 9).r + image.get_pixel(6, 9).r) * 0.5
	assert_near(RojanBeds.noise(Vector2(5.5, 9)), half, 0.003)


func test_every_bed_lies_on_the_one_below() -> void:
	RojanBeds.ready()
	for i in range(-40, 80):
		var thick := RojanBeds.floor_of(i + 1) - RojanBeds.floor_of(i)
		assert_true(thick > 0.5 and thick < RojanCragMesh.SINK, "bed %d is %.1f m" % [i, thick])
		assert_eq(RojanBeds.bed_at((RojanBeds.floor_of(i) + RojanBeds.floor_of(i + 1)) * 0.5), i)


func test_shader_and_ledges_agree_on_the_beds() -> void:
	var m := Rojan.terrain_material(RojanTerrain.new())
	assert_eq(m.get_shader_parameter("beds_lie"), Vector4(RojanBeds.DIP.x, RojanBeds.DIP.y, RojanBeds.BEND, RojanBeds.PERIOD))
	var code := FileAccess.get_file_as_string("res://world/rojan/rojan_rock.gdshaderinc")
	assert_true(code.contains("dot(p.xz, beds_lie.xy) + macro * beds_lie.z"))
	assert_true(FileAccess.get_file_as_string("res://world/rojan/rojan_terrain.gdshaderinc").contains("vnoise(wpos.xz / %.1f)" % RojanBeds.PATCH))


func test_everybody_gets_the_same_rock() -> void:
	var t := RojanTerrain.new()
	var c := _full(t)
	var one := _square(c, false, t)
	assert_true(one.verts.size() > 3000, "there is rock in it")
	assert_eq(one.verts, _square(c, false).verts, "another machine")
	# what is solid does not hang on the preset
	var solid: Array[PackedVector3Array] = []
	for q: Array in [["low", true], ["medium", true], ["ultra", false]]:
		Settings.set_value("graphics/quality", q[0], false)
		Settings.as_phone = q[1]
		var crags := RojanCrags.new().setup(t)
		solid.append(crags._compute(c, RojanCrags.Tier.NEAR if q[0] == "ultra" else RojanCrags.Tier.FAR).solid)
		crags.free()
	assert_eq(solid[0], solid[1])
	assert_eq(solid[0], solid[2])


func test_the_ground_is_as_it_was_and_the_rock_lies_on_it() -> void:
	var t := RojanTerrain.new()
	var c := _full(t)
	var mid := RojanCrags._middle(c)
	var m := _square(c, true, t)
	var seen := {}
	var high := 0.0
	for i in range(0, m.verts.size(), 7):
		var p := m.verts[i] + mid
		high = maxf(high, p.y - RojanStones.drawn_height(t, Vector2(p.x, p.z), seen))
	assert_true(high > 1.0, "it stands out of the slope")
	assert_true(high < 30.0, "and not in the air: %.1f m" % high)


func test_faces_look_outward() -> void:
	var m := _square(_full(RojanTerrain.new()), true)
	var wrong := 0
	for i in range(0, m.verts.size(), 3):
		var n := (m.verts[i + 2] - m.verts[i]).cross(m.verts[i + 1] - m.verts[i])
		if n.length() > 0.01 and n.normalized().dot(m.norms[i]) < 0.2:
			wrong += 1
	assert_true(wrong * 100 <= m.verts.size() / 3, "%d of %d triangles" % [wrong, m.verts.size() / 3])


func test_roads_camps_and_paths_are_clear() -> void:
	var t := RojanTerrain.new()
	RojanBeds.ready()
	for id: String in ["cliff_post", "gorge_camp"]:
		var pl: Dictionary = RojanTerrain.PLACES[id]
		for k in 24:
			assert_eq(RojanCragMesh.room(t, pl.at + Vector2.from_angle(TAU * k / 24.0) * (float(pl.radius) - 0.1)), 0.0, id)
	var by_road := 0
	for x in range(76, 90):
		for z in range(48, 64):
			var c := Vector2i(x, z)
			var mid := RojanCrags._middle(c)
			if t.road_distance(Vector2(mid.x, mid.z)) > 40.0:
				continue
			var m := _square(c, false, t)
			var seen := {}
			for i in range(0, m.verts.size(), 5):
				var p := m.verts[i] + mid
				var q := Vector2(p.x, p.z)
				if t.road_distance(q) < RojanTerrain.ROAD_HALF + 2.0 and p.y > RojanStones.drawn_height(t, q, seen) + 0.05:
					by_road += 1
	assert_eq(by_road, 0, "no rock on a road")


func test_patrols_do_not_walk_into_it() -> void:
	var t := RojanTerrain.new()
	RojanBeds.ready()
	for id: String in RojanForces.BEATS:
		var b: Dictionary = RojanForces.BEATS[id]
		if RojanBeds.here(b.at) <= 0.0:
			continue
		var steep := 0
		for k in 32:
			var p := (b.at as Vector2) + Vector2.from_angle(TAU * k / 32.0) * float(b.radius) * 0.85
			steep += int(t.normal(p.x, p.y, 4.0).y < RojanCragMesh.STEEP.x and RojanCragMesh.room(t, p) > 0.0)
		assert_true(steep <= 10, "%s: rock on %d of 32 points of its round" % [id, steep])


func test_the_other_mountains_have_rock_and_the_villages_none() -> void:
	RojanBeds.ready()
	var t := RojanTerrain.new()
	assert_eq(RojanBeds.here(Vector2(-1120, -560)), 0.0, "the Old Village is not the dry Cliff Country")
	assert_eq(RojanBeds.here(RojanTerrain.PLACES.cliff_post.at), 1.0)
	# a wide look at each side of the map: somewhere there are ledges
	for at: Vector2 in [Vector2(-240, -1800), Vector2(1330, -2480), Vector2(60, 2480), Vector2(-1700, -300)]:
		var most := 0
		for d in 6:
			for e in 6:
				var c := Vector2i(((at + Vector2.ONE * RojanTerrain.HALF) / RojanCrags.CELL).floor()) + Vector2i(d, e)
				most = maxi(most, _square(c, false, t).verts.size())
		assert_true(most > 1500, "rock near %s (%d)" % [at, most])
	for id: String in RojanTerrain.PLACES:
		var pl: Dictionary = RojanTerrain.PLACES[id]
		for k in 24:
			assert_eq(RojanCragMesh.room(t, pl.at + Vector2.from_angle(TAU * k / 24.0) * (float(pl.radius) - 0.1)), 0.0, id)


## Two squares are worked out apart, perhaps on two threads: where they meet
## they must find the same rock, or there is a slit to see through.
func test_squares_meet() -> void:
	var t := RojanTerrain.new()
	var c := _full(t)
	var a := _square(c, false, t)
	var b := _square(c + Vector2i(1, 0), false, t)
	var n := a._n
	for j in n:
		assert_near(a._keep[j * n + n - 1], b._keep[j * n], 0.0001, "row %d" % j)


## They stopped along the squares they come in, a patch with straight sides (F119).
func test_the_ledges_end_before_their_squares_do() -> void:
	for reach: float in [120.0, 240.0, 340.0, 600.0]:
		var s := RojanCrags.sinks(reach)
		assert_true(s.x > 30.0 and s.y > s.x + 30.0, "whole near by, then gradually: %s" % s)
		assert_true(s.y <= reach - RojanCrags.CELL * sqrt(2.0) * 0.5 + 0.2, "gone at the nearest corner of a square not built: %s" % s)


func test_what_is_near_is_solid_and_goes_away_again() -> void:
	Settings.set_value("graphics/quality", "low", false)
	Settings.as_phone = true
	var t := RojanTerrain.new()
	var c := _full(t)
	var crags := RojanCrags.new().setup(t)
	add_child(crags)
	var at := RojanCrags._middle(c)
	crags.build_all_now(at)
	assert_true(crags.cells.has(c))
	assert_true(crags.cells[c].has_node(^"Solid"), "even on the leanest phone")
	crags._refresh(at + Vector3(-1900, 0, 0))
	assert_true(crags.cells.is_empty())
	crags.free()


func test_a_square_is_worked_out_in_time() -> void:
	var t := RojanTerrain.new()
	var c := _full(t)
	var t0 := Time.get_ticks_msec()
	var m := _square(c, false, t)
	var coarse := Time.get_ticks_msec() - t0
	t0 = Time.get_ticks_msec()
	var f := _square(c, true, t)
	print("       crag square: coarse %d ms, %d triangles; fine %d ms, %d triangles" % [coarse, m.verts.size() / 3, Time.get_ticks_msec() - t0, f.verts.size() / 3])
	assert_true(m.verts.size() / 3 < 9000)
	assert_true(f.verts.size() / 3 < 40000)


func test_blocks_lie_at_the_feet_of_the_cliffs() -> void:
	var t := RojanTerrain.new()
	var crags := RojanCrags.new().setup(t)
	var n := 0
	var best := Vector2i.ZERO
	var most := 0
	for x in range(76, 90):
		for z in range(44, 68):
			var c := Vector2i(x, z)
			var mid := RojanCrags._middle(c)
			var here := 0
			var found := crags._fallen(c, Vector2(mid.x, mid.z) - Vector2.ONE * RojanCrags.CELL * 0.5, mid)
			for kind: int in found:
				here += (found[kind] as Array).size()
			n += here
			if here > most:
				most = here
				best = c
	print("       %d blocks, most (%d) in square %s round %s" % [n, most, best, RojanCrags._middle(best)])
	assert_true(n > 150 and most <= RojanCrags.TRIES, "%d blocks" % n)
	crags.free()
