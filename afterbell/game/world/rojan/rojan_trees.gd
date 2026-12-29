class_name RojanTrees
extends Node3D
## Rojan's trees (S5, docs/ROJAN_SLICE.md): open oak woodland on the
## valley sides, the Zagros oak belt; poplars by the river. Built in code:
## the tree scans Poly Haven offers are 150k to 17M triangles each, far
## over a phone's budget for a tree placed hundreds of times.
##
##  oak     a short trunk that forks into a few limbs under a broad, lumpy
##          crown: the low, round-crowned oaks of the Zagros woodland;
##  poplar  a tall, narrow crown on a straight trunk, the poplars grown
##          along streams (and cut for roof beams).
##
## Each kind comes in VARIANTS meshes (bark and leaves, about 300-450
## triangles). The map is cut into CELL-metre cells, filled from their own
## seed near the focus and dropped when far: one MultiMeshInstance3D per
## cell and variant (one per far forest cell). A cell is planted on a
## worker thread and put in the scene on the main thread. Trunks near the
## focus are solid (a shared cylinder each).
##
## The leaves are one ShaderMaterial shared by every tree: the season sets
## how many leaves there are (none in winter, the oaks are deciduous) and
## their colour (gold and brown in autumn), and the wind sways the crowns.
## Where trees grow is a pure rule (fits), tested on its own.

const CELL := 256.0
## The share of open woodland that stands in groups round an older oak.
const YOUNG := 0.5
## Places tried for each tree wanted; most fall on road, rock or open meadow.
const TRIES := 7
## oak bark, a photo 1 m round and 2 m tall (Poly Haven, CC0)
const BARK := "res://assets/rojan/textures/jolcham_oak_bark_01/jolcham_oak_bark_01_%s_1k.jpg"
const RADIUS := 620.0           ## cells within this are filled
const SOLID := 120.0            ## cells within this get solid trunks
const VARIANTS := 3
## oak belt: from the valley floor up to here (m), on slopes up to this
const OAK_TOP := 520.0
const OAK_SLOPE := 0.42
## per cell at full density, before the woodland noise thins it
const OAKS := 70
const POPLARS := 26
## the forest slice (RojanForest): one candidate tree per SQUARE metres,
## the most trees a cell holds, the least room between two trunks (m), and
## understorey bushes tried per cell
const SQUARE := 4.0
const FOREST_CAP := 1400
const SPACING := 5.0
const BUSH_TRIES := 500

var terrain: RojanTerrain
var focus: Node3D
var keep_clear: Array = []      ## [Vector2 centre, radius]: buildings
var _clear := []                ## the same as the worker reads it: the list itself may grow meanwhile
var density := 1.0
## Shapes per kind and fill radius, by quality preset (fewer meshes and a
## shorter reach are fewer draw calls on phones; S5 measurement).
var variants := VARIANTS
var reach := RADIUS
## Forest cells (RojanForest.touches) are drawn in full only within
## forest_full; past it, out to far_reach, their trees are far crowns (one
## card set a tree): a closed stand in full is too many triangles.
var forest_full := 300.0
## The same for the open woodland (m).
var open_full := 540.0
## shapes per forest species: the mix of species gives the variety, and
## each shape is a draw call a cell
var forest_variants := 1
var far_reach := 0.0
var meshes := {}                ## kind -> Array[Mesh]
var cells := {}                 ## Vector2i -> Node3D
var _last := Vector3(INF, 0, INF)
var _queue: Array[Vector2i] = []
var _job := {}                  ## the cell being planted on a worker thread
var _noise := FastNoiseLite.new()

static var _trunks := {}        ## shared trunk colliders by radius step
static var bark: ShaderMaterial


func setup(t: RojanTerrain) -> RojanTrees:
	terrain = t
	name = "Trees"
	RojanForest.plan(t)
	density = Settings.quality_value(0.45, 0.7, 1.0, 1.25)
	variants = int(Settings.quality_value(1, 2, VARIANTS, VARIANTS))
	reach = Settings.quality_value(440.0, 540.0, RADIUS, RADIUS)
	open_full = Settings.phone_value(150.0, reach)
	forest_full = Settings.phone_value(115.0, Settings.quality_value(150.0, 220.0, 320.0, 420.0))
	forest_variants = int(Settings.quality_value(1, 1, 2, VARIANTS))
	far_reach = far_reach_for_preset()
	_noise.seed = t.seed + 11
	_noise.frequency = 1.0 / 420.0
	_noise.fractal_octaves = 3
	for kind: String in ["oak", "poplar"] + RojanForest.KINDS:
		var list: Array[Mesh] = []
		for v in variants:
			list.append(tree_mesh(kind, v))
		meshes[kind] = list
	return self


## How far forest cells draw far crowns on the current preset (m). The
## ground takes the canopy's colour past it (Rojan.terrain_material).
static func far_reach_for_preset() -> float:
	return Settings.quality_value(440.0, 1100.0, 1500.0, 1900.0)


static func bark_material() -> ShaderMaterial:
	if bark == null:
		# the tint: less red than the photo
		bark = RojanMoss.model(load(BARK % "diff"), load(BARK % "nor_gl"), Color(0.8, 0.84, 0.88), true)
	return bark


## Where a kind grows: oaks on the valley sides below the oak line and not
## on cliffs, in the woodland patches (`wood` 0..1, from noise); poplars
## close by the water. `river` is the distance to the river's centre.
static func fits(kind: String, slope: float, height: float, river: float, wood: float, roll: float) -> bool:
	match kind:
		"oak":
			if height > OAK_TOP or slope > OAK_SLOPE or river < 18.0:
				return false
			# open woodland: thicker in the patches, a few trees between
			return roll < clampf((wood - 0.42) * 3.0, 0.04, 1.0)
		"poplar":
			return river > 9.5 and river < 26.0 and slope < 0.22
	return false


## One tree's mesh: two surfaces, bark then leaves. `v` picks a variant.
static func tree_mesh(kind: String, v: int) -> ArrayMesh:
	return RojanTreeShape.build(kind, v)


## A trunk from the ground to b: it spreads at the foot, where the roots go
## in, then tapers.
static func _trunk(st: SurfaceTool, b: Vector3, ra: float, rb: float) -> void:
	var foot := b * (0.4 / b.y)
	_limb(st, Vector3.DOWN * 0.1, foot, ra * 1.75, ra * 1.08, 8)
	_limb(st, foot, b, ra * 1.08, rb, 8, 0.25)


## A tapered limb from a to b. The bark runs once round it and one photo
## every two metres along it (`v0` is where along the photo it starts).
static func _limb(st: SurfaceTool, a: Vector3, b: Vector3, ra: float, rb: float, sides := 6, v0 := 0.0) -> void:
	var long := a.distance_to(b) * 0.5
	var axis := (b - a).normalized()
	var side := axis.cross(Vector3.FORWARD if absf(axis.dot(Vector3.FORWARD)) < 0.9 else Vector3.RIGHT).normalized()
	var up := axis.cross(side)
	for i in sides:
		var a0 := TAU * i / sides
		var a1 := TAU * (i + 1) / sides
		var o0 := side * cos(a0) + up * sin(a0)
		var o1 := side * cos(a1) + up * sin(a1)
		var p00 := a + o0 * ra
		var p01 := a + o1 * ra
		var p10 := b + o0 * rb
		var p11 := b + o1 * rb
		var u0 := float(i) / sides
		var u1 := float(i + 1) / sides
		for c: Array in [[p00, u0, 0.0], [p10, u0, long], [p01, u1, 0.0], [p01, u1, 0.0], [p10, u0, long], [p11, u1, long]]:
			st.set_normal(((c[0] as Vector3) - (a if c[2] == 0.0 else b)).normalized())
			st.set_uv(Vector2(c[1], v0 + float(c[2])))
			st.add_vertex(c[0])


# --- streaming ----------------------------------------------------------

func _process(_delta: float) -> void:
	if focus == null or not is_instance_valid(focus):
		return
	var p := focus.global_position
	if Vector2(p.x - _last.x, p.z - _last.z).length() > 40.0:
		_last = p
		_refresh(p)
	# a cell's trees are planted on a worker thread (a forest cell took
	# 0.25-0.4 s here, a stall on the main thread) and put in the scene
	# here once done; one job at a time
	if _job.is_empty() and not _queue.is_empty():
		var c: Vector2i = _queue.pop_front()
		var mode := _mode(c, _last)
		if not cells.has(c) and mode != "":
			var job := {"cell": c, "mode": mode, "result": {}}
			_clear = _clear_near(c)
			job.task = BackWork.add(func() -> void: job.result = _compute(c, mode))
			_job = job
	elif not _job.is_empty() and BackWork.done(_job.task):
		BackWork.finish(_job.task)
		var c: Vector2i = _job.cell
		if not cells.has(c) and _mode(c, _last) == _job.mode:
			_apply(c, _job.mode, _job.result)
		elif not cells.has(c) and _mode(c, _last) != "":
			_queue.push_front(c)   # the focus moved on meanwhile
		_job = {}


func _exit_tree() -> void:
	_finish_job()


## Waits for the worker's job, if any, and drops it.
func _finish_job() -> void:
	if not _job.is_empty():
		BackWork.drop(_job.task)
		if not cells.has(_job.cell):
			_queue.push_front(_job.cell)
		_job = {}


## Something was built within `r` of `at` (keep_clear has it): any tree cell
## with a tree there is planted again.
func clear_again(at: Vector2, r: float) -> void:
	_finish_job()
	for c: Vector2i in cells.keys():
		if (_origin(c) + Vector2.ONE * CELL * 0.5).distance_to(at) > r + 3.0 + CELL * 0.71:
			continue
		_clear = _clear_near(c)
		var touched := false
		for s: Vector3 in (cells[c] as Node3D).get_meta("spots", PackedVector3Array()):
			if Vector2(s.x, s.z).distance_to(at) < r + 3.0 and _kept_clear(Vector2(s.x, s.z)):
				touched = true
				break
		if touched:
			(cells[c] as Node3D).queue_free()
			cells.erase(c)
			_build(c)


## Fills the cells near `at` at once (first frame, tests); the rest are
## queued and built one a frame, so loading the map does not wait on them.
func build_all_now(at: Vector3, now_reach := 300.0) -> void:
	_finish_job()
	_last = at
	_refresh(at)
	while not _queue.is_empty() and _cell_distance(_queue[0], at) <= now_reach:
		_build(_queue.pop_front())
		await LoadPacer.breathe()


func _cell_distance(c: Vector2i, p: Vector3) -> float:
	var lo := _origin(c)
	var q := Vector2(clampf(p.x, lo.x, lo.x + CELL), clampf(p.z, lo.y, lo.y + CELL))
	return q.distance_to(Vector2(p.x, p.z))


func _origin(c: Vector2i) -> Vector2:
	return Vector2(c) * CELL - Vector2.ONE * RojanTerrain.HALF


## How cell `c` is drawn from `p`: "near" (full trees, solid trunks),
## "full", "far" (crowns only) or "" (empty). `built` is how it is
## drawn now: a built cell keeps its way half a cell longer, so walking
## along a border does not rebuild it back and forth.
func _mode(c: Vector2i, p: Vector3, built := "") -> String:
	var d := _cell_distance(c, p)
	var slack := CELL * 0.5 if built != "" else 0.0
	var forest := RojanForest.touches(_origin(c), CELL)
	if d <= SOLID:
		return "near"
	if d <= (minf(reach, forest_full) if forest else open_full) + (slack if built == "full" else 0.0):
		return "full"
	if d <= far_reach + (slack if built == "far" else 0.0):
		return "far"
	return ""


func _refresh(p: Vector3) -> void:
	for c: Vector2i in cells.keys():
		var built := str((cells[c] as Node3D).get_meta("mode", ""))
		if _mode(c, p, built) != built:
			(cells[c] as Node3D).queue_free()
			cells.erase(c)
	var n := int(RojanTerrain.SIZE / CELL)
	var want: Array[Vector2i] = []
	for x in n:
		for z in n:
			var c := Vector2i(x, z)
			if not cells.has(c) and _mode(c, p) != "":
				want.append(c)
	want.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return _cell_distance(a, p) < _cell_distance(b, p))
	_queue = want


## Builds cell c now, on this thread.
func _build(c: Vector2i) -> void:
	var mode := _mode(c, _last)
	_clear = _clear_near(c)
	_apply(c, mode, _compute(c, mode))


## Where cell c's trees stand when drawn as `mode`: {per: kind -> Array
## (per variant) of Transform3D, spots: every trunk's base}. Reads the
## terrain and the forest's rules only, so it runs on a worker thread.
func _compute(c: Vector2i, mode: String) -> Dictionary:
	var origin := _origin(c)
	var centre := Vector3(origin.x + CELL * 0.5, 0.0, origin.y + CELL * 0.5)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(Vector3i(c.x, c.y, terrain.seed + 5))
	var per := {}               ## kind -> Array (per variant) of Transform3D
	var spots := PackedVector3Array()
	# the open woodland (drawn as far crowns in a far cell)
	for kind: String in ["oak", "poplar"]:
		var count := int(round(float(OAKS if kind == "oak" else POPLARS) * density))
		var found := 0
		var group := PackedVector2Array()   # the oak a group stands round, then its young ones
		for t in count * TRIES:
			var p := origin + Vector2(rng.randf(), rng.randf()) * CELL
			var roll := rng.randf()
			var v := rng.randi() % variants
			var sc := rng.randf_range(0.8, 1.25)
			var yaw := rng.randf() * TAU
			var young := rng.randf() < YOUNG and kind == "oak"
			if young:
				# seeded by an old oak near by; few are planted in all,
				# since where no old one took root none of these does either
				if group.is_empty():
					continue
				p = group[0] + Vector2.from_angle(yaw) * lerpf(4.0, 15.0, roll)
				if Array(group).any(func(o: Vector2) -> bool: return o.distance_to(p) < 3.2) \
						or not Rect2(origin, Vector2.ONE * CELL).has_point(p):
					continue
				roll = 0.0
				sc *= 0.72
			else:
				group.clear()
				sc *= 1.08
			if found >= 400 or not _open(p) or RojanForest.weight(p) > 0.3:
				continue
			var slope := 1.0 - terrain.normal(p.x, p.y, 3.0).y
			var h := terrain.height(p.x, p.y)
			if not fits(kind, slope, h, terrain.river_distance(p), _noise.get_noise_2d(p.x, p.y) * 0.5 + 0.5, roll):
				continue
			_plant(per, kind, v, Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * sc), Vector3(p.x, h - 0.15, p.y) - centre))
			spots.append(Vector3(p.x, h - 0.15, p.y))
			group.append(p)
			found += 1
	if RojanForest.touches(origin, CELL):
		RojanStand.fill(self, rng, origin, centre, mode, per, spots)
	if mode == "far":
		_settle(c, centre, per)
	return {"per": per, "spots": spots}


## Far trees stand on the ground as it is drawn there: its mesh is coarse,
## and cuts a summit or a ridge lower, where they would hang in the air.
func _settle(c: Vector2i, centre: Vector3, per: Dictionary) -> void:
	var off := (c - RojanChunks.key_of(_last)).abs()
	var step := RojanChunks.step_for(maxi(off.x, off.y))
	for kind: String in per:
		for list: Array in per[kind]:
			for i in list.size():
				var xf: Transform3D = list[i]
				var drawn := RojanChunks.drawn_height(terrain, xf.origin.x + centre.x, xf.origin.z + centre.z, step)
				if drawn - 0.15 < xf.origin.y:
					xf.origin.y = drawn - 0.15
					list[i] = xf


## Puts cell c's trees (from _compute) in the scene: a MultiMesh a kind
## and variant (one for a far cell), solid trunks near by.
func _apply(c: Vector2i, mode: String, data: Dictionary) -> void:
	var per: Dictionary = data.per
	var spots: PackedVector3Array = data.spots
	var node := Node3D.new()
	node.name = "Trees_%d_%d" % [c.x, c.y]
	var origin := _origin(c)
	node.position = Vector3(origin.x + CELL * 0.5, 0.0, origin.y + CELL * 0.5)
	var near := mode == "near"
	node.set_meta("near", near)
	node.set_meta("mode", mode)
	add_child(node)
	cells[c] = node
	var body: StaticBody3D = null
	if mode == "far":
		var batch := RojanForest.far_batch(per, far_reach + 80.0)
		if batch != null:
			node.add_child(batch)
		node.set_meta("spots", spots)
		return
	# a wood is drawn by quarters of its cell, so the trees behind the
	# player and far across the cell do not cost what the near ones do
	var forest := RojanForest.touches(origin, CELL)
	var quarters: Array[Dictionary] = [{}, {}, {}, {}]
	for kind: String in per:
		var lists: Array = per[kind]
		for v in lists.size():
			var list: Array = lists[v]
			if list.is_empty():
				continue
			if near and kind != "bush":
				if body == null:
					body = StaticBody3D.new()
					body.set_meta(&"struck", "wood")   # GunImpact
				# a shape owner a trunk on the one body and shared cylinders,
				# no node a trunk: a node and a shape each took 0.1 s for a
				# forest cell
				for xf: Transform3D in list:
					var own := body.create_shape_owner(body)
					body.shape_owner_add_shape(own, trunk_shape(xf.basis.get_scale().x))
					body.shape_owner_set_transform(own, Transform3D(Basis.IDENTITY, xf.origin + Vector3(0, 1.5, 0)))
			# the stand's trees cast shadows only near by (a closed stand
			# doubles its cost in the shadow pass); bushes never do
			var shade := near or (_cell_distance(c, _last) < float(Settings.phone_value(0.0, 260.0)) and kind in ["oak", "poplar"] and not forest)
			for q in 4 if forest else 1:
				var part := list
				if forest:
					part = list.filter(func(xf: Transform3D) -> bool: return _quarter(xf.origin) == q)
					if part.is_empty():
						continue
					if not quarters[q].has(kind):
						quarters[q][kind] = []
					(quarters[q][kind] as Array).append(part)
				var mm := MultiMesh.new()
				mm.transform_format = MultiMesh.TRANSFORM_3D
				mm.mesh = meshes[kind][v]
				mm.instance_count = part.size()
				for i in part.size():
					mm.set_instance_transform(i, part[i])
				var mi := MultiMeshInstance3D.new()
				mi.name = "%s_%d_%d" % [kind, v, q]
				RojanNearTrees.source(mi, kind, v, part)
				mi.multimesh = mm
				mi.visibility_range_end = forest_full + 30.0 if forest else open_full + CELL
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shade and kind != "bush" else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				node.add_child(mi)
	# a wood's quarters further off are far crowns, as whole cells are later
	for q in 4 if forest else 0:
		var crowns := RojanForest.far_batch(quarters[q], far_reach + 80.0)
		if crowns != null:
			crowns.name = "crowns_%d" % q
			crowns.visibility_range_begin = forest_full + 30.0
			node.add_child(crowns)
	if body != null:
		node.add_child(body)   # after its shapes: one build of the body, not one a trunk
	node.set_meta("spots", spots)


## Which quarter of its cell a tree stands in, from its place about the middle.
static func _quarter(at: Vector3) -> int:
	return (1 if at.x >= 0.0 else 0) + (2 if at.z >= 0.0 else 0)


## A trunk's collider for a tree at `scale`: one shared cylinder per
## 5 cm of radius.
static func trunk_shape(scale: float) -> CylinderShape3D:
	var k := int(round(scale * 6.0))
	if not _trunks.has(k):
		var shape := CylinderShape3D.new()
		shape.radius = 0.3 * k / 6.0
		shape.height = 3.0
		_trunks[k] = shape
	return _trunks[k]


## Whether a tree may stand at p at all: on the map, off the roads, the
## places and the buildings.
func _open(p: Vector2) -> bool:
	return terrain.inside(p, 60.0) and terrain.road_distance(p) >= 8.0 and RojanTrails.distance(p, 12.0) > 2.4 and terrain.place_at(p) == "" and not _kept_clear(p)


## Adds one instance of `kind` (variant v) to `per`.
func _plant(per: Dictionary, kind: String, v: int, xf: Transform3D) -> void:
	if not per.has(kind):
		var lists: Array = []
		for i in variants:
			lists.append([])
		per[kind] = lists
	(per[kind][v] as Array).append(xf)


## What of keep_clear reaches into cell `c`.
func _clear_near(c: Vector2i) -> Array:
	var at := _origin(c) + Vector2.ONE * CELL * 0.5
	return keep_clear.filter(func(k: Array) -> bool: return at.distance_to(k[0]) < float(k[1]) + 3.0 + CELL * 0.71)


func _kept_clear(p: Vector2) -> bool:
	for k: Array in _clear:
		if p.distance_to(k[0]) < float(k[1]) + 3.0:
			return true
	return false


## Every tree's base within `r` of p (tests).
func trees_near(p: Vector2, r: float) -> PackedVector3Array:
	var out := PackedVector3Array()
	for c: Vector2i in cells:
		for s: Vector3 in (cells[c] as Node3D).get_meta("spots", PackedVector3Array()):
			if Vector2(s.x, s.z).distance_to(p) <= r:
				out.append(s)
	return out
