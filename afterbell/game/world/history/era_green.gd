class_name EraGreen
extends Node3D
## What grows in a history chapter: trees (RojanTreeShape), low scrub, loose
## rock and grass, planted once by rules the place gives, in cells that are
## drawn or left out whole. The kinds are the Rojan map's own.

const CELL := 96.0
const GRASS_CELL := 24.0

var land: EraLand
var _tufts: Array[MultiMesh] = []
var trees := 0
## How far trees are drawn on a phone. A place with thick woods sets it nearer.
var phone_reach := 220.0
## What the rocks' own pictures are darkened by (`shaded`).
var rock_shade := Color.WHITE
static var _shaded := {}
var _grass: ShaderMaterial


func _init(l: EraLand) -> void:
	land = l
	name = "Green"


## `list`: [kind, Vector3 at, size, turn].
func plant(list: Array) -> void:
	var cells := {}
	for t: Array in list:
		var p: Vector3 = t[1]
		var key := [Vector2i(floori(p.x / CELL), floori(p.z / CELL)), t[0]]
		if not cells.has(key):
			cells[key] = []
		(cells[key] as Array).append(Transform3D(Basis(Vector3.UP, t[3]).scaled(Vector3.ONE * float(t[2])), p))
	var meshes := {}
	for key: Array in cells:
		if not meshes.has(key[1]):
			meshes[key[1]] = RojanTrees.tree_mesh(key[1], 0)
		var c := Vector3(((key[0] as Vector2i).x + 0.5) * CELL, 0, ((key[0] as Vector2i).y + 0.5) * CELL)
		_batch(meshes[key[1]], cells[key], c, Settings.phone_value(phone_reach, Settings.quality_value(260.0, 420.0, 600.0, 800.0)), key[1] != "bush")
	trees += list.size()
	# trunks are walked round
	var body := StaticBody3D.new()
	body.name = "Trunks"
	for t: Array in list:
		if t[0] == "bush":
			continue
		var cs := CollisionShape3D.new()
		cs.shape = RojanTrees.trunk_shape(float(t[2]))
		cs.position = (t[1] as Vector3) + Vector3.UP
		body.add_child(cs)
	add_child(body)


func _batch(mesh: Mesh, xfs: Array, centre: Vector3, seen: float, shadow: bool, custom := false) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = custom
	mm.mesh = mesh
	mm.instance_count = xfs.size()
	for i in xfs.size():
		var x: Transform3D = xfs[i]
		x.origin -= centre
		mm.set_instance_transform(i, x)
		if custom:
			mm.set_instance_custom_data(i, Color(fposmod(sin(i * 12.98 + centre.x) * 43758.5, 1.0), 0.35, fposmod(sin(i * 78.2 + centre.z) * 24634.6, 1.0), 0.0))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.position = centre
	mi.visibility_range_end = seen
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi


## A scan's own pictures, darker: lava where the others have limestone.
static func shaded(m: Mesh, by: Color) -> Mesh:
	if by == Color.WHITE:
		return m
	var key := [m, by]
	if _shaded.has(key):
		return _shaded[key]
	var out := m.duplicate() as Mesh
	for i in out.get_surface_count():
		var own := out.surface_get_material(i) as BaseMaterial3D
		if own:
			var dark := own.duplicate() as BaseMaterial3D
			dark.albedo_color = own.albedo_color * by
			dark.metallic_specular = 0.2         # a dark stone with a bright rim looks cut out
			out.surface_set_material(i, dark)
	_shaded[key] = out
	return out


## Scanned rocks: [asset, Vector3 at, size, turn], sunk a little.
func rocks(list: Array) -> void:
	var cells := {}
	for t: Array in list:
		var p: Vector3 = t[1]
		var key := [Vector2i(floori(p.x / CELL), floori(p.z / CELL)), t[0]]
		if not cells.has(key):
			cells[key] = []
		(cells[key] as Array).append(t)
	for key: Array in cells:
		var m: Mesh = load(EraMason.ROCK % [key[1], key[1]])
		var a := m.get_aabb()
		var by := 1.0 / maxf(a.size.x, a.size.z)
		var xfs: Array = []
		for t: Array in cells[key]:
			var s := by * float(t[2])
			xfs.append(Transform3D(Basis(Vector3.UP, t[3]).scaled(Vector3.ONE * s), (t[1] as Vector3) - Vector3(0, (a.position.y + a.size.y * 0.22) * s, 0)))
		var c := Vector3(((key[0] as Vector2i).x + 0.5) * CELL, 0, ((key[0] as Vector2i).y + 0.5) * CELL)
		_batch(shaded(EraMason.lite(m), rock_shade), xfs, c, Settings.phone_value(135.0, 420.0), true)      # each costs what a tree does


## Grass where people walk, gone past `reach`. `where`: p -> 0..1, how much of
## it; `near`: whether a cell (its middle) is grown at all. The blades' places
## are worked out on the worker threads.
func grass(where: Callable, near: Callable) -> void:
	var reach: float = Settings.phone_value(26.0, Settings.quality_value(28.0, 40.0, 52.0, 66.0))
	_grass = RojanGrass.tuft_material(reach)
	var mesh := RojanGrass.sod_mesh(6, 1)
	mesh.surface_set_material(0, _grass)
	_grass.set_shader_parameter("mound", 1.0)
	var per: int = Settings.phone_value(200, Settings.quality_value(260, 520, 760, 1000))
	var cells: Array[Vector2] = []
	var n := int(land.half * 2.0 / GRASS_CELL)
	for j in n:
		for i in n:
			var o := Vector2(i, j) * GRASS_CELL - Vector2.ONE * land.half
			if near.call(o + Vector2.ONE * GRASS_CELL * 0.5):
				cells.append(o)
	var made: Array = []
	made.resize(cells.size())
	var task := WorkerThreadPool.add_group_task(func(k: int) -> void: made[k] = _sods(cells[k], per, where), cells.size(), -1, false, "era grass")
	while not WorkerThreadPool.is_group_task_completed(task):
		await get_tree().process_frame
	WorkerThreadPool.wait_for_group_task_completion(task)
	for k in cells.size():
		var buffer: PackedFloat32Array = made[k]
		if buffer.is_empty():
			continue
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.mesh = mesh
		mm.instance_count = buffer.size() / 16
		mm.buffer = buffer
		var mi := MultiMeshInstance3D.new()
		mi.name = "Grass%d" % k
		mi.multimesh = mm
		var mid := cells[k] + Vector2.ONE * GRASS_CELL * 0.5
		mi.position = Vector3(mid.x, 0, mid.y)
		mi.visibility_range_end = reach + GRASS_CELL
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		_tufts.append(mm)


## One cell's sods as a MultiMesh buffer: twelve numbers of transform, four of custom data.
func _sods(o: Vector2, per: int, where: Callable) -> PackedFloat32Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(o)
	var out := PackedFloat32Array()
	var half_cell := GRASS_CELL * 0.5
	for k in per:
		var p := o + Vector2(rng.randf(), rng.randf()) * GRASS_CELL
		if rng.randf() > float(where.call(p)):
			continue
		var n := land.normal_at(p.x, p.y, 2.0)
		if n.y < 0.80:
			continue
		var a := rng.randf() * TAU
		var s := rng.randf_range(0.75, 1.35)
		var x := (Vector3(cos(a), 0, sin(a)) - n * (n.x * cos(a) + n.z * sin(a))).normalized() * s
		var z := x.cross(n).normalized() * s
		var y := n * s
		out.append_array([x.x, y.x, z.x, p.x - o.x - half_cell, x.y, y.y, z.y, land.height(p.x, p.y) - 0.02, x.z, y.z, z.z, p.y - o.y - half_cell,
			rng.randf(), 0.35, rng.randf(), 0.0])
	return out


func set_season(s: Dictionary) -> void:
	RojanLeaves.set_season(float(s.get("leaves", 1.0)), float(s.get("turn", 0.0)))
	if _grass:
		_grass.set_shader_parameter("season_dry", float(s.get("dryness", 0.4)))
		_grass.set_shader_parameter("dormant", float(s.get("dormant", 0.0)))
		_grass.set_shader_parameter("height_scale", lerpf(1.0, 0.35, float(s.get("snow", 0.0))))
		_grass.set_shader_parameter("bloom", float(s.get("bloom", 0.0)))
	for mm in _tufts:          # deep snow leaves a tuft here and there
		mm.visible_instance_count = -1 if float(s.get("snow", 0.0)) < 0.6 else mm.instance_count / 4
