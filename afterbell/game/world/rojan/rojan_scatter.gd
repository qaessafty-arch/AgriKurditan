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
	# fallen branches, on the floor of the slice's woods (RojanForest.in_slice);
	# last, so that everything above keeps the places it had
	"branch": ["plants", ["dry_branches_medium_01"], 16, Vector2(0.8, 1.5), 45.0, 60.0],
	# and fallen trunks, in the glades those left
	"log": ["plants", ["dead_tree_trunk"], 2, Vector2(1.2, 1.9), 120.0, 150.0],
}
const SOLID_RADIUS := 90.0
const STANDING := 1.9           ## how much taller a standing boulder is
const GLADE := 0.35              ## logs lie where a glade leaves fewer trees than this
## kinds drawn only when their leaves are cut out by a real alpha map
const LEAFY := ["herb", "shrub"]
## small growth: thinned with the preset (density)
const SMALL := ["tussock", "straw", "herb"]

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
var _last_focus := Vector3(INF, 0, INF)
var _queue: Array[Vector2i] = []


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


func _kept_clear(p: Vector2) -> bool:
	for c: Array in keep_clear:
		if p.distance_to(c[0]) < float(c[1]):
			return true
	return false


func _max_radius() -> float:
	var r := 0.0
	for kind: String in KINDS:
		r = maxf(r, float(KINDS[kind][5]))
	return r


func _process(_delta: float) -> void:
	if focus == null or not is_instance_valid(focus):
		return
	var p := focus.global_position
	if Vector2(p.x - _last_focus.x, p.z - _last_focus.z).length() > CELL * 0.5:
		_last_focus = p
		_refresh(p)
	# build a couple of cells a frame, nearest first
	for i in 2:
		if _queue.is_empty():
			break
		var c: Vector2i = _queue.pop_front()
		if not cells.has(c) and _cell_distance(c, _last_focus) <= _max_radius():
			_build(c)


## Fills everything around `at` at once (first frame, tests).
func build_all_now(at: Vector3) -> void:
	_last_focus = at
	_refresh(at)
	while not _queue.is_empty():
		_build(_queue.pop_front())
		await LoadPacer.breathe()


func _cell_distance(c: Vector2i, p: Vector3) -> float:
	var centre := Vector2((c.x + 0.5) * CELL - RojanTerrain.HALF, (c.y + 0.5) * CELL - RojanTerrain.HALF)
	return centre.distance_to(Vector2(p.x, p.z))


func _refresh(p: Vector3) -> void:
	var r := _max_radius()
	# drop far cells
	for c: Vector2i in cells.keys():
		if _cell_distance(c, p) > r + CELL:
			(cells[c] as Node3D).queue_free()
			cells.erase(c)
	# rebuild cells whose near-only parts (grass, solid rocks) changed
	for c: Vector2i in cells.keys():
		var near := _cell_distance(c, p) <= SOLID_RADIUS
		if bool((cells[c] as Node3D).get_meta("near", false)) != near:
			(cells[c] as Node3D).queue_free()
			cells.erase(c)
	var n := int(RojanTerrain.SIZE / CELL)
	var lo := Vector2i(int((p.x + RojanTerrain.HALF - r) / CELL), int((p.z + RojanTerrain.HALF - r) / CELL))
	var hi := Vector2i(int((p.x + RojanTerrain.HALF + r) / CELL), int((p.z + RojanTerrain.HALF + r) / CELL))
	var want: Array[Vector2i] = []
	for x in range(maxi(0, lo.x), mini(n - 1, hi.x) + 1):
		for z in range(maxi(0, lo.y), mini(n - 1, hi.y) + 1):
			var c := Vector2i(x, z)
			if not cells.has(c) and _cell_distance(c, p) <= r:
				want.append(c)
	want.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return _cell_distance(a, p) < _cell_distance(b, p))
	_queue = want


func _build(c: Vector2i) -> void:
	var node := Node3D.new()
	node.name = "Cell_%d_%d" % [c.x, c.y]
	# the node sits at the cell's centre, its instances relative to it, so
	# visibility ranges and mesh LODs are measured from the cell
	var centre := Vector3((c.x + 0.5) * CELL - RojanTerrain.HALF, 0.0, (c.y + 0.5) * CELL - RojanTerrain.HALF)
	node.position = centre
	var near := _cell_distance(c, _last_focus) <= SOLID_RADIUS
	node.set_meta("near", near)
	add_child(node)
	cells[c] = node
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(Vector3i(c.x, c.y, terrain.seed))
	var x0 := c.x * CELL - RojanTerrain.HALF
	var z0 := c.y * CELL - RojanTerrain.HALF
	var dist := _cell_distance(c, _last_focus)
	var body: StaticBody3D = null
	var far := []                        # [light mesh, transform] of what is merged
	var swapped := []                    # the nodes it stands in for
	var heavy := PackedVector3Array()   # rocks and dead wood here
	var spots := PackedVector3Array()   # where things were placed (tests)
	for kind: String in KINDS:
		var k: Array = KINDS[kind]
		if dist > float(k[5]) or (meshes[kind] as Array).is_empty():
			continue
		var count: int = int(round(float(k[2]) * (density if kind in SMALL else 1.0)))
		match kind:
			"deadwood":
				count = 1 if rng.randf() < 0.35 else 0
			"branch", "log":
				if not RojanForest.in_slice(Vector2(centre.x, centre.z)):
					count = 0
		var per_mesh := {}   # mesh index -> Array[Transform3D]
		var tries := count * 3
		var placed := 0
		for t in tries:
			if placed >= count:
				break
			var px := x0 + rng.randf() * CELL
			var pz := z0 + rng.randf() * CELL
			var p2 := Vector2(px, pz)
			if not terrain.inside(p2, 40.0) or terrain.road_distance(p2) < 9.0 or RojanTrails.distance(p2, 12.0) < 2.2 or terrain.place_at(p2) != "":
				continue
			if _kept_clear(p2):
				continue
			var nrm := terrain.normal(px, pz, 3.0)
			var slope := 1.0 - nrm.y
			var h := terrain.height(px, pz)
			if kind in ["tussock", "straw"] and RojanForest.weight(p2) > 0.55:
				continue   # little grass under a closed canopy
			if kind == "branch" and (not RojanForest.in_slice(p2) or rng.randf() > RojanForest.weight(p2)):
				continue
			if kind == "log" and (not RojanForest.in_slice(p2) or RojanForest.weight(p2) < 0.5 or RojanForest.glade_keep(p2) > GLADE):
				continue
			if not _fits(kind, slope, h, terrain.river_distance(p2), rng):
				continue
			if kind == "log" and (minf(px - x0, pz - z0) < 2.0 or maxf(px - x0, pz - z0) > CELL - 2.0):
				continue   # nor across one in the next cell
			if kind == "log" and _crowded(heavy, Vector3(px, h, pz), 4.0):
				continue
			var mi := rng.randi() % (meshes[kind] as Array).size()
			if lean and kind in ["shrub", "herb"]:
				mi = posmod(c.x * 7 + c.y * 13, (meshes[kind] as Array).size())
			var s := rng.randf_range(k[3].x, k[3].y)
			var up := Vector3.UP.lerp(nrm, 0.95 if kind in ["branch", "log", "deadwood"] else 0.6 if kind in LEAFY or kind in SMALL else 0.35).normalized()
			var basis := Basis(Quaternion(Vector3.UP, up)) * Basis(Vector3.UP, rng.randf() * TAU)
			var mesh: Mesh = meshes[kind][mi]
			var a := mesh.get_aabb()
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
			if kind in ["deadwood", "boulder", "stone", "log"]:
				heavy.append(Vector3(px, h, pz))
			if near and kind == "boulder" and a.size.y * s > 0.9:
				if body == null:
					body = StaticBody3D.new()
					body.collision_layer = 1
					node.add_child(body)
				var cs := CollisionShape3D.new()
				var cyl := CylinderShape3D.new()
				cyl.radius = maxf(a.size.x, a.size.z) * s * 0.42
				cyl.height = a.size.y * s * stand
				cs.shape = cyl
				cs.position = Vector3(px, h + cyl.height * 0.35, pz) - centre
				body.add_child(cs)
			elif near and kind in ["deadwood", "log"]:
				# dead wood stops feet and rounds too
				if body == null:
					body = StaticBody3D.new()
					body.collision_layer = 1
					node.add_child(body)
				var wood := CollisionShape3D.new()
				var box := BoxShape3D.new()
				box.size = Vector3(a.size.x, a.size.y * 0.8, a.size.z * 0.8) * s
				wood.shape = box
				wood.transform = Transform3D(basis, origin - centre + basis * a.get_center() * s)
				body.add_child(wood)
		for mi: int in per_mesh:
			var list: Array = per_mesh[mi]
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.mesh = meshes[kind][mi]
			mm.instance_count = list.size()
			for i in list.size():
				mm.set_instance_transform(i, list[i])
			var mmi := MultiMeshInstance3D.new()
			mmi.multimesh = mm
			# a MultiMesh's range is measured from its cell's centre, which
			# can be half a diagonal (45 m) from the nearest instance
			var reach := float(k[4]) * (float(Settings.phone_value(0.48, 0.6)) if lean and kind in ["shrub", "herb"] else 1.0)
			mmi.visibility_range_end = reach + CELL * 0.71
			mmi.visibility_range_end_margin = 12.0
			mmi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
			mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if kind in ["boulder", "deadwood", "log"] else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			node.add_child(mmi)
			var light := RojanLite.of(mm.mesh)
			if light:
				swapped.append(mmi)
				for x: Transform3D in list:
					far.append([light, x])
	if near:
		var pebbles := RandomNumberGenerator.new()   # its own, so nothing else moves
		pebbles.seed = hash(Vector3i(c.x, c.y, terrain.seed + 77))
		var lain := RojanStones.lay(terrain, Vector2(x0, z0), CELL, centre, density * float(Settings.phone_value(0.4, 1.0)), _kept_clear, pebbles)
		if not lain.is_empty():
			node.add_child(RojanStones.batch(lain))
	if not far.is_empty():
		var merged := RojanLite.merge(far)
		node.add_child(merged)
		RojanLite.swap(swapped, merged, RojanLite.switch_distance(), float(Settings.phone_value(ROCKS_PHONE, KINDS.boulder[4])) + CELL * 0.71, CELL * 0.71)
	node.set_meta("spots", spots)


## Where each kind grows or lies.
func _fits(kind: String, slope: float, h: float, river: float, rng: RandomNumberGenerator) -> bool:
	var snow := h > 520.0
	match kind:
		"tussock", "straw":
			return slope < 0.27 and not snow and river > 7.0
		"herb":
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


## Instances drawn in total (tests and the profiler).
func instance_count() -> int:
	var n := 0
	for c: Vector2i in cells:
		for mmi in (cells[c] as Node3D).find_children("*", "MultiMeshInstance3D", false, false):
			n += (mmi as MultiMeshInstance3D).multimesh.instance_count
	return n
