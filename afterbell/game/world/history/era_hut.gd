class_name EraHut
extends RefCounted
## The flat-roofed houses that crowd a castle or a village of the older
## chapters, seen from outside: rubble or clay walls that lean in a little and
## run out of true, courses of timber laid in the stone against earthquakes,
## a door and windows set deep, an earth roof on poles and brush. No two are
## alike: what a house has is drawn from its number.
##
## Built into an EraMason. The front looks to +z.

## Tints of the hill's stone and of the clay from different pits.
const STONES := [Color(1, 1, 1), Color(1.0, 0.94, 0.85), Color(0.84, 0.86, 0.89), Color(0.90, 0.82, 0.72), Color(0.76, 0.75, 0.74)]
const CLAYS := [Color(1, 1, 1), Color(0.88, 0.80, 0.70), Color(0.96, 0.90, 0.84), Color(0.80, 0.78, 0.74), Color(0.86, 0.71, 0.58)]
const OLD_WOOD := Color(0.62, 0.55, 0.47)
const OUT := 0.30                 ## how deep doors and windows are set
const DOOR := Vector2(0.95, 1.85)
const WINDOW := Vector2(0.46, 0.50)

var m: EraMason
var rng := RandomNumberGenerator.new()
var door_x := 0.0
var _seed := 0


## A house at `at` turned by `yaw`; taller than 4 m it has an upper room set
## back on the roof. Returns where its door is, in the mason's space.
static func build(p_m: EraMason, at: Vector3, size: Vector3, yaw: float, key := "stone", number := 0) -> Vector3:
	var h := EraHut.new()
	h.m = p_m
	h._seed = number
	h.rng.seed = number * 7919 + 13
	return h._build(at, size, yaw, key)


func _build(at: Vector3, size: Vector3, yaw: float, key: String) -> Vector3:
	var was := m.frame
	m.frame = was * Transform3D(Basis(Vector3.UP, yaw), at)
	var tint: Color = STONES[rng.randi() % STONES.size()] if key == "stone" else CLAYS[rng.randi() % CLAYS.size()]
	var low := minf(size.y, 2.9 + 0.2 * rng.randf())
	door_x = rng.randf_range(-size.x * 0.26, size.x * 0.26)
	_walls(key, Vector3(size.x, low, size.z), tint, true)
	if key == "stone" and rng.randf() < 0.6:
		_courses(Vector3(size.x, low, size.z))
	_roof(Vector3(size.x, low, size.z), tint)
	_body(Vector3(size.x, low, size.z))
	if size.y > 4.0:
		_upper(size, low, "plaster" if key == "stone" else "stone")
	else:
		_on_the_roof(size, low)
	_before(Vector3(size.x, low, size.z), key, tint)
	var door := m.frame * Vector3(door_x, 0, size.z * 0.5)
	m.frame = was
	return door


func _body(size: Vector3) -> void:
	var s := BoxShape3D.new()
	s.size = Vector3(size.x, size.y + 1.3, size.z)
	m._solid(s, m.frame * Transform3D(Basis.IDENTITY, Vector3(0, size.y * 0.5 - 0.35, 0)))


## How far a wall strays from true at a point, m.
func _stray(p: Vector3) -> Vector2:
	var k := float(_seed)
	return Vector2(sin(p.y * 1.7 + p.z * 1.2 + k) + 0.6 * sin(p.z * 2.7 + k * 2.0), sin(p.y * 1.5 + p.x * 1.3 + k * 1.7) + 0.6 * sin(p.x * 2.9 - k)) * 0.028


## The four walls as one skin, with the door's and the windows' holes left
## open in the front and what is behind them set in.
func _walls(key: String, size: Vector3, tint: Color, front: bool) -> void:
	var hw := size.x * 0.5
	var hd := size.z * 0.5
	var sill := size.y * 0.52
	var holes: Array = []
	if front:
		holes.append(Rect2(door_x - DOOR.x * 0.5, 0.0, DOOR.x, DOOR.y))
		for x: float in [door_x - 1.75 - rng.randf() * 0.3, door_x + 1.75 + rng.randf() * 0.3]:
			if absf(x) < hw - 0.55:
				holes.append(Rect2(x - WINDOW.x * 0.5, sill, WINDOW.x, WINDOW.y))
	for side in 4:
		var turn := Basis(Vector3.UP, side * PI * 0.5)
		var long := (hw if side % 2 == 0 else hd)
		var deep := (hd if side % 2 == 0 else hw)
		var xs: Array[float] = [-long, long]
		var ys: Array[float] = [-0.9, 0.0, 0.55, size.y]
		var mine: Array = holes if side == 0 else []
		if mine.is_empty():
			ys.append(size.y * 0.6)
		for h: Rect2 in mine:
			xs.append_array([h.position.x, h.end.x])
			ys.append_array([h.position.y, h.end.y])
		xs = _lines(xs, 1.5)
		ys = _lines(ys, 9.0)
		var v := PackedVector3Array()
		var n := PackedVector3Array()
		var uv := PackedVector2Array()
		var c := PackedColorArray()
		var idx := PackedInt32Array()
		for y in ys:
			for x in xs:
				# leaning in toward the top, thicker at the foot, corners shared by both walls
				var lean := lerpf(0.05, -0.05, clampf(y / size.y, 0.0, 1.0)) + (0.05 if y < -0.1 else 0.0)
				var p := turn * Vector3(x * (1.0 + lean / long), y, deep + lean)
				var off := _stray(p) * (0.4 if _by_a_hole(mine, x, y) else 1.0)
				p.x += off.x
				p.z += off.y
				if y >= size.y - 0.01:
					p.y += 0.05 * sin(p.x * 1.1 + _seed) + 0.03 * sin(p.z * 1.9)
				v.append(p)
				n.append(turn * Vector3(0, 0.02, 1).normalized())
				uv.append(Vector2(x + side * 3.7, -y))
				c.append(Color(tint, m._high((m.frame * p).y)))
		var w := xs.size()
		for j in ys.size() - 1:
			for i in w - 1:
				var mid := Vector2(xs[i] + xs[i + 1], ys[j] + ys[j + 1]) * 0.5
				if mine.any(func(h: Rect2) -> bool: return h.has_point(mid)):
					continue
				var a := j * w + i
				idx.append_array([a, a + w, a + 1, a + 1, a + w, a + w + 1])
		m._add(key, v, n, uv, c, idx, m.frame)
	for h: Rect2 in holes:
		_opening(key, h, hd, tint, h.position.y < 0.1)


static func _lines(at: Array[float], most: float) -> Array[float]:
	at.sort()
	var out: Array[float] = [at[0]]
	for i in range(1, at.size()):
		var gap := at[i] - out[-1]
		if gap < 0.02:
			continue
		var n := ceili(gap / most)
		var from: float = out[-1]
		for k in range(1, n + 1):
			out.append(from + gap * k / n)
	return out


static func _by_a_hole(holes: Array, x: float, y: float) -> bool:
	for h: Rect2 in holes:
		if h.grow(0.05).has_point(Vector2(x, y)):
			return true
	return false


## What closes a hole: the wall's thickness round it, its lintel, and a plank
## door (shut, ajar, or a hanging cloth) or a dark window with a shutter.
func _opening(key: String, h: Rect2, hd: float, tint: Color, door: bool) -> void:
	var c := h.get_center()
	for s: float in [-1.0, 1.0]:
		m.box(key, Vector3(c.x + s * (h.size.x * 0.5 + 0.03), c.y, hd - OUT * 0.5 - 0.02), Vector3(0.06, h.size.y + 0.06, OUT), 0.0, false, tint * 0.85)
	if not door:
		m.box("wood", Vector3(c.x, h.position.y - 0.02, hd - 0.10), Vector3(h.size.x + 0.12, 0.06, 0.34), 0.0, false, OLD_WOOD)
	m.box("wood", Vector3(c.x, h.end.y + 0.07, hd - 0.10), Vector3(h.size.x + rng.randf_range(0.4, 0.7), 0.15, 0.34), 0.0, false, OLD_WOOD * rng.randf_range(0.8, 1.0), Vector2(0, rng.randf_range(-0.02, 0.02)))
	if not door:
		m.box("dark", Vector3(c.x, c.y, hd - OUT), Vector3(h.size.x + 0.05, h.size.y + 0.05, 0.04), 0.0, false)
		for k in 2:
			m.box("wood", Vector3(c.x - 0.08 + k * 0.16, c.y, hd - OUT * 0.55), Vector3(0.035, h.size.y, 0.035), 0.0, false, OLD_WOOD)
		if rng.randf() < 0.5:
			var open := rng.randf_range(0.2, 1.1)
			m.box("wood", Vector3(c.x + h.size.x * 0.5 + 0.04 + 0.22 * cos(open), c.y, hd + 0.04 + 0.22 * sin(open)), Vector3(0.44, h.size.y, 0.04), -open, false, OLD_WOOD * 0.9)
		return
	m.box("pale_stone", Vector3(c.x, 0.02, hd - 0.06), Vector3(h.size.x + 0.25, 0.14, 0.62), 0.0, false, Color(0.55, 0.54, 0.52))
	var kind := rng.randf()
	m.box("dark", Vector3(c.x, c.y, hd - OUT - 0.30), Vector3(h.size.x + 0.3, h.size.y + 0.05, 0.04), 0.0, false)
	if kind < 0.24:         # a woven cloth hung in the doorway
		for i in 5:
			var x := c.x - h.size.x * 0.5 + (i + 0.5) * h.size.x / 5.0
			m.box(["red_cloth", "ochre_cloth", "blue_cloth"][_seed % 3] if i % 2 == 0 else "white_cloth", Vector3(x, c.y + 0.07, hd - OUT * 0.7 + 0.025 * sin(i * 2.2)), Vector3(h.size.x / 5.0 + 0.01, h.size.y - 0.12, 0.02), 0.25 * sin(i * 2.2 + 1.0), false, Color(0.9, 0.88, 0.85))
		return
	var ajar := 0.0 if kind < 0.72 else rng.randf_range(0.5, 1.2)
	var hinge := Vector3(c.x - h.size.x * 0.5 + 0.02, 0, hd - OUT)
	var was := m.frame
	m.frame = was * Transform3D(Basis(Vector3.UP, ajar), hinge)
	for i in 4:
		m.box("wood", Vector3((i + 0.5) * h.size.x / 4.0, c.y, 0.004 * (i % 2)), Vector3(h.size.x / 4.0 - 0.008, h.size.y - 0.04, 0.05), 0.0, false, OLD_WOOD * (0.82 + 0.09 * ((i * 3 + _seed) % 3)))
	for y: float in [0.35, 1.45]:
		m.box("wood", Vector3(h.size.x * 0.5, y, 0.035), Vector3(h.size.x - 0.06, 0.12, 0.03), 0.0, false, OLD_WOOD * 0.7)
	m.box("iron", Vector3(h.size.x - 0.12, 0.95, 0.045), Vector3(0.05, 0.12, 0.03), 0.0, false)
	m.frame = was


## Beams laid flat in the wall, showing as dark bands round the house.
func _courses(size: Vector3) -> void:
	for y: float in [DOOR.y + 0.22] if size.y < 2.95 else [0.62, DOOR.y + 0.22]:
		for s: float in [-1.0, 1.0]:
			if y > DOOR.y or s < 0.0:
				m.box("wood", Vector3(0, y, s * (size.z * 0.5 - 0.04)), Vector3(size.x + 0.14, 0.11, 0.20), 0.0, false, OLD_WOOD * 0.8)
			m.box("wood", Vector3(s * (size.x * 0.5 - 0.04), y + 0.09, 0), Vector3(0.20, 0.11, size.z + 0.14), 0.0, false, OLD_WOOD * 0.85)


## Poles, brush and beaten earth, a hand's breadth higher in the middle and
## ragged at its edge.
func _roof(size: Vector3, _tint: Color, y0 := 0.0) -> void:
	var hw := size.x * 0.5 + 0.28
	var hd := size.z * 0.5 + 0.28
	var top := y0 + size.y
	var n := maxi(4, int(size.x / 0.62))
	for i in n:
		var x := -size.x * 0.5 + 0.25 + i * (size.x - 0.5) / (n - 1) + rng.randf_range(-0.06, 0.06)
		var fat := rng.randf_range(0.10, 0.15)
		m.box("wood", Vector3(x, top - 0.06, rng.randf_range(-0.05, 0.05)), Vector3(fat, fat, size.z + rng.randf_range(0.62, 0.95)), rng.randf_range(-0.03, 0.03), false, OLD_WOOD * rng.randf_range(0.75, 1.0))
	m.box("straw", Vector3(0, top + 0.045, 0), Vector3(hw * 2.0 + 0.06, 0.07, hd * 2.0 + 0.06), 0.0, false, Color(0.50, 0.46, 0.38))
	const N := 7
	var v := PackedVector3Array()
	var nn := PackedVector3Array()
	var uv := PackedVector2Array()
	var c := PackedColorArray()
	var idx := PackedInt32Array()
	var shade := Color(1, 1, 1) * rng.randf_range(0.80, 1.0)
	var at := func(i: int, j: int) -> Vector3:
		var a := Vector2(i, j) / (N - 1) * 2.0 - Vector2.ONE
		var p := Vector3(a.x * hw, 0, a.y * hd)
		var edge := maxf(absf(a.x), absf(a.y))
		p.x += 0.05 * sin(p.z * 3.1 + _seed) * edge
		p.z += 0.05 * sin(p.x * 2.7 + _seed * 2.0) * edge
		p.y = top + 0.30 + 0.10 * (1.0 - edge * edge) + 0.03 * sin(p.x * 2.3 + _seed) * sin(p.z * 2.9)
		return p
	for j in N:
		for i in N:
			var p: Vector3 = at.call(i, j)
			v.append(p)
			nn.append(Vector3(p.x * 0.04, 1.0, p.z * 0.04).normalized())
			uv.append(Vector2(p.x, p.z))
			c.append(Color(shade, 1.0))
	for j in N - 1:
		for i in N - 1:
			var a := j * N + i
			idx.append_array([a, a + 1, a + N, a + 1, a + N + 1, a + N])
	# the edge, hung with what the rain has drawn down
	var rim: Array = []
	for i in N - 1: rim.append([i, 0, Vector3(0, 0.2, -1)])
	for j in N - 1: rim.append([N - 1, j, Vector3(1, 0.2, 0)])
	for i in N - 1: rim.append([N - 1 - i, N - 1, Vector3(0, 0.2, 1)])
	for j in N - 1: rim.append([0, N - 1 - j, Vector3(-1, 0.2, 0)])
	for k in rim.size():
		var a: Array = rim[k]
		var b: Array = rim[(k + 1) % rim.size()]
		var p: Vector3 = at.call(a[0], a[1])
		var q: Vector3 = at.call(b[0], b[1])
		var base := v.size()
		for pt: Array in [[p, 0.0], [q, 0.0], [q, 0.24 + 0.05 * sin(k * 2.3 + 2.3 + _seed)], [p, 0.24 + 0.05 * sin(k * 2.3 + _seed)]]:
			var w: Vector3 = pt[0] - Vector3(0, pt[1], 0)
			v.append(w)
			nn.append((a[2] as Vector3).normalized())
			uv.append(Vector2(w.x + w.z, -w.y))
			c.append(Color(shade * 0.9, 1.0))
		idx.append_array([base, base + 2, base + 1, base, base + 3, base + 2])
	m._add("roof", v, nn, uv, c, idx, m.frame)


## A smaller room on part of the roof, the rest a terrace.
func _upper(size: Vector3, low: float, key: String) -> void:
	var was := m.frame
	var w := size.x * 0.62
	var d := size.z * 0.80
	m.frame = was * Transform3D(Basis.IDENTITY, Vector3((size.x - w) * 0.5 * (1.0 if _seed % 2 == 0 else -1.0), low + 0.2, -(size.z - d) * 0.5))
	var door := door_x
	door_x = 0.0
	var high := maxf(size.y - low - 0.2, 2.2)
	var tint: Color = CLAYS[rng.randi() % CLAYS.size()]
	_walls(key, Vector3(w, high, d), tint, true)
	_roof(Vector3(w, high, d), tint)
	_body(Vector3(w, high, d))
	m.frame = was
	door_x = door
	_ladder(Vector3(-size.x * 0.5 + 0.7 if _seed % 2 == 0 else size.x * 0.5 - 0.7, 0, size.z * 0.5 + 0.75), low + 0.9)


func _ladder(foot: Vector3, high: float) -> void:
	var lean := -0.24
	var was := m.frame
	m.frame = was * Transform3D(Basis.from_euler(Vector3(lean, 0, 0)), foot)
	for s: float in [-0.2, 0.2]:
		m.box("wood", Vector3(s, high * 0.5, 0), Vector3(0.06, high, 0.06), 0.0, false, OLD_WOOD)
	for i in int(high / 0.34):
		m.box("wood", Vector3(0, 0.28 + i * 0.34, 0), Vector3(0.46, 0.045, 0.045), 0.0, false, OLD_WOOD * 0.9)
	m.frame = was


## What is kept or done up there: the stone that rolls the earth tight after
## rain, winter fodder, fruit drying on a cloth, the smoke hole.
func _on_the_roof(size: Vector3, low: float) -> void:
	var y := low + 0.34
	if rng.randf() < 0.45:
		m.thing("roof_roller", Vector3(rng.randf_range(-0.25, 0.25) * size.x, y, rng.randf_range(-0.2, 0.25) * size.z), rng.randf() * TAU)
	if rng.randf() < 0.4:
		m.thing("hay", Vector3(rng.randf_range(-0.2, 0.2) * size.x, y, -size.z * 0.18), rng.randf() * TAU, rng.randf_range(0.8, 1.15))
	elif rng.randf() < 0.55:
		m.thing("drying_cloth", Vector3(rng.randf_range(-0.2, 0.2) * size.x, y + 0.02, size.z * 0.1), rng.randf_range(-0.3, 0.3))
	if rng.randf() < 0.6:
		m.turned("roof", Vector3(size.x * 0.24, y - 0.05, -size.z * 0.24), PackedVector2Array([Vector2(0.34, 0.0), Vector2(0.24, 0.34), Vector2(0.15, 0.42), Vector2(0.10, 0.36)]), 10)
	if rng.randf() < 0.35:
		_ladder(Vector3((size.x * 0.5 - 0.6) * (-1.0 if door_x > 0.0 else 1.0), 0, size.z * 0.5 + 0.72), low + 0.8)


## In front of the wall: a clay bench, or a roof of brush on posts.
func _before(size: Vector3, key: String, tint: Color) -> void:
	var f := size.z * 0.5
	var side := -1.0 if door_x > 0.0 else 1.0
	var free := size.x * 0.5 - absf(door_x) * (1.0 if side * door_x < 0.0 else -1.0) - DOOR.x * 0.5
	var x := door_x + side * (DOOR.x * 0.5 + 0.35 + 0.8)
	if rng.randf() < 0.5 and absf(x) + 0.8 < size.x * 0.5 and free > 1.2:
		m.box("plaster" if key == "plaster" else "stone", Vector3(x, 0.10, f + 0.22), Vector3(1.6, 0.66, 0.5), 0.0, true, tint * 0.95)
	if rng.randf() < 0.28:
		var d := 1.9
		for s: float in [-1.0, 1.0]:
			m.box("wood", Vector3(door_x + s * 1.25, 1.05, f + d), Vector3(0.12, 2.5, 0.12), 0.0, true, OLD_WOOD)
		m.box("wood", Vector3(door_x, 2.32, f + d), Vector3(3.0, 0.13, 0.13), 0.0, false, OLD_WOOD)
		for i in 5:
			m.box("wood", Vector3(door_x - 1.2 + i * 0.6, 2.44, f + d * 0.5), Vector3(0.09, 0.09, d + 0.5), 0.0, false, OLD_WOOD * 0.9)
		m.box("straw", Vector3(door_x, 2.55, f + d * 0.5), Vector3(3.1, 0.14, d + 0.4), 0.0, false, Color(0.52, 0.47, 0.36), Vector2(0.02, 0.01))
