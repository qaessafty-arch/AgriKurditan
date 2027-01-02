class_name EraLand
extends Node3D
## The ground of one history chapter: a square of HALF * 2 metres made from a
## height function, with a coarse ring of country round it to the horizon.
##
## Each chapter's place is its own subclass (shape, paint, distant). It is not
## the Rojan map and shares nothing with it: Rojan's land has its places and
## roads written into it, and a real place needs its own.
##
## Every height is worked out once, on the worker threads, into one grid. The
## mesh, the solid ground and `height` all read that grid, so nobody stands
## above or under what is drawn.

const STEP := 4.0
## A way is level at least this far from its middle, however narrow it is drawn:
## the ground has a point every STEP metres, and a narrower cutting is lost
## between two of them, so that nobody can walk where the path is painted.
const LEVEL := 3.2
## No way climbs steeper than this where the land leaves it a choice.
const CLIMB := 0.42
const CHUNK := 32                   ## cells along a chunk
const SKIRT := 9.0                  ## the chunks' edges hang this far down, to close the seams between levels of detail
const TEX := "res://assets/rojan/textures/%s/%s_%s_1k.jpg"
const SHADER := "res://world/history/era_ground.gdshader"

var half := 512.0
var cells := 256
var heights := PackedFloat32Array()
var material: ShaderMaterial
var _rows: Array = []


## Height of the land at a place, metres. Pure; called from worker threads.
func shape(_x: float, _z: float) -> float:
	return 0.0


## What lies there: r path, g trodden ground, b bare rock.
func paint(_x: float, _z: float) -> Color:
	return Color(0, 0, 0)


func files() -> Array:
	return []


## Works out the heights. Call before anything asks for the ground.
func survey() -> EraLand:
	cells = int(half * 2.0 / STEP)
	var n := cells + 1
	_rows.resize(n)
	var task := WorkerThreadPool.add_group_task(_row, n, -1, true, "era land")
	WorkerThreadPool.wait_for_group_task_completion(task)
	for r: PackedFloat32Array in _rows:
		heights.append_array(r)
	_rows.clear()
	return self


func _row(j: int) -> void:
	var out := PackedFloat32Array()
	out.resize(cells + 1)
	for i in cells + 1:
		out[i] = shape(i * STEP - half, j * STEP - half)
	_rows[j] = out


func inside(x: float, z: float, margin := 0.0) -> bool:
	return absf(x) <= half - margin and absf(z) <= half - margin


## The ground as it is drawn and stood on.
func height(x: float, z: float) -> float:
	if heights.is_empty() or not inside(x, z):
		return shape(x, z)
	var gx := clampf((x + half) / STEP, 0.0, cells - 0.001)
	var gz := clampf((z + half) / STEP, 0.0, cells - 0.001)
	var i := int(gx)
	var j := int(gz)
	var fx := gx - i
	var fz := gz - j
	var n := cells + 1
	var a := heights[j * n + i]
	var b := heights[j * n + i + 1]
	var c := heights[(j + 1) * n + i]
	var d := heights[(j + 1) * n + i + 1]
	# the same two triangles the mesh and the solid ground have
	if fx + fz <= 1.0:
		return a + (b - a) * fx + (c - a) * fz
	return d + (c - d) * (1.0 - fx) + (b - d) * (1.0 - fz)


func ground(p: Vector2) -> Vector3:
	return Vector3(p.x, height(p.x, p.y), p.y)


func normal_at(x: float, z: float, d := STEP) -> Vector3:
	return Vector3(height(x - d, z) - height(x + d, z), 2.0 * d, height(x, z - d) - height(x, z + d)).normalized()


## 0 level .. 1 upright.
func slope(x: float, z: float) -> float:
	return 1.0 - normal_at(x, z).y


func build() -> void:
	if heights.is_empty():
		survey()
	material = ground_material()
	var n := cells / CHUNK
	var made: Array = []
	made.resize(n * n)
	var task := WorkerThreadPool.add_group_task(func(k: int) -> void: made[k] = _chunk_arrays(k % n, k / n), n * n, -1, true, "era chunks")
	WorkerThreadPool.wait_for_group_task_completion(task)
	var lods := _lods()
	for k in n * n:
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, made[k], [], lods)
		m.surface_set_material(0, material)
		var mi := MeshInstance3D.new()
		mi.name = "Chunk%d" % k
		mi.mesh = m
		add_child(mi)
		if k % 16 == 15:
			await LoadPacer.breathe()
	_solid()
	_country()


static func ground_material() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load(SHADER)
	for l: Array in [["grass_alb", "rocky_terrain_02", "diff"], ["dry_alb", "sparse_grass", "diff"], ["bare_alb", "dry_ground_rocks", "diff"],
			["bare_nor", "dry_ground_rocks", "nor_gl"], ["rock_alb", "cliff_side", "diff"], ["rock_nor", "cliff_side", "nor_gl"], ["path_alb", "stony_dirt_path", "diff"], ["yard_alb", "brown_mud_dry", "diff"]]:
		m.set_shader_parameter(l[0], load(TEX % [l[1], l[1], l[2]]))
	m.set_shader_parameter("noise_map", load(RojanGrass.NOISE))
	return m


func set_season(s: Dictionary) -> void:
	for id: String in ["dryness", "dormant", "snow", "scorch"]:
		material.set_shader_parameter(id, float(s.get(id, 0.0)))


# --- the mesh ---------------------------------------------------------------

func _chunk_arrays(cx: int, cz: int) -> Array:
	var side := CHUNK + 1
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	for j in side:
		for i in side:
			var x := (cx * CHUNK + i) * STEP - half
			var z := (cz * CHUNK + j) * STEP - half
			v.append(Vector3(x, height(x, z), z))
			n.append(normal_at(x, z))
			c.append(paint(x, z))
	# the skirt: the rim again, lower
	for k: int in _rim():
		v.append(v[k] - Vector3(0, SKIRT, 0))
		n.append(n[k])
		c.append(c[k])
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = n
	a[Mesh.ARRAY_COLOR] = c
	a[Mesh.ARRAY_INDEX] = _indices(1)
	return a


## The chunk's border vertices, once round.
static func _rim() -> PackedInt32Array:
	var s := CHUNK + 1
	var out := PackedInt32Array()
	for i in CHUNK:
		out.append(i)
	for j in CHUNK:
		out.append(j * s + CHUNK)
	for i in CHUNK:
		out.append(CHUNK * s + CHUNK - i)
	for j in CHUNK:
		out.append((CHUNK - j) * s)
	return out


static func _indices(by: int) -> PackedInt32Array:
	var s := CHUNK + 1
	var out := PackedInt32Array()
	for j in range(0, CHUNK, by):
		for i in range(0, CHUNK, by):
			var a := j * s + i
			var b := a + by
			var c := a + by * s
			var d := c + by
			out.append_array([a, b, c, b, d, c])
	var rim := _rim()
	var first := s * s
	for k in range(0, rim.size(), by):
		var q := (k + by) % rim.size()
		out.append_array([rim[k], first + k, rim[q], rim[q], first + k, first + q])
	return out


static func _lods() -> Dictionary:
	return {0.5: _indices(2), 1.7: _indices(4), 5.0: _indices(8)}


func _solid() -> void:
	var body := StaticBody3D.new()
	body.name = "Solid"
	body.set_meta(&"surface", &"soil")
	var cs := CollisionShape3D.new()
	var hm := HeightMapShape3D.new()
	hm.map_width = cells + 1
	hm.map_depth = cells + 1
	var flat := heights.duplicate()
	for i in flat.size():
		flat[i] /= STEP
	hm.map_data = flat
	cs.shape = hm
	cs.scale = Vector3.ONE * STEP
	body.add_child(cs)
	# the chapter's edge: seen across, not walked over
	for k in 4:
		var wall := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(half * 2.0, 600.0, 4.0)
		wall.shape = box
		wall.basis = Basis(Vector3.UP, k * PI * 0.5)
		wall.position = wall.basis * Vector3(0, 100.0, half - 14.0)
		body.add_child(wall)
	add_child(body)


## Where the coarse ring has its lines, along one axis.
func _lines() -> PackedFloat32Array:
	var plus := PackedFloat32Array()
	var x := half - 32.0
	var by := 48.0
	while x < 7000.0:
		plus.append(x)
		x += by
		if x > 1100.0:
			by *= 1.16
	var out := PackedFloat32Array()
	for i in range(plus.size() - 1, -1, -1):
		out.append(-plus[i])
	var inner := -half + 32.0 + 48.0
	while inner < half - 40.0:
		out.append(inner)
		inner += 48.0
	out.append_array(plus)
	return out


## The country beyond, to the horizon: seen, never reached.
func _country() -> void:
	var at := _lines()
	var n := at.size()
	var v := PackedVector3Array()
	v.resize(n * n)
	for j in n:
		for i in n:
			v[j * n + i] = Vector3(at[i], shape(at[i], at[j]), at[j])
	var nn := PackedVector3Array()
	var c := PackedColorArray()
	var edge := half - 31.0
	for j in n:
		for i in n:
			var l := v[j * n + maxi(i - 1, 0)]
			var r := v[j * n + mini(i + 1, n - 1)]
			var u := v[maxi(j - 1, 0) * n + i]
			var d := v[mini(j + 1, n - 1) * n + i]
			nn.append((d - u).cross(r - l).normalized())
			c.append(Color(0, 0, 0))
	var idx := PackedInt32Array()
	for j in n - 1:
		for i in n - 1:
			if at[i] >= -edge and at[i + 1] <= edge and at[j] >= -edge and at[j + 1] <= edge:
				continue
			var a := j * n + i
			idx.append_array([a, a + 1, a + n, a + 1, a + n + 1, a + n])
	for i in v.size():      # the overlap lies under the near land
		if absf(v[i].x) < half and absf(v[i].z) < half:
			v[i].y -= 6.0
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = nn
	arr[Mesh.ARRAY_COLOR] = c
	arr[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	m.surface_set_material(0, material)
	var mi := MeshInstance3D.new()
	mi.name = "Country"
	mi.mesh = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


# --- helpers for the places' own shapes -------------------------------------

## A way laid on the land as it is: its heights every 9 m, each the mean of
## `mean` neighbours' to each side, so it climbs evenly and neither floats nor
## digs. `wild`: (x, z) -> the height before any way was cut.
static func laid(at: Array[Vector2], mean: int, wild: Callable) -> PackedVector3Array:
	var raw := PackedVector3Array()
	for i in at.size() - 1:
		var n := maxi(1, roundi(at[i].distance_to(at[i + 1]) / 9.0))
		for k in n:
			var p := at[i].lerp(at[i + 1], float(k) / n)
			raw.append(Vector3(p.x, wild.call(p.x, p.y), p.y))
	var e := at[-1]
	raw.append(Vector3(e.x, wild.call(e.x, e.y), e.y))
	var out := raw.duplicate()
	for i in raw.size():
		var sum := 0.0
		var count := 0
		var by := mini(mean, mini(i, raw.size() - 1 - i))
		for k in range(i - by, i + by + 1):
			sum += raw[k].y
			count += 1
		out[i].y = sum / count
	return evened(out, CLIMB)


## `line` without the places where it climbs steeper than `steep`: what is too
## steep is shared out to both sides. Its ends stay where they are.
static func evened(line: PackedVector3Array, steep: float) -> PackedVector3Array:
	var out := line.duplicate()
	for round in 60:
		var worst := 0.0
		for i in out.size() - 1:
			var most := Vector2(out[i + 1].x - out[i].x, out[i + 1].z - out[i].z).length() * steep
			var rise := out[i + 1].y - out[i].y
			var over := absf(rise) - most
			if over <= 0.01:
				continue
			worst = maxf(worst, over)
			var fixed := int(i == 0) + int(i == out.size() - 2)
			if fixed == 2:
				break
			var part := over * signf(rise) / (2 - fixed)
			if i > 0:
				out[i].y += part
			if i < out.size() - 2:
				out[i + 1].y -= part
		if worst < 0.05:
			break
	return out


## The height of a way's cutting at `off` metres from its middle: level, then
## easing into `y`, the slope it is cut from.
static func cut(y: float, way: float, off: float, wide: float, reach: float) -> float:
	var level := maxf(wide, LEVEL)
	return lerpf(way, y, smoothstep(level, maxf(reach, level + 2.6), off))


## `line` with the height of some points given (index -> height), and the rest
## raised or lowered only as far as it takes to climb no steeper than `steep`
## from there. A way that leaves a bridge has to start at the bridge.
static func eased(line: PackedVector3Array, given: Dictionary, steep: float) -> PackedVector3Array:
	var out := line.duplicate()
	for i: int in given:
		out[i].y = given[i]
	for i: int in given:
		for way: int in [1, -1]:
			var k := i + way
			while k >= 0 and k < out.size() and not given.has(k):
				var run := Vector2(out[k].x - out[k - way].x, out[k].z - out[k - way].z).length() * steep
				out[k].y = clampf(out[k].y, out[k - way].y - run, out[k - way].y + run)
				k += way
	return out


## The nearest point of a line of Vector3 (x, height, z): [distance, height there, share 0..1 along].
static func along(line: PackedVector3Array, x: float, z: float) -> Vector3:
	var best := INF
	var y := 0.0
	var share := 0.0
	var p := Vector2(x, z)
	for i in line.size() - 1:
		var a := Vector2(line[i].x, line[i].z)
		var b := Vector2(line[i + 1].x, line[i + 1].z)
		var ab := b - a
		var t := clampf((p - a).dot(ab) / maxf(ab.length_squared(), 0.001), 0.0, 1.0)
		var d := p.distance_squared_to(a + ab * t)
		if d < best:
			best = d
			y = lerpf(line[i].y, line[i + 1].y, t)
			share = (i + t) / (line.size() - 1)
	return Vector3(sqrt(best), y, share)
