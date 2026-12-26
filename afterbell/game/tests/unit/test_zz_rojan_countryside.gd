extends TestCase
## Stage 1 of the vertical slice (docs/claude/VERTICAL_SLICE_PLAN.md): the
## country round the Old Village. A wood and a meadow within a short walk,
## a footpath through them, crops behind hedges and walls; trees with bark
## and small leaves; ground and grass that stream without holding a frame.

var rj: Rojan


func before_each() -> void:
	Campaign.new_campaign()


func after_each() -> void:
	if is_instance_valid(rj):
		rj.queue_free()
	rj = null
	get_tree().paused = false
	await frames(2)


func _load() -> void:
	rj = (load(Rojan.SCENE_PATH) as PackedScene).instantiate()
	add_child(rj)
	await physics_frames(10)


func _village() -> Vector2:
	return RojanTerrain.PLACES.old_village.at


func test_a_wood_and_a_meadow_lie_a_short_walk_from_the_village() -> void:
	RojanForest.plan(RojanTerrain.new())
	var wood := INF
	for s: Array in RojanForest.stands:
		wood = minf(wood, _village().distance_to(s[0]) - float(s[1]))
	var meadow := INF
	for m: Array in RojanForest.meadows:
		meadow = minf(meadow, _village().distance_to(m[0]) - float(m[1]))
	assert_between(wood, 100.0, 250.0, "the nearest wood's edge: %.0f m" % wood)
	assert_between(meadow, 95.0, 250.0, "the nearest meadow's edge: %.0f m" % meadow)


func test_the_footpath_joins_the_village_the_wood_and_the_meadow() -> void:
	var t := RojanTerrain.new()
	RojanForest.plan(t)
	var line: PackedVector2Array = RojanTrails.lines()[0]
	var in_wood := 0
	var meadow_near := INF
	for i in line.size():
		var p := line[i]
		in_wood += 1 if RojanForest.weight(p) > 0.6 else 0
		meadow_near = minf(meadow_near, p.distance_to(RojanForest.MEADOWS[1][0]) - float(RojanForest.MEADOWS[1][1]))
		assert_true(t.river_distance(p) > 20.0, "dry at %s" % p)
		if i > 0:
			var run := p.distance_to(line[i - 1])
			if run > 0.5:
				var grade := absf(t.height(p.x, p.y) - t.height(line[i - 1].x, line[i - 1].y)) / run
				assert_true(grade < 0.75, "walkable at %s (grade %.2f)" % [p, grade])
	assert_true(in_wood >= 8, "it goes through the wood (%d points)" % in_wood)
	assert_true(meadow_near < 5.0, "it comes out by the meadow (%.0f m)" % meadow_near)
	for e: Vector2 in [line[0], line[-1]]:
		assert_true(e.distance_to(_village()) < 100.0, "both ends at the village (%s)" % e)
	# worn into the ground: the mask is a distance
	var made := RojanTrails.mask()
	var img := (made[0] as ImageTexture).get_image()
	var box: Rect2 = made[1]
	for p in line.slice(5, -5):   # unbroken: on a coarser mask it came out dashed
		var q := p - box.position
		assert_true(img.get_pixel(int(q.x), int(q.y)).r * RojanTrails.REACH < 0.8, "the path is on the mask at %s" % p)
	for x in img.get_width():
		assert_true(img.get_pixel(x, 0).r > 0.95 and img.get_pixel(x, img.get_height() - 1).r > 0.95, "its rim is clear, so nothing smears outward")


func test_nothing_stands_on_the_footpath() -> void:
	await _load()
	var mid: Vector2 = RojanTrails.lines()[0][RojanTrails.lines()[0].size() / 3]
	var at := rj.terrain.ground(mid)
	rj.trees.build_all_now(at)
	rj.scatter.build_all_now(at)
	var trees := 0
	for p: Vector3 in rj.trees.trees_near(mid, 300.0):
		trees += 1
		assert_true(RojanTrails.distance(Vector2(p.x, p.z)) > 2.0, "no tree on the path at %s" % p)
	assert_true(trees > 100, "trees beside it (%d)" % trees)
	for cell: Node3D in rj.scatter.cells.values():
		for p: Vector3 in cell.get_meta("spots", PackedVector3Array()):
			assert_true(RojanTrails.distance(Vector2(p.x, p.z)) > 2.0, "no rock or shrub on it at %s" % p)
	rj.grass.build_all_now(at)
	for mi: MultiMeshInstance3D in rj.grass.cells.values():
		for p: Vector3 in mi.get_meta("roots", PackedVector3Array()):
			assert_true(RojanTrails.distance(Vector2(p.x, p.z)) > 0.55, "no grass on it at %s" % p)


func test_the_fields_lie_clear_and_are_the_same_every_time() -> void:
	await _load()
	var node := rj.settlements.get_node("Fields") as Node3D
	var fields: Array = node.get_meta("fields")
	assert_true(fields.size() >= 4, "fields round the village (%d)" % fields.size())
	var t := rj.terrain
	var crops := {}
	for f: Array in fields:
		crops[f[2]] = true
		for p: Vector2 in RojanFields.points(f[0], f[1]):
			assert_true(t.road_distance(p) >= 7.0, "off the road at %s" % p)
			assert_true(t.river_distance(p) >= 24.0, "off the river at %s" % p)
			assert_true(RojanTrails.distance(p) >= 3.5, "off the path at %s" % p)
			assert_true(RojanForest.weight(p) <= 0.15, "out of the wood at %s" % p)
		for o: Array in fields:
			assert_true(o == f or (o[0] as Vector2).distance_to(f[0]) >= 31.0, "apart from each other")
	assert_true(crops.size() >= 2, "more than one crop")
	# the canopy lies on the ground, low enough to wade
	var a := (node.get_node("Canopy") as MeshInstance3D).mesh.surface_get_arrays(0)
	var vs := a[Mesh.ARRAY_VERTEX] as PackedVector3Array
	for i in range(0, vs.size(), 37):
		var q := vs[i] + node.position
		assert_between(q.y - t.height(q.x, q.z), -0.2, 0.6, "the crop is on the ground at %s" % q)
	assert_true(vs.size() / 3 < 8000, "all fields: %d triangles" % (vs.size() / 3))
	var first := str(fields)
	rj.queue_free()
	await frames(2)
	await _load()
	assert_eq(str(rj.settlements.get_node("Fields").get_meta("fields")), first, "the same fields on every machine")


func test_trunks_wear_bark_and_leaves_fall_one_by_one() -> void:
	var bark := RojanTrees.bark_material()
	assert_true((bark.get_shader_parameter("albedo_tex") as Texture2D).resource_path.contains("nature/Bark_"), "the painted kit's bark, not planks")
	# simplifying must not smear the whole picture over one side of a limb
	for level: String in ["near", "light", "lean"]:
		var a := RojanTreeShape.arrays("oak", 0, level)[0]
		var uv := a[Mesh.ARRAY_TEX_UV] as PackedVector2Array
		var ix := a[Mesh.ARRAY_INDEX] as PackedInt32Array
		var smeared := 0
		for i in range(0, ix.size(), 3):
			if absf(uv[ix[i]].x - uv[ix[i + 1]].x) > 0.8 or absf(uv[ix[i]].x - uv[ix[i + 2]].x) > 0.8:
				smeared += 1
		assert_true(smeared <= ix.size() / 3 * 0.05, "%s: %d smeared" % [level, smeared])
	# every card its own number, spread evenly: the season takes them by it
	var under := 0
	var seen := {}
	var uv2 := RojanTreeShape.arrays("oak", 0, "near")[1][Mesh.ARRAY_TEX_UV2] as PackedVector2Array
	for q in uv2:
		assert_true(q.y >= 0.0 and q.y <= 1.0 and q.x >= 0.0 and q.x <= 1.0)
		seen[q.y] = true
	for y: float in seen:
		under += 1 if y < 0.5 else 0
	assert_true(seen.size() > 300, "leaves have their own numbers (%d)" % seen.size())
	assert_between(float(under) / seen.size(), 0.38, 0.62, "half of them gone at half the season")


func test_the_ground_is_merged_right_and_quickly() -> void:
	# the nine chunks' heights became one collision map value by value: 4 ms
	# of a frame here. Whole rows now; the seams must still fit
	var t := RojanTerrain.new()
	var c := RojanChunks.new().setup(t, ShaderMaterial.new())
	add_child(c)
	c.build_all_now(t.ground(Vector2(-1270, -650)))
	var hm := (c.ground.get_child(0) as CollisionShape3D).shape as HeightMapShape3D
	assert_eq(hm.map_data.size(), hm.map_width * hm.map_depth, "every height once")
	var x0 := c.ground.position.x - (hm.map_width - 1) * RojanChunks.NEAR_STEP * 0.5
	var z0 := c.ground.position.z - (hm.map_depth - 1) * RojanChunks.NEAR_STEP * 0.5
	for j in range(0, hm.map_depth, 16):
		for i in range(0, hm.map_width, 16):
			var want := t.height(x0 + i * RojanChunks.NEAR_STEP, z0 + j * RojanChunks.NEAR_STEP)
			assert_near(hm.map_data[j * hm.map_width + i], want, 0.01, "height at %d,%d" % [i, j])
	c.queue_free()


func test_grass_grows_off_the_main_thread() -> void:
	# a cell reads the ground some two thousand times: 10-20 ms that used to
	# land in the frame as the player walked
	await _load()
	var g := rj.grass
	g.focus = Node3D.new()
	add_child(g.focus)
	g.focus.global_position = rj.terrain.ground(Vector2(-600, 700))
	g._process(1.0)
	assert_false(g._job.is_empty(), "the next cell is grown by a worker")
	var c: Vector2i = g._job.cell
	assert_false(g.cells.has(c), "and put in place later")
	g._finish_job()
	assert_true(g.cells.has(c), "then it stands")
	var by_job := g._grow(c, 0.0)
	assert_eq(str(by_job.roots), str(g._grow(c, 0.0).roots), "the same grass either way")
	var stood := g.focus
	g.focus = rj.player
	stood.queue_free()


func test_desert_rocks_lose_their_orange() -> void:
	await _load()
	var seen := 0
	for path: String in RojanScatter.all_paths():
		if not RojanLite.is_desert(path):
			continue
		seen += 1
		var m := RojanPreload.fetch(path) as Mesh
		assert_true(m.surface_get_material(0) is ShaderMaterial, "%s is greyed near" % path)
		var lite := RojanLite.of(m)
		if lite:
			var cols := lite.surface_get_arrays(0)[Mesh.ARRAY_COLOR] as PackedColorArray
			var sat := 0.0
			for q in cols:
				sat += q.s / cols.size()
			assert_true(sat < 0.3, "%s far copy: saturation %.2f" % [path, sat])
	assert_true(seen >= 2, "desert rocks found (%d)" % seen)
