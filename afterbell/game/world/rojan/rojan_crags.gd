class_name RojanCrags
extends Node3D
## The mountains' rock (F117, F119): ledges over the steep ground near the player
## (RojanCragMesh), and at their feet the blocks that have come down, from the
## photo scans the map already holds. In CELL-metre squares round the focus,
## worked out on a worker thread one at a time, dropped again once far away.
##
## Every machine draws the same ledges from the same numbers; a preset only
## says how far. What can be stood on or shot at (SOLID) is the same on all of
## them, so nobody in co-op stands on air.

const CELL := 64.0
const SOLID := 72.0                      ## metres from a square's middle to the focus
enum Tier { NONE, FAR, NEAR }
const BLOCKS := ["rock_07", "rock_09", "boulder_01"]
const BLOCK := "res://assets/rojan/rocks/%s/%s_game.res"
const TRIES := 50
const SHADERS := ["res://world/rojan/rojan_crag.gdshader", "res://world/rojan/rojan_crag_phone.gdshader"]

var terrain: RojanTerrain
var focus: Node3D
var cells := {}                          # Vector2i -> Node3D
var material: ShaderMaterial
var blocks: Array[Mesh] = []
var near_reach := 0.0
var far_reach := 0.0
var block_reach := 0.0
var _boxes: Array[AABB] = []
var _light: Array = []                   # the scans' light copies (RojanLite), as arrays for the worker
var _empty := {}                         # squares with no steep ground, not to be asked again
var _queue: Array[Vector2i] = []
var _job := {}
var _last := Vector3(INF, 0, INF)


## `values` for the brief's five kinds of machine: [phone low, phone medium,
## phone high, PC high, PC ultra]; a PC at low and medium takes the phone's
## medium and high.
static func by_machine(values: Array) -> Variant:
	if Settings.as_phone:
		return Settings.quality_value(values[0], values[1], values[2], values[3])
	return Settings.quality_value(values[1], values[2], values[3], values[4])


func setup(t: RojanTerrain) -> RojanCrags:
	terrain = t
	name = "Crags"
	RojanBeds.ready()
	near_reach = by_machine([0.0, 60.0, 90.0, 150.0, 210.0])
	far_reach = by_machine([120.0, 240.0, 240.0, 340.0, 600.0])
	block_reach = by_machine([70.0, 110.0, 170.0, 300.0, 420.0])
	material = rock_material()
	material.set_shader_parameter("sinks", sinks(far_reach))
	for asset: String in BLOCKS:
		var m: Mesh = RojanPreload.fetch(BLOCK % [asset, asset])
		if by_machine([true, true, true, true, false]):
			m = RojanLite.quarter(m)
		RojanLite.grey_rock(m)
		var arr := RojanLite.of(m).surface_get_arrays(0)
		arr[Mesh.ARRAY_TANGENT] = null
		arr[Mesh.ARRAY_TEX_UV] = null
		_light.append(arr)
		blocks.append(m)
		_boxes.append(m.get_aabb())
	return self


## Where the ledges begin to sink into the slope and where none is left: before
## the corner of the nearest square that is not built.
static func sinks(reach: float) -> Vector2:
	var gone := reach - CELL * 0.71
	return Vector2(gone - minf(70.0, gone * 0.5), gone)


static func rock_material() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load(SHADERS[int(Settings.as_phone)])
	RojanBeds.dress(m)
	m.set_shader_parameter("noise_map", load(RojanGrass.NOISE))
	for part: Array in [["cliff", "cliff_side", "diff", "alb"], ["cliff", "cliff_side", "nor_gl", "nor"], ["bare", "dry_ground_rocks", "diff", "alb"]]:
		m.set_shader_parameter("%s_%s" % [part[0], part[3]], load(Rojan.TEX % [part[1], part[1], part[2]]))
	if not Settings.as_phone:
		m.set_shader_parameter("cliff_arm", load(Rojan.TEX % ["cliff_side", "cliff_side", "arm"]))
	m.set_shader_parameter("map_size", RojanTerrain.SIZE)
	m.set_shader_parameter("relief", load(Rojan.RELIEF))
	return m


static func paths() -> Array:
	return BLOCKS.map(func(a: String) -> String: return BLOCK % [a, a])


static func _middle(c: Vector2i) -> Vector3:
	return Vector3((c.x + 0.5) * CELL - RojanTerrain.HALF, 0.0, (c.y + 0.5) * CELL - RojanTerrain.HALF)


static func _flat(p: Vector3) -> Vector2:
	return Vector2(p.x, p.z)


func _tier(c: Vector2i, p: Vector3, built := Tier.NONE) -> Tier:
	var d := _flat(_middle(c)).distance_to(_flat(p))
	var slack := CELL * 0.3
	if d <= near_reach + (slack if built == Tier.NEAR else 0.0):
		return Tier.NEAR
	if d <= maxf(far_reach, SOLID) + (slack if built != Tier.NONE else 0.0):
		return Tier.FAR
	return Tier.NONE


func _built(c: Vector2i) -> Tier:
	return (cells[c] as Node3D).get_meta("tier") if cells.has(c) else Tier.NONE


func _process(_delta: float) -> void:
	if focus and is_instance_valid(focus):
		var p := focus.global_position
		if _flat(p).distance_to(_flat(_last)) > 12.0:
			_last = p
			_refresh(p)
	if not _job.is_empty():
		if BackWork.done(_job.task):
			BackWork.finish(_job.task)
			var c: Vector2i = _job.cell
			if _tier(c, _last, _built(c)) == _job.tier:
				_apply(c, _job.tier, _job.result)
			_job = {}
			_refresh(_last)
	elif not _queue.is_empty():
		var c: Vector2i = _queue.pop_front()
		var job := {"cell": c, "tier": _tier(c, _last, _built(c)), "result": {}}
		if job.tier == Tier.NONE:
			return
		job.task = BackWork.add(func() -> void: job.result = _compute(c, job.tier))
		_job = job


func _exit_tree() -> void:
	_drop_job()


func _drop_job() -> void:
	if not _job.is_empty():
		BackWork.drop(_job.task)
		_job = {}


## Everything round `at`, now (behind the loading screen, tests, pictures).
func build_all_now(at: Vector3) -> void:
	_drop_job()
	_last = at
	_refresh(at)
	while not _queue.is_empty():
		var c: Vector2i = _queue.pop_front()
		var tier := _tier(c, at, _built(c))
		_apply(c, tier, _compute(c, tier))
		await LoadPacer.breathe()


func _refresh(p: Vector3) -> void:
	for c: Vector2i in cells.keys():
		if _tier(c, p, _built(c)) == Tier.NONE:
			(cells[c] as Node3D).queue_free()
			cells.erase(c)
		else:
			_make_solid(c, p)
	_queue = []
	var reach := maxf(far_reach, SOLID)
	var lo := Vector2i(((_flat(p) - Vector2.ONE * reach + Vector2.ONE * RojanTerrain.HALF) / CELL).floor())
	var hi := Vector2i(((_flat(p) + Vector2.ONE * reach + Vector2.ONE * RojanTerrain.HALF) / CELL).floor())
	var last := int(RojanTerrain.SIZE / CELL) - 1
	for x in range(maxi(lo.x, 0), mini(hi.x, last) + 1):
		for z in range(maxi(lo.y, 0), mini(hi.y, last) + 1):
			var c := Vector2i(x, z)
			if _empty.has(c):
				continue
			var built := _built(c)
			if _tier(c, p, built) != built:
				_queue.append(c)
	_queue.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return _middle(a).distance_squared_to(p) < _middle(b).distance_squared_to(p))


## One square, on a worker: {rock: arrays, solid: triangles, blocks: scan ->
## transforms}. The solid shape is always the coarse one, for every preset.
func _compute(c: Vector2i, tier: Tier) -> Dictionary:
	var mid := _middle(c)
	var corner := _flat(mid) - Vector2.ONE * CELL * 0.5
	var coarse := RojanCragMesh.build(terrain, corner, CELL, mid, false)
	var out := {"rock": coarse.arrays(), "solid": coarse.verts, "blocks": _fallen(c, corner, mid), "far": MeshGather.new()}
	for kind: int in out.blocks:
		for x: Transform3D in out.blocks[kind]:
			(out.far as MeshGather).add(_light[kind], x)
	if tier == Tier.NEAR and not (out.rock as Array).is_empty():
		out.rock = RojanCragMesh.build(terrain, corner, CELL, mid, true).arrays()
	return out


## Blocks lying where a slope eases under a cliff, big ones few.
func _fallen(c: Vector2i, corner: Vector2, mid: Vector3) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([c.x, c.y, terrain.seed, "fallen"])
	var out := {}
	for i in TRIES:
		var p := corner + Vector2(rng.randf(), rng.randf()) * CELL
		var kind := rng.randi() % BLOCKS.size()
		var s := lerpf(0.22, 1.15, pow(rng.randf(), 2.6))
		var turn := rng.randf() * TAU
		var tip := rng.randf_range(-0.5, 0.5)
		if not terrain.inside(p, 40.0) or terrain.place_at(p) != "":
			continue
		var n := terrain.normal(p.x, p.y, 3.0)
		if n.y < 0.74 or n.y > 0.985 or RojanCragMesh.room(terrain, p) < 0.99:
			continue
		var here := terrain.height(p.x, p.y)
		if not under_cliff(terrain, p, n, here):
			continue               # nothing to have fallen from
		var a := _boxes[kind]
		var b := Basis(Quaternion(Vector3.UP, Vector3.UP.lerp(n, 0.7).normalized())) * Basis(Vector3.UP, turn) * Basis(Vector3.RIGHT, tip) * Basis.from_scale(Vector3.ONE * s)
		var at := Vector3(p.x, here + a.size.y * s * 0.22, p.y) - b * a.get_center() - mid
		(out.get_or_add(kind, []) as Array).append(Transform3D(b, at))
	return out


## True where the slope above p (its normal `n`, its height `h`) is a cliff.
static func under_cliff(t: RojanTerrain, p: Vector2, n: Vector3, h: float) -> bool:
	if n.y > 0.985:
		return false
	var above := p - Vector2(n.x, n.z).normalized() * 16.0
	return t.height(above.x, above.y) - h > 11.0


func _apply(c: Vector2i, tier: Tier, data: Dictionary) -> void:
	if cells.has(c):
		(cells[c] as Node3D).name = "Old"
		(cells[c] as Node3D).queue_free()
		cells.erase(c)
	if (data.rock as Array).is_empty() and (data.blocks as Dictionary).is_empty():
		_empty[c] = true
		return
	var node := Node3D.new()
	node.name = "Crag_%d_%d" % [c.x, c.y]
	node.position = _middle(c)
	node.set_meta("tier", tier)
	node.set_meta("solid", data.solid)
	node.set_meta("blocks", data.blocks)
	if not (data.rock as Array).is_empty():
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, data.rock)
		var mi := MeshInstance3D.new()
		mi.name = "Rock"
		mi.mesh = mesh
		mi.material_override = material
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if tier == Tier.NEAR and by_machine([false, false, true, true, true]) else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.add_child(mi)
	var scans := []
	for kind: int in data.blocks:
		scans.append(_batch(kind, data.blocks[kind]))
		node.add_child(scans[-1])
	add_child(node)
	cells[c] = node
	if not scans.is_empty():
		# a step away the light copies stand in, all in one draw (as RojanScatter does)
		var far := MeshInstance3D.new()
		far.name = "Far"
		far.mesh = (data.far as MeshGather).plain()
		(far.mesh as ArrayMesh).surface_set_material(0, RojanLite.material())
		far.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.add_child(far)
		RojanLite.swap(scans, far, by_machine([28.0, 34.0, 45.0, 80.0, 140.0]), block_reach + CELL * 0.71, CELL * 0.71)
	_make_solid(c, _last)


func _batch(kind: int, list: Array) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = blocks[kind]
	mm.instance_count = list.size()
	for i in list.size():
		mm.set_instance_transform(i, list[i])
	var mi := MultiMeshInstance3D.new()
	mi.name = "Blocks_%d" % kind
	mi.multimesh = mm
	mi.visibility_range_end = block_reach + CELL * 0.71
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if by_machine([false, false, true, true, true]) else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


## Gives a square its solid shape once the focus is close, and takes it away
## again: a few squares at a time, whatever the preset draws.
func _make_solid(c: Vector2i, p: Vector3) -> void:
	var node := cells[c] as Node3D
	var body := node.get_node_or_null(^"Solid") as StaticBody3D
	var d := _flat(_middle(c)).distance_to(_flat(p))
	if d > SOLID + 16.0:
		if body:
			body.queue_free()
			node.remove_child(body)
		return
	if body or d > SOLID:
		return
	body = StaticBody3D.new()
	body.name = "Solid"
	body.collision_layer = 1
	var tris: PackedVector3Array = node.get_meta("solid")
	if not tris.is_empty():
		var shape := ConcavePolygonShape3D.new()
		shape.set_faces(tris)
		var cs := CollisionShape3D.new()
		cs.shape = shape
		body.add_child(cs)
	var fallen: Dictionary = node.get_meta("blocks")
	for kind: int in fallen:
		for x: Transform3D in fallen[kind]:
			var size := _boxes[kind].size * x.basis.get_scale()
			if size.y < 0.9:
				continue
			var ball := CylinderShape3D.new()
			ball.radius = maxf(size.x, size.z) * 0.40
			ball.height = size.y * 0.9
			var cs := CollisionShape3D.new()
			cs.shape = ball
			cs.transform = Transform3D(x.basis.orthonormalized(), x * _boxes[kind].get_center())
			body.add_child(cs)
	node.add_child(body)
