class_name RojanChunks
extends Node3D
## Streams the Rojan map's ground in CHUNK-metre squares (24 x 24 of them)
## around a focus (the player, or the car they drive). Every chunk is
## always drawn, so the far mountains stay on the horizon, but at a
## spacing chosen by its distance in chunks from the focus:
##
##   ring 0-1: 4 m between vertices, with collision (HeightMapShape3D)
##   ring 2:   8 m
##   ring 3-4: 16 m
##   further:  32 m
##
## A chunk's mesh is computed on a worker thread (WorkerThreadPool) and
## put in place on the main thread, a few a frame, so walking never
## stalls. Skirts hang from every chunk's edges to hide the cracks where
## two spacings meet.
##
## Four neighbours all at 16 m, or all at 32 m, are drawn as one mesh of the same
## triangles: the horizon was most of the ground's draw calls. Four such at 32 m
## are drawn as one again.
##
## Collision is ONE height map over the 3 x 3 chunks round the focus, on
## the same 4 m grid as the near mesh, so the feet stand on what is drawn.
## (A shape per chunk caught a walker on the seam between two shapes:
## the physics engine sees each shape's border as an edge to bump into.)
## It is rebuilt from the near chunks' heights once the focus has moved
## into another chunk and all nine are at 4 m; until then the old one,
## which still covers the focus, stays.

signal chunk_ready(key: Vector2i, step: float)

const CHUNK := 256.0
const COUNT := 24                     # chunks along a side
const NEAR_STEP := 4.0
const JOIN_FROM := 16.0               # chunks this coarse are drawn by fours
const WIDEST := 32.0
const SKIRT := 12.0
const APPLY_PER_FRAME := 2

var terrain: RojanTerrain
var material: ShaderMaterial
var focus: Node3D
var held: CharacterBody3D          # who may never sink below the ground (the player on foot)
var chunks := {}         # Vector2i -> {mesh: MeshInstance3D, step: float, heights: 4 m grid when near}
var blocks := {}         # Vector2i (chunk / 2) -> {MeshInstance3D by step}, four far chunks as one
var wide := {}           # Vector2i (chunk / 4) -> MeshInstance3D, sixteen of the farthest as one
var _now := {}           # Vector2i (chunk / 2) -> the spacing it is drawn at as one, -1 when it is not
var _pending := {}       # Vector2i -> {task: int, step: float, result: Array}
var _focus_key := Vector2i(-99, -99)
var ground: StaticBody3D                 # the one collision height map
var _ground_key := Vector2i(-99, -99)    # the chunk it is centred on


func setup(p_terrain: RojanTerrain, p_material: ShaderMaterial) -> RojanChunks:
	terrain = p_terrain
	material = p_material
	name = "Chunks"
	return self


static func key_of(p: Vector3) -> Vector2i:
	return Vector2i(clampi(int(floor((p.x + RojanTerrain.HALF) / CHUNK)), 0, COUNT - 1),
		clampi(int(floor((p.z + RojanTerrain.HALF) / CHUNK)), 0, COUNT - 1))


static func step_for(ring: int) -> float:
	if ring <= 1:
		return NEAR_STEP
	if ring == 2:
		return 8.0
	if ring <= 4:
		return 16.0
	return WIDEST


## The height of the ground's mesh at that point when its corners are `step` m apart.
static func drawn_height(t: RojanTerrain, x: float, z: float, step: float) -> float:
	var g := (Vector2(x, z) + Vector2.ONE * RojanTerrain.HALF) / step
	var a := g.floor()
	var f := g - a
	var o := a * step - Vector2.ONE * RojanTerrain.HALF
	return lerpf(lerpf(t.height(o.x, o.y), t.height(o.x + step, o.y), f.x),
		lerpf(t.height(o.x, o.y + step), t.height(o.x + step, o.y + step), f.x), f.y)


## Starts working out every chunk round `at` on the worker threads.
func ask_for_all(at: Vector3) -> void:
	_focus_key = key_of(at)
	_request_changes()


## Builds every chunk around `at` now, on this thread (the first frame,
## and tests): the ground is there before anything stands on it.
func build_all_now(at: Vector3) -> void:
	_focus_key = key_of(at)
	if LoadPacer.on:
		# behind the loading screen: worked out on every core
		ask_for_all(at)
		while not _pending.is_empty():
			for k: Vector2i in _pending.keys():
				var job: Dictionary = _pending[k]
				if BackWork.done(job.task):
					BackWork.finish(job.task)
					_pending.erase(k)
					_apply(k, job.step, job.result)
					await LoadPacer.breathe()
			if not _pending.is_empty():
				await LoadPacer.rest()
		_rebuild_ground()
		return
	for x in COUNT:
		for z in COUNT:
			var k := Vector2i(x, z)
			var step := step_for(_ring(k))
			if chunks.has(k) and is_equal_approx(chunks[k].step, step):
				continue   # drawn that way already
			_apply(k, step, _compute(k, step))
	_rebuild_ground()


func _ring(k: Vector2i) -> int:
	return maxi(absi(k.x - _focus_key.x), absi(k.y - _focus_key.y))


func _process(_delta: float) -> void:
	if focus and is_instance_valid(focus):
		var fk := key_of(focus.global_position)
		if fk != _focus_key:
			_focus_key = fk
			BackWork.hurry = not is_solid(focus.global_position.x, focus.global_position.z)
			_request_changes()
		elif BackWork.hurry and is_solid(focus.global_position.x, focus.global_position.z):
			BackWork.hurry = false
	# collect finished work, a few a frame
	var applied := 0
	for k: Vector2i in _pending.keys():
		var job: Dictionary = _pending[k]
		if BackWork.done(job.task):
			BackWork.finish(job.task)
			_pending.erase(k)
			if is_equal_approx(step_for(_ring(k)), job.step):
				_apply(k, job.step, job.result)
				applied += 1
			else:
				_request(k)   # the player moved on meanwhile
			if applied >= APPLY_PER_FRAME:
				break
	if _ground_key != _focus_key:
		_rebuild_ground()


## Keeps `held` on the ground (B20). The solid ground follows the player a
## moment behind a long jump, and whoever fell through it in that moment kept
## falling. Rojan has no caves: a metre below its ground is never right, and
## where the ground is not solid yet not even a centimetre is.
func _physics_process(_delta: float) -> void:
	if held == null or not is_instance_valid(held) or not held.is_physics_processing():
		return
	var at := held.global_position
	var floor_y := ground_height(at.x, at.z)
	if at.y < floor_y - (1.0 if is_solid(at.x, at.z) else 0.0):
		held.global_position.y = floor_y + 0.05
		held.velocity.y = 0.0


func _request_changes() -> void:
	var due: Array[Vector2i] = []
	for x in COUNT:
		for z in COUNT:
			var k := Vector2i(x, z)
			var want := step_for(_ring(k))
			var have: float = chunks[k].step if chunks.has(k) else -1.0
			if not is_equal_approx(want, have):
				due.append(k)
	# the ground underfoot first
	due.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return _ring(a) < _ring(b))
	for k in due:
		_request(k)


func _request(k: Vector2i) -> void:
	if _pending.has(k):
		return
	var step := step_for(_ring(k))
	var job := {"step": step, "result": []}
	job.task = BackWork.add(func() -> void: job.result = _compute(k, step), true)   # the ground before what grows on it
	_pending[k] = job


## Whether every chunk is drawn at the spacing its distance asks for.
func settled() -> bool:
	if not _pending.is_empty():
		return false
	for k: Vector2i in chunks:
		if not is_equal_approx(chunks[k].step, step_for(_ring(k))):
			return false
	return chunks.size() == COUNT * COUNT


## Mesh arrays (and, for near chunks, the height grid) for one chunk.
## Runs on a worker: reads the terrain only.
func _compute(k: Vector2i, step: float) -> Array:
	var x0 := -RojanTerrain.HALF + k.x * CHUNK
	var z0 := -RojanTerrain.HALF + k.y * CHUNK
	var n := int(CHUNK / step) + 1
	# heights with a one-vertex border, for normals
	var g := PackedFloat32Array()
	g.resize((n + 2) * (n + 2))
	for j in n + 2:
		for i in n + 2:
			g[j * (n + 2) + i] = terrain.height(x0 + (i - 1) * step, z0 + (j - 1) * step)
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var tans := PackedFloat32Array()
	var idx := PackedInt32Array()
	verts.resize(n * n)
	norms.resize(n * n)
	tans.resize(n * n * 4)
	for j in n:
		for i in n:
			var h := g[(j + 1) * (n + 2) + i + 1]
			var dx := g[(j + 1) * (n + 2) + i + 2] - g[(j + 1) * (n + 2) + i]
			var dz := g[(j + 2) * (n + 2) + i + 1] - g[j * (n + 2) + i + 1]
			var nn := Vector3(-dx, 2.0 * step, -dz).normalized()
			var v := j * n + i
			verts[v] = Vector3(x0 + i * step, h, z0 + j * step)
			norms[v] = nn
			var t := Vector3(nn.y, -nn.x, 0.0).normalized()
			tans[v * 4] = t.x
			tans[v * 4 + 1] = t.y
			tans[v * 4 + 2] = t.z
			tans[v * 4 + 3] = 1.0
	# quads split along the same diagonal as Godot's height map shape
	for j in n - 1:
		for i in n - 1:
			var a := j * n + i
			idx.append_array([a, a + 1, a + n, a + 1, a + n + 1, a + n])
	# skirts: each edge vertex again, hung SKIRT metres lower
	var edges: Array[PackedInt32Array] = [PackedInt32Array(), PackedInt32Array(), PackedInt32Array(), PackedInt32Array()]
	for i in n:
		edges[0].append(i)                    # north, west to east
		edges[1].append((i + 1) * n - 1)      # east, north to south
		edges[2].append(n * n - 1 - i)        # south, east to west
		edges[3].append((n - 1 - i) * n)      # west, south to north
	var drop := SKIRT + step
	for e: PackedInt32Array in edges:
		var first := verts.size()
		for v in e:
			verts.append(verts[v] - Vector3(0, drop, 0))
			norms.append(norms[v])
			tans.append_array([tans[v * 4], tans[v * 4 + 1], tans[v * 4 + 2], 1.0])
		for i in e.size() - 1:
			var a := e[i]
			var b := e[i + 1]
			var c := first + i
			var d := first + i + 1
			idx.append_array([a, c, b, b, c, d])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = norms
	arr[Mesh.ARRAY_TANGENT] = tans
	arr[Mesh.ARRAY_INDEX] = idx
	var heights := PackedFloat32Array()
	if step <= NEAR_STEP:
		heights.resize(n * n)
		for j in n:
			for i in n:
				heights[j * n + i] = g[(j + 1) * (n + 2) + i + 1]
	return [arr, heights, n]


func _apply(k: Vector2i, step: float, res: Array) -> void:
	var c: Dictionary = chunks.get(k, {})
	if c.is_empty():
		var mi := MeshInstance3D.new()
		mi.name = "Chunk_%d_%d" % [k.x, k.y]
		mi.material_override = material
		add_child(mi)
		c = {"mesh": mi, "step": 0.0, "heights": PackedFloat32Array(), "far": []}
		chunks[k] = c
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, res[0])
	(c.mesh as MeshInstance3D).mesh = mesh
	(c.mesh as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if step <= 8.0 and not Settings.phone_value(true, false) else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	c.step = step
	c.heights = res[1]   # empty unless near
	c.far = res[0] if step >= JOIN_FROM else []   # for joining (_join)
	_join(k / 2)
	chunk_ready.emit(k, step)


## Draws the four chunks of block `b` as one mesh while all are at the same
## far spacing, else each on its own. A chunk's mesh at one spacing never
## changes, so each joined mesh is made once.
func _join(b: Vector2i) -> void:
	var four: Array[MeshInstance3D] = []
	var step := -1.0
	var far := true
	for d: Vector2i in [Vector2i.ZERO, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.ONE]:
		var c: Dictionary = chunks.get(b * 2 + d, {})
		if c.is_empty():
			return      # still being made; the last of the four sees to it
		four.append(c.mesh)
		step = float(c.step) if four.size() == 1 else step
		far = far and step >= JOIN_FROM and is_equal_approx(float(c.step), step)
	var made: Dictionary = blocks.get_or_add(b, {})
	if far and not made.has(step):
		var g := MeshGather.new()
		for d: Vector2i in [Vector2i.ZERO, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.ONE]:
			g.add(chunks[b * 2 + d].far, Transform3D.IDENTITY)
		var one := MeshInstance3D.new()
		one.name = "Block_%d_%d_%d" % [b.x, b.y, int(step)]
		one.mesh = g.plain()
		one.material_override = material
		one.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(one)
		made[step] = one
	for s: float in made:
		(made[s] as MeshInstance3D).visible = far and s == step
	for mi in four:
		mi.visible = not far
	_now[b] = step if far else -1.0
	_join_wide(b / 2)


## The same once more for the farthest ground: four blocks at the widest
## spacing are one mesh a kilometre wide (the land grew to 6 km a side, F113).
func _join_wide(w: Vector2i) -> void:
	var four: Array[MeshInstance3D] = []
	for d: Vector2i in [Vector2i.ZERO, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.ONE]:
		if is_equal_approx(float(_now.get(w * 2 + d, -1.0)), WIDEST):
			four.append(blocks[w * 2 + d][WIDEST])
	var far := four.size() == 4
	if far and not wide.has(w):
		var g := MeshGather.new()
		for i in 16:
			g.add(chunks[w * 4 + Vector2i(i % 4, i >> 2)].far, Transform3D.IDENTITY)
		var one := MeshInstance3D.new()
		one.name = "Wide_%d_%d" % [w.x, w.y]
		one.mesh = g.plain()
		one.material_override = material
		one.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(one)
		wide[w] = one
	if wide.has(w):
		(wide[w] as MeshInstance3D).visible = far
	for mi in four:
		mi.visible = not far


## The nine chunks round the focus (fewer at the map's edge) as one
## height map, once each has its 4 m heights.
func _rebuild_ground() -> void:
	var lo := Vector2i(maxi(_focus_key.x - 1, 0), maxi(_focus_key.y - 1, 0))
	var hi := Vector2i(mini(_focus_key.x + 1, COUNT - 1), mini(_focus_key.y + 1, COUNT - 1))
	var per := int(CHUNK / NEAR_STEP)      # cells per chunk
	for x in range(lo.x, hi.x + 1):
		for z in range(lo.y, hi.y + 1):
			var c: Dictionary = chunks.get(Vector2i(x, z), {})
			if c.is_empty() or (c.heights as PackedFloat32Array).is_empty():
				return   # not yet: keep the old one
	var w := (hi.x - lo.x + 1) * per + 1
	var d := (hi.y - lo.y + 1) * per + 1
	var data := PackedFloat32Array()
	# whole rows at a time: neighbours share their edge, so each row and
	# column on a seam is taken once (value by value this held the frame 4 ms)
	for z in range(lo.y, hi.y + 1):
		for j in per + (1 if z == hi.y else 0):
			for x in range(lo.x, hi.x + 1):
				var hs: PackedFloat32Array = chunks[Vector2i(x, z)].heights
				var from := j * (per + 1)
				data.append_array(hs.slice(from, from + per + (1 if x == hi.x else 0)))
	if ground == null:
		ground = StaticBody3D.new()
		ground.name = "Ground"
		ground.collision_layer = 1
		var cs := CollisionShape3D.new()
		cs.shape = HeightMapShape3D.new()
		ground.add_child(cs)
		add_child(ground)
	var shape := ground.get_child(0) as CollisionShape3D
	var hm := HeightMapShape3D.new()
	hm.map_width = w
	hm.map_depth = d
	hm.map_data = data
	shape.shape = hm
	shape.scale = Vector3(NEAR_STEP, 1.0, NEAR_STEP)
	var x0 := -RojanTerrain.HALF + lo.x * CHUNK
	var z0 := -RojanTerrain.HALF + lo.y * CHUNK
	ground.position = Vector3(x0 + (w - 1) * NEAR_STEP * 0.5, 0.0, z0 + (d - 1) * NEAR_STEP * 0.5)
	_ground_key = _focus_key


## Whether the one collision ground reaches (x, z), a metre inside its edge.
## Anything heavy outside it would fall through the map.
func is_solid(x: float, z: float) -> bool:
	if ground == null:
		return false
	var hm := (ground.get_child(0) as CollisionShape3D).shape as HeightMapShape3D
	return absf(x - ground.position.x) < (hm.map_width - 1) * NEAR_STEP * 0.5 - 4.0 \
			and absf(z - ground.position.z) < (hm.map_depth - 1) * NEAR_STEP * 0.5 - 4.0


## The drawn ground's height at (x, z): the near mesh's own triangles
## where it is built, the terrain function elsewhere.
func ground_height(x: float, z: float) -> float:
	var k := key_of(Vector3(x, 0, z))
	var c: Dictionary = chunks.get(k, {})
	if c.is_empty() or (c.heights as PackedFloat32Array).is_empty():
		return terrain.height(x, z)
	var d: PackedFloat32Array = c.heights
	var n := int(CHUNK / NEAR_STEP) + 1
	var step := NEAR_STEP
	var lx := (x - (-RojanTerrain.HALF + k.x * CHUNK)) / step
	var lz := (z - (-RojanTerrain.HALF + k.y * CHUNK)) / step
	var i := clampi(int(lx), 0, n - 2)
	var j := clampi(int(lz), 0, n - 2)
	var fx := clampf(lx - i, 0.0, 1.0)
	var fz := clampf(lz - j, 0.0, 1.0)
	var h00 := d[j * n + i]
	var h10 := d[j * n + i + 1]
	var h01 := d[(j + 1) * n + i]
	var h11 := d[(j + 1) * n + i + 1]
	if fx + fz <= 1.0:
		return h00 + (h10 - h00) * fx + (h01 - h00) * fz
	return h11 + (h01 - h11) * (1.0 - fx) + (h10 - h11) * (1.0 - fz)


func _exit_tree() -> void:
	for k: Vector2i in _pending:
		BackWork.drop(_pending[k].task)
	_pending.clear()
	BackWork.hurry = false
