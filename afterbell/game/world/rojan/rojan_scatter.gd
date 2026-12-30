class_name RojanScatter
extends Node3D
## Rocks and plants over the Rojan map, from the baked painted kit and a few
## Poly Haven scans (assets/rojan/*/<asset>_game*.res). The map is cut into CELL-metre
## cells; each cell near the focus is filled from its own seed, so the same
## spot always holds the same rocks, and dropped again once far away.
##
## One MultiMeshInstance3D per cell and model keeps the draw calls few;
## because the cells are small, the meshes' automatic LODs (chosen per
## instance node) and each kind's visibility range work cell by cell.
## Boulders near the focus are solid (a cylinder each).
##
## Budgets per cell (4096 m2), tuned for a phone: plants on gentle ground
## below the snow, rocks wherever slopes are steep, nothing on roads or
## the levelled places.

const CELL := 64.0
const KINDS := {
	# kind: [folder, assets, per cell, scale range, visible to (m), radius kept (m)]
	# "painted" is the Stylized Nature MegaKit, baked true to size
	# (tools/bake_kit_nature.gd); the grass itself is RojanGrass
	"tussock": ["painted", ["tussock_1", "tussock_2"], 170, Vector2(0.7, 1.7), 62.0, 80.0],
	"straw": ["painted", ["straw_1"], 30, Vector2(0.7, 1.35), 90.0, 110.0],
	"herb": ["painted", ["clover_1"], 20, Vector2(0.7, 1.4), 40.0, 60.0],
	# bushes and dead wood are scans, like the trees they stand among
	"shrub": ["plants", ["shrub_02", "shrub_04"], 12, Vector2(0.8, 1.4), 220.0, 240.0],
	"deadwood": ["plants", ["dead_tree_trunk", "tree_stump_01"], 0, Vector2(0.9, 1.4), 170.0, 200.0],
	"boulder": ["painted", ["boulder_1", "boulder_2", "boulder_3"], 2, Vector2(0.7, 2.1), 380.0, 400.0],
	"stone": ["painted", ["stone_1", "stone_2", "stone_3"], 4, Vector2(2.5, 6.0), 150.0, 200.0],
	# fallen branches, on the floor of every wood;
	# last, so that everything above keeps the places it had
	"branch": ["plants", ["dry_branches_medium_01"], 16, Vector2(0.8, 1.5), 45.0, 60.0],
	# and fallen trunks, in the glades those left
	"log": ["plants", ["dead_tree_trunk"], 2, Vector2(1.2, 1.9), 120.0, 150.0],
	# rough weeds in the band beside a road that the rest keeps clear of,
	# and nettles in the shade at the feet of the trees
	"verge": ["plants", ["weed_plant_02"], 70, Vector2(0.7, 1.5), 60.0, 80.0],
	"nettle": ["plants", ["nettle_plant"], 60, Vector2(0.9, 1.7), 45.0, 60.0],
}
const VERGE := Vector2(3.9, 9.0)       ## metres from the road's middle: past the wheels, up to the open ground
## How much of itself a cell holds, by its distance: everything and solid,
## what can be seen from there, or the big rocks alone.
enum Tier { NONE, FAR, MIDDLE, NEAR }
const REACH := {Tier.FAR: 400.0, Tier.MIDDLE: 250.0, Tier.NEAR: SOLID_RADIUS}
const SOLID_RADIUS := 90.0
const STANDING := 1.9           ## how much taller a standing boulder is
const GLADE := 0.35              ## logs lie where a glade leaves fewer trees than this
## kinds drawn only when their leaves are cut out by a real alpha map
const LEAFY := ["herb", "shrub", "verge", "nettle"]
## small growth: thinned with the preset (density)
const SMALL := ["tussock", "straw", "herb", "verge", "nettle"]

var terrain: RojanTerrain
## Footprints kept free of scatter: [Vector2 centre, radius] (the
## buildings and props of RojanSettlements).
var keep_clear: Array = []
var focus: Node3D
## how much small growth (grass, herbs) to place: phones get less
const ROCKS_PHONE := 200.0       ## how far a phone at medium draws rocks

var density := 1.0
## the leanest preset: one kind of bush a cell, growth drawn less far
var lean := false
var meshes := {}         # kind -> Array[Mesh]
var cells := {}          # Vector2i -> Node3D
var _clear := []         ## keep_clear as the worker's cell reads it: the list itself may grow meanwhile
var _last_focus := Vector3(INF, 0, INF)
var _queue: Array[Vector2i] = []
var _job := {}           ## the cell a worker is on: {cell, tier, task, result}
var _sizes := {}         ## kind -> Array[AABB], and
var _light := {}         ## kind -> the light copies' arrays ([] for none), for the worker


## The mesh files of one kind, in a fixed order (also handed to
## RojanPreload so they load in the background, S7).
static func kind_paths(kind: String) -> Array:
	var out := []
	var folder: String = KINDS[kind][0]
	for asset: String in KINDS[kind][1]:
		var dir := "res://assets/rojan/%s/%s" % [folder, asset]
		for f in DirAccess.get_files_at(dir):
			var fn := f.trim_suffix(".remap")
			if fn.begins_with(asset + "_game") and fn.ends_with(".res") and not fn.ends_with("_lite.res"):
				out.append(dir + "/" + fn)
	return out


## Every scatter mesh file.
static func all_paths() -> Array:
	var out := []
	for kind: String in KINDS:
		out.append_array(kind_paths(kind))
	return out


func setup(p_terrain: RojanTerrain) -> RojanScatter:
	terrain = p_terrain
	name = "Scatter"
	density = Settings.phone_value(0.42, Settings.quality_value(0.35, 0.6, 1.0, 1.4))
	lean = Settings.phone_value(true, not Settings.quality_at_least("medium"))
	for kind: String in KINDS:
		var list: Array[Mesh] = []
		for path: String in kind_paths(kind):
			var m: Mesh = RojanPreload.fetch(path)
			if kind in LEAFY and not _cut_out(m):
				continue   # leaves without an alpha map would be squares
			if folder_of(kind) == "plants" and not kind in LEAFY and kind != "branch":
				_mossy(m)
			if RojanLite.is_desert(path):
				RojanLite.grey_rock(m)
			if kind in ["tussock", "straw"]:
				m = RojanTussock.grown(kind, list.size(), Settings.phone_value(true, false))
				m.surface_set_material(0, RojanTussock.material(kind))
			if kind == "branch":
				# weathered wood in one colour, not the photo's orange
				var wood := StandardMaterial3D.new()
				wood.albedo_color = Color(0.30, 0.25, 0.20)
				wood.roughness = 0.95
				m.surface_set_material(0, wood)
			if kind in LEAFY:
				_clear_of_the_camera(m)
			list.append(m)
		meshes[kind] = list
		_sizes[kind] = list.map(func(m: Mesh) -> AABB: return m.get_aabb())
		_light[kind] = list.map(func(m: Mesh) -> Array:
			var light := RojanLite.of(m)
			if light == null:
				return []
			var arr := light.surface_get_arrays(0)
			arr[Mesh.ARRAY_TANGENT] = null   # its colours are in its corners: no photo, no normal map
			arr[Mesh.ARRAY_TEX_UV] = null
			return arr)
	return self


## A plant right by the camera thins out instead of filling the picture.
static func _clear_of_the_camera(m: Mesh) -> void:
	for i in m.get_surface_count():
		var mat := m.surface_get_material(i) as BaseMaterial3D
		if mat:
			mat.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_DITHER
			mat.distance_fade_min_distance = 1.4
			mat.distance_fade_max_distance = 3.0


static func _crowded(spots: PackedVector3Array, p: Vector3, r: float) -> bool:
	for s in spots:
		if s.distance_squared_to(p) < r * r:
			return true
	return false


static func folder_of(kind: String) -> String:
	return KINDS[kind][0]


## Dead wood in its own photos, with moss in the slice's woods.
static func _mossy(m: Mesh) -> void:
	for i in m.get_surface_count():
		var was := m.surface_get_material(i) as BaseMaterial3D
		if was:   # else done already: the meshes are shared
			m.surface_set_material(i, RojanMoss.model(was.albedo_texture, was.normal_texture, was.albedo_color))


## What of keep_clear reaches into cell `c`.
func _clear_near(c: Vector2i) -> Array:
	var m := _centre(c)
	var at := Vector2(m.x, m.z)
	return keep_clear.filter(func(k: Array) -> bool: return at.distance_to(k[0]) < float(k[1]) + CELL * 0.71)


func _kept_clear(p: Vector2) -> bool:
	for c: Array in _clear:
		if p.distance_to(c[0]) < float(c[1]):
			return true
	return false


func _process(_delta: float) -> void:
	if focus == null or not is_instance_valid(focus):
		return
	var p := focus.global_position
	if Vector2(p.x - _last_focus.x, p.z - _last_focus.z).length() > CELL * 0.25:
		_last_focus = p
		_refresh(p)
	# a cell is worked out on a worker thread (50-80 ms here, a stall on the
	# main one) and put in the scene when it is done; one at a time, nearest
	# first. The cell it replaces stands until then.
	if not _job.is_empty():
		if BackWork.done(_job.task):
			BackWork.finish(_job.task)
			if _tier(_job.cell, _last_focus, _built(_job.cell)) == _job.tier:
				_apply(_job.cell, _job.tier, _job.result)
			_job = {}
			_refresh(_last_focus)
	elif not _queue.is_empty():
		var c: Vector2i = _queue.pop_front()
		var job := {"cell": c, "tier": _tier(c, _last_focus, _built(c)), "result": {}}
		if job.tier == Tier.NONE:
			return
		_clear = _clear_near(c)
		job.task = BackWork.add(func() -> void: job.result = _compute(c, job.tier))
		_job = job


func _exit_tree() -> void:
	_finish_job()


## Waits for the worker's cell, if any, and drops it.
func _finish_job() -> void:
	if not _job.is_empty():
		BackWork.drop(_job.task)
		_job = {}


## Something was built within `r` of `at` (keep_clear has it): those cells
## are worked out again. What stands there stays until then.
func clear_again(at: Vector2, r: float) -> void:
	_finish_job()
	for c: Vector2i in cells:
		var m := _centre(c)
		if Vector2(m.x, m.z).distance_to(at) < r + CELL * 0.75:
			(cells[c] as Node3D).set_meta("tier", Tier.NONE)
	_refresh(_last_focus)


## Fills everything around `at` at once (first frame, tests).
func build_all_now(at: Vector3) -> void:
	_finish_job()
	_last_focus = at
	_refresh(at)
	while not _queue.is_empty():
		var c: Vector2i = _queue.pop_front()
		var tier := _tier(c, at, _built(c))
		_clear = _clear_near(c)
		_apply(c, tier, _compute(c, tier))
		await LoadPacer.breathe()


func _cell_distance(c: Vector2i, p: Vector3) -> float:
	var centre := Vector2((c.x + 0.5) * CELL - RojanTerrain.HALF, (c.y + 0.5) * CELL - RojanTerrain.HALF)
	return centre.distance_to(Vector2(p.x, p.z))


## How much of cell `c` is wanted from `p`. A cell already standing keeps its
## tier a little longer, so walking along an edge does not build it over and over.
func _tier(c: Vector2i, p: Vector3, built := Tier.NONE) -> Tier:
	var d := _cell_distance(c, p)
	for t: Tier in [Tier.NEAR, Tier.MIDDLE, Tier.FAR]:
		if d <= float(REACH[t]) + (CELL * 0.3 if built >= t else 0.0):
			return t
	return Tier.NONE


func _built(c: Vector2i) -> Tier:
	return (cells[c] as Node3D).get_meta("tier") if cells.has(c) else Tier.NONE


## The kinds a tier holds: all that can be seen from its inner edge.
static func holds(tier: Tier, kind: String) -> bool:
	return tier == Tier.NEAR or float(KINDS[kind][5]) > float(REACH[Tier.NEAR if tier == Tier.MIDDLE else Tier.MIDDLE])


func _refresh(p: Vector3) -> void:
	var r := float(REACH[Tier.FAR])
	for c: Vector2i in cells.keys():
		if _tier(c, p, _built(c)) == Tier.NONE:
			(cells[c] as Node3D).queue_free()
			cells.erase(c)
	var n := int(RojanTerrain.SIZE / CELL)
	var lo := Vector2i(int((p.x + RojanTerrain.HALF - r) / CELL), int((p.z + RojanTerrain.HALF - r) / CELL))
	var hi := Vector2i(int((p.x + RojanTerrain.HALF + r) / CELL), int((p.z + RojanTerrain.HALF + r) / CELL))
	var want: Array[Vector2i] = []
	for x in range(maxi(0, lo.x), mini(n - 1, hi.x) + 1):
		for z in range(maxi(0, lo.y), mini(n - 1, hi.y) + 1):
			var c := Vector2i(x, z)
			var built := _built(c)
			if _tier(c, p, built) != built:
				want.append(c)
	want.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return _cell_distance(a, p) < _cell_distance(b, p))
	_queue = want


static func _centre(c: Vector2i) -> Vector3:
	return Vector3((c.x + 0.5) * CELL - RojanTerrain.HALF, 0.0, (c.y + 0.5) * CELL - RojanTerrain.HALF)


## What stands in cell `c`: {per: kind -> model -> Array of Transform3D,
## solids: [shape kind, size, transform], stones, far: the merged light copy's
## arrays, spots}. Reads the terrain, the rules and the meshes' sizes only, so
## it runs on a worker thread. Every kind has its own seed: what a tier leaves
## out moves nothing else, so a rock stands in one place from near and far and
## for every player.
func _compute(c: Vector2i, tier: Tier) -> Dictionary:
	var centre := _centre(c)
	var near := tier == Tier.NEAR
	var x0 := centre.x - CELL * 0.5
	var z0 := centre.z - CELL * 0.5
	var per := {}
	var solids := []
	var gather := MeshGather.new()
	var heavy := PackedVector3Array()   # rocks and dead wood here
	var spots := PackedVector3Array()   # where things were placed (tests)
	var rocks := PackedVector3Array()   # and the rocks among them (rocks_near)
	for kind: String in KINDS:
		var k: Array = KINDS[kind]
		if not holds(tier, kind) or (meshes[kind] as Array).is_empty():
			continue
		var rng := RandomNumberGenerator.new()
		rng.seed = hash([c.x, c.y, terrain.seed, kind])
		var count: int = int(round(float(k[2]) * (density if kind in SMALL else 1.0)))
		match kind:
			"deadwood":
				count = 1 if rng.randf() < 0.35 else 0
			"verge":
				# only where a road runs through or beside the cell
				if terrain.road_distance(Vector2(centre.x, centre.z)) > CELL * 0.71 + VERGE.y:
					count = 0
			"branch", "log", "nettle":
				if not RojanForest.touches(Vector2(x0, z0), CELL):
					count = 0
		var per_mesh := {}   # mesh index -> Array[Transform3D]
		var placed := 0
		for t in count * (14 if kind == "verge" else 3):     # its band is a small part of the cell
			if placed >= count:
				break
			var px := x0 + rng.randf() * CELL
			var pz := z0 + rng.randf() * CELL
			var p2 := Vector2(px, pz)
			if not terrain.inside(p2, 40.0) or (terrain.road_distance(p2) < 9.0) != (kind == "verge") or RojanTrails.distance(p2, 12.0) < 2.2 or terrain.place_at(p2) != "":
				continue
			if kind == "verge" and (terrain.road_distance(p2) < VERGE.x or rng.randf() > smoothstep(VERGE.y, VERGE.x + 1.0, terrain.road_distance(p2)) + 0.25):
				continue
			if _kept_clear(p2):
				continue
			if kind in ["boulder", "stone"] and RojanBeds.here(p2) > 0.5:
				continue   # the Cliff Country has its own, from the scans (RojanCrags)
			var nrm := terrain.normal(px, pz, 3.0)
			var slope := 1.0 - nrm.y
			var h := terrain.height(px, pz)
			if kind in ["boulder", "stone"] and RojanCrags.under_cliff(terrain, p2, nrm, h):
				continue   # as they are at the foot of every cliff (F119)
			if kind in ["tussock", "straw"] and RojanForest.weight(p2) > 0.55:
				continue   # little grass under a closed canopy
			if kind in ["branch", "nettle"] and rng.randf() > RojanForest.weight(p2):
				continue
			if kind == "log" and (RojanForest.weight(p2) < 0.5 or RojanForest.glade_keep(p2) > GLADE):
				continue
			if not _fits(kind, slope, h, terrain.river_distance(p2), rng):
				continue
			if kind == "log" and (minf(px - x0, pz - z0) < 2.0 or maxf(px - x0, pz - z0) > CELL - 2.0):
				continue   # nor across one in the next cell
			if kind == "log" and _crowded(heavy, Vector3(px, h, pz), 4.0):
				continue
			var mi := rng.randi() % (meshes[kind] as Array).size()
			if lean and kind in LEAFY:
				var few: Array = RojanLite.light_ones(kind, meshes[kind])
				mi = few[posmod(c.x * 7 + c.y * 13, few.size())]
			var s := rng.randf_range(k[3].x, k[3].y)
			var up := Vector3.UP.lerp(nrm, 0.95 if kind in ["branch", "log", "deadwood"] else 0.6 if kind in LEAFY or kind in SMALL else 0.35).normalized()
			var basis := Basis(Quaternion(Vector3.UP, up)) * Basis(Vector3.UP, rng.randf() * TAU)
			var a: AABB = _sizes[kind][mi]
			# sit the model on the ground: its lowest point, sunk a little
			var sink := 0.18 * s * a.size.y if kind in ["boulder", "stone"] else 0.02
			if kind == "boulder":   # its downhill side goes into the slope too
				sink += 0.4 * s * maxf(a.size.x, a.size.z) * sqrt(maxf(0.0, 1.0 - nrm.y * nrm.y)) / nrm.y
			# one boulder in three stands on end, dark against the haze
			var stand := STANDING if kind == "boulder" and posmod(hash(Vector2i(int(px), int(pz))), 3) == 0 else 1.0
			var sized := basis * Basis.from_scale(Vector3(s, s * stand, s))
			var origin := Vector3(px, h, pz) - sized * Vector3(a.get_center().x, a.position.y, a.get_center().z) - up * sink
			if not per_mesh.has(mi):
				per_mesh[mi] = []
			(per_mesh[mi] as Array).append(Transform3D(sized, origin - centre))
			placed += 1
			spots.append(Vector3(px, h, pz))
			if kind in ["boulder", "stone"]:
				rocks.append(Vector3(px, h, pz))
			if kind in ["deadwood", "boulder", "stone", "log"]:
				heavy.append(Vector3(px, h, pz))
			if near and kind == "boulder" and a.size.y * s > 0.9:
				var tall := a.size.y * s * stand
				solids.append(["rock", Vector3(maxf(a.size.x, a.size.z) * s * 0.42, tall, 0.0), Transform3D(Basis.IDENTITY, Vector3(px, h + tall * 0.35, pz) - centre)])
			elif near and kind in ["deadwood", "log"]:
				# dead wood stops feet and rounds too
				solids.append(["wood", Vector3(a.size.x, a.size.y * 0.8, a.size.z * 0.8) * s, Transform3D(basis, origin - centre + basis * a.get_center() * s)])
		if per_mesh.is_empty():
			continue
		per[kind] = per_mesh
		for mi: int in per_mesh:
			if not (_light[kind][mi] as Array).is_empty():
				for x: Transform3D in per_mesh[mi]:
					gather.add(_light[kind][mi], x)
	var stones: Array[Transform3D] = []
	if near:
		var pebbles := RandomNumberGenerator.new()
		pebbles.seed = hash(Vector3i(c.x, c.y, terrain.seed + 77))
		stones = RojanStones.lay(terrain, Vector2(x0, z0), CELL, centre, density * float(Settings.phone_value(0.4, 1.0)), _kept_clear, pebbles)
	return {"per": per, "solids": solids, "stones": stones, "far": gather, "spots": spots, "rocks": rocks}


## Puts a cell in the scene in place of the one that stands there. The node
## sits at the cell's centre, its instances relative to it, so visibility
## ranges and mesh LODs are measured from the cell.
func _apply(c: Vector2i, tier: Tier, data: Dictionary) -> void:
	if cells.has(c):
		(cells[c] as Node3D).name = "Old"
		(cells[c] as Node3D).queue_free()
	var node := Node3D.new()
	node.name = "Cell_%d_%d" % [c.x, c.y]
	node.position = _centre(c)
	node.set_meta("near", tier == Tier.NEAR)
	node.set_meta("tier", tier)
	node.set_meta("spots", data.spots)
	node.set_meta("rocks", data.rocks)
	var bushes := PackedVector3Array()
	for mi: int in data.per.get("shrub", {}):
		for x: Transform3D in data.per.shrub[mi]:
			bushes.append(x.origin + node.position)
	node.set_meta("bushes", bushes)
	var swapped := []                    # the nodes the merged copy stands in for
	for kind: String in data.per:
		for mi: int in data.per[kind]:
			var mmi := _batch(kind, mi, data.per[kind][mi])
			node.add_child(mmi)
			if not (_light[kind][mi] as Array).is_empty():
				swapped.append(mmi)
	if not (data.solids as Array).is_empty():
		node.add_child(RojanStones.body(data.solids))
	if not (data.stones as Array).is_empty():
		node.add_child(RojanStones.batch(data.stones))
	add_child(node)
	cells[c] = node
	if not swapped.is_empty():
		var merged := MeshInstance3D.new()
		merged.name = "Far"
		merged.mesh = (data.far as MeshGather).plain()
		(merged.mesh as ArrayMesh).surface_set_material(0, RojanLite.material())
		merged.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.add_child(merged)
		RojanLite.swap(swapped, merged, RojanLite.switch_distance(), float(Settings.phone_value(ROCKS_PHONE, KINDS.boulder[4])) + CELL * 0.71, CELL * 0.71)


func _batch(kind: String, mi: int, list: Array) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = meshes[kind][mi]
	mm.instance_count = list.size()
	for i in list.size():
		mm.set_instance_transform(i, list[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.name = "%s_%d" % [kind, mi]
	mmi.multimesh = mm
	# a MultiMesh's range is measured from its cell's centre, which
	# can be half a diagonal (45 m) from the nearest instance
	var reach := float(KINDS[kind][4]) * (float(Settings.phone_value(0.48, 0.6)) if lean and kind in LEAFY else 1.0)
	mmi.visibility_range_end = reach + CELL * 0.71
	mmi.visibility_range_end_margin = 12.0
	mmi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if kind in ["boulder", "deadwood", "log"] else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mmi


## Where each kind grows or lies.
func _fits(kind: String, slope: float, h: float, river: float, rng: RandomNumberGenerator) -> bool:
	var snow := h > 520.0
	match kind:
		"tussock", "straw":
			return slope < 0.27 and not snow and river > 7.0
		"herb", "verge", "nettle":
			return slope < 0.28 and not snow and h < 420.0
		"shrub":
			return slope < 0.34 and not snow and h < 480.0
		"deadwood":
			return slope < 0.25 and not snow
		"branch", "log":
			return slope < 0.3
		"boulder":
			return slope > 0.06 or rng.randf() < 0.3
		"stone":
			return slope > 0.12 or rng.randf() < 0.25
	return false


## False when a see-through surface of the mesh had no alpha map to be
## cut out by (the bake marks it; tools/bake_rojan_lods.gd).
static func _cut_out(m: Mesh) -> bool:
	for i in m.get_surface_count():
		var mat := m.surface_get_material(i)
		if mat and mat.get_meta("missing_alpha", false):
			return false
	return true


## Every boulder's foot (or bush's: "bushes") within `r` of p.
func rocks_near(p: Vector2, r: float, what := "rocks") -> PackedVector3Array:
	var out := PackedVector3Array()
	for c: Vector2i in cells:
		var m := _centre(c)
		if Vector2(m.x, m.z).distance_to(p) > CELL * 0.71 + r:
			continue
		for s: Vector3 in (cells[c] as Node3D).get_meta(what, PackedVector3Array()):
			if Vector2(s.x, s.z).distance_to(p) <= r:
				out.append(s)
	return out


## Instances drawn in total (tests and the profiler).
func instance_count() -> int:
	var n := 0
	for c: Vector2i in cells:
		for mmi in (cells[c] as Node3D).find_children("*", "MultiMeshInstance3D", false, false):
			n += (mmi as MultiMeshInstance3D).multimesh.instance_count
	return n
