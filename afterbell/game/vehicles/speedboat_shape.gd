class_name SpeedboatShape
extends RefCounted
## The motor boat's body, cut in code: a planing hull with a sharp bow, a
## chine and spray rails, a decked bow, a windscreen on a console, four seats
## on a flat floor and an outboard motor on the stern. No maker's boat is
## copied. Bow at -Z, the water's surface at y 0 as it lies still.

const LONG := 5.8
const BEAM := 2.14
const FLOOR := 0.10
const STATIONS := 25
const DECK_FROM := 0.60        ## share of the length from which the bow is decked
const RIM := 0.11              ## how thick the sides are
const HUB := Vector3(-0.46, 0.93, -0.30)   ## the steering wheel's middle
const RAKE := 0.42
const MOTOR := Vector3(0.0, 0.52, 2.98)    ## where the motor turns on the stern
const SEATS := [Vector3(-0.46, 0, 0.36), Vector3(0.46, 0, 0.36), Vector3(-0.46, 0, 1.42), Vector3(0.46, 0, 1.42)]
const COLOURS := {"paint": Color("e4e0d6"), "bottom": Color("56302a"), "band": Color("2f4350"), "deck": Color("9d9382"), "plastic": Color("2a2c2d"),
	"seat": Color("6e6455"), "steel": Color("a7aaab"), "cowl": Color("33373a"), "headlamp": Color("f4efe0"), "gauge": Color("20262a"), "rope": Color("8c7a58")}

static var _made := {}


## id of its material -> its mesh: the hull with all that stands on it, the
## motor, the propeller and the wheel apart, since they turn.
static func parts() -> Dictionary:
	if not _made.is_empty():
		return _made
	var hull := {}
	_shell(hull)
	_inside(hull)
	_fittings(hull)
	var motor := {}
	_motor(motor)
	var prop := {}
	for i in 3:
		_box(prop, "steel", Transform3D(Basis(Vector3.BACK, i * TAU / 3.0) * Basis(Vector3.UP, 0.55), Vector3.ZERO) * Transform3D(Basis.IDENTITY, Vector3(0, 0.085, 0)), Vector3(0.085, 0.15, 0.012))
	_box(prop, "steel", Transform3D(Basis(Vector3.BACK, 0.6), Vector3.ZERO), Vector3(0.06, 0.06, 0.13))
	var wheel := {}
	_ring(wheel, "plastic", 0.185, 0.016)
	for a: float in [PI, 0.0, -PI * 0.5]:
		_bar(wheel, "steel", Vector3.ZERO, Vector3(cos(a), sin(a), 0) * 0.18, 0.012)
	_box(wheel, "plastic", Transform3D.IDENTITY, Vector3(0.09, 0.09, 0.03))
	_made = {"hull": _commit(hull), "motor": _commit(motor), "prop": _commit(prop), "wheel": _commit(wheel)}
	return _made


# --- the hull's lines: t 0 at the stern, 1 at the bow ---------------------------------

static func half(t: float) -> float:
	return BEAM * 0.5 * (0.94 + 0.06 * smoothstep(0.0, 0.35, t)) * (1.0 - pow(maxf(0.0, (t - 0.42) / 0.58), 2.5)) + 0.015


static func rail(t: float) -> float:
	return 0.60 + 0.30 * t * t


static func chine(t: float) -> Vector2:
	return Vector2(half(t) * lerpf(0.90, 0.60, smoothstep(0.55, 1.0, t)), -0.06 + 0.66 * pow(t, 3.2))


static func keel(t: float) -> float:
	return -0.36 + 1.05 * pow(maxf(0.0, (t - 0.62) / 0.38), 2.3)


static func along(t: float) -> float:
	return LONG * (0.5 - t) - 0.16 * pow(maxf(0.0, (t - 0.7) / 0.3), 2.0)


static func _shell(m: Dictionary) -> void:
	# across a station: [the point, its material]; each strip has its own edge
	for s: float in [1.0, -1.0]:
		var bottom := func(t: float, u: float) -> Vector3:
			var c := chine(t)
			return Vector3(s * c.x * u, lerpf(minf(keel(t), c.y), c.y, pow(u, 1.15)), along(t))
		var side := func(t: float, u: float) -> Vector3:
			var c := chine(t)
			var flare := pow(u, lerpf(0.8, 1.5, smoothstep(0.5, 1.0, t)))
			return Vector3(s * lerpf(c.x + 0.035, half(t), flare), lerpf(c.y, rail(t), u), along(t))
		_strip(m, "bottom", bottom, 0.0, 1.0, 4, s)
		_strip(m, "bottom", func(t: float, u: float) -> Vector3: return Vector3(s * (chine(t).x + 0.035 * u), chine(t).y, along(t)), 0.0, 1.0, 1, s)
		_strip(m, "paint", side, 0.0, 0.56, 3, s)
		_strip(m, "band", side, 0.56, 0.74, 1, s)
		_strip(m, "paint", side, 0.74, 1.0, 1, s)
		# the rubbing strake, the rail's top and the inner side
		_strip(m, "plastic", func(t: float, u: float) -> Vector3: return Vector3(s * (half(t) + 0.03 * sin(u * PI)), rail(t) - 0.02 + 0.06 * u, along(t)), 0.0, 1.0, 3, s)
		_strip(m, "paint", func(t: float, u: float) -> Vector3: return Vector3(s * maxf(0.0, half(t) - RIM * u), rail(t) + 0.04, along(t)), 0.0, 1.0, 1, s)
		_strip(m, "deck", func(t: float, u: float) -> Vector3: return Vector3(s * maxf(0.0, half(t) - RIM), lerpf(rail(t) + 0.04, FLOOR, u), along(t)), 0.0, 1.0, 2, s, 0.04, DECK_FROM + 0.03)
		# two spray rails under it
		for k: float in [0.42, 0.72]:
			for i in 14:
				var a: Vector3 = bottom.call(0.06 + i * 0.055, k)
				var b: Vector3 = bottom.call(0.06 + (i + 1) * 0.055, k)
				_bar(m, "bottom", a, b, 0.022)
	# the decked bow, a little rounded
	_strip(m, "paint", func(t: float, u: float) -> Vector3:
		var w := maxf(0.0, half(t) - RIM)
		return Vector3(lerpf(w, -w, u), rail(t) + 0.04 + 0.07 * sin(u * PI) * w, along(t)), 0.0, 1.0, 8, 1.0, DECK_FROM, 1.0)
	# the stern
	var row: Array[Vector3] = [Vector3(0, keel(0.0), along(0.0))]
	for p: Vector2 in [chine(0.0), Vector2(half(0.0), 0.36), Vector2(half(0.0), rail(0.0) + 0.04), Vector2(0.36, rail(0.0) + 0.04), Vector2(0.30, 0.42)]:
		row.append(Vector3(p.x, p.y, along(0.0)))
	for s: float in [1.0, -1.0]:
		for i in range(1, row.size() - 1):
			_tri(m, "paint" if i > 1 else "bottom", row[0] * Vector3(s, 1, 1), row[i] * Vector3(s, 1, 1), row[i + 1] * Vector3(s, 1, 1), Vector3.BACK)
	_tri(m, "paint", row[0], row[-1], row[-1] * Vector3(-1, 1, 1), Vector3.BACK)
	_box(m, "paint", Transform3D(Basis.IDENTITY, Vector3(0, 0.27, along(0.0) - 0.08)), Vector3(half(0.0) * 2.0 - 0.1, 0.34, 0.12))
	for s: float in [1.0, -1.0]:
		_box(m, "paint", Transform3D(Basis.IDENTITY, Vector3(s * 0.68, 0.53, along(0.0) - 0.08)), Vector3(0.66, 0.22, 0.13))


static func _inside(m: Dictionary) -> void:
	_strip(m, "deck", func(t: float, u: float) -> Vector3:
		var w := maxf(0.0, half(t) - RIM)
		return Vector3(lerpf(w, -w, u), FLOOR, along(t)), 0.0, 1.0, 2, 1.0, 0.04, DECK_FROM + 0.03)
	# the bulkhead under the bow deck, with a door in it
	var z := along(DECK_FROM)
	var w := half(DECK_FROM) - RIM
	_box(m, "paint", Transform3D(Basis.IDENTITY, Vector3(0, (FLOOR + rail(DECK_FROM)) * 0.5, z)), Vector3(w * 2.0, rail(DECK_FROM) - FLOOR + 0.08, 0.04))
	_box(m, "deck", Transform3D(Basis.IDENTITY, Vector3(0, 0.40, z + 0.025)), Vector3(0.44, 0.44, 0.02))
	# the console, its face leaning, with three dials
	var lean := Basis(Vector3.RIGHT, -RAKE)
	_box(m, "paint", Transform3D(Basis.IDENTITY, Vector3(0, 0.80, z + 0.10)), Vector3(w * 2.0 - 0.02, 0.24, 0.26))
	_box(m, "plastic", Transform3D(lean, Vector3(HUB.x, 0.90, z + 0.235)), Vector3(0.62, 0.20, 0.05))
	for i in 3:
		_box(m, "gauge", Transform3D(lean, Vector3(HUB.x - 0.17 + i * 0.17, 0.925, z + 0.265)), Vector3(0.11, 0.11, 0.012))
	_bar(m, "steel", Vector3(HUB.x, 0.86, z + 0.22), HUB, 0.028)
	# the lever at the driver's right hand
	_box(m, "plastic", Transform3D(Basis.IDENTITY, Vector3(-0.08, 0.86, z + 0.27)), Vector3(0.09, 0.14, 0.12))
	_bar(m, "steel", Vector3(-0.08, 0.92, z + 0.29), Vector3(-0.08, 1.07, z + 0.24), 0.014)
	_box(m, "plastic", Transform3D(Basis.IDENTITY, Vector3(-0.08, 1.08, z + 0.24)), Vector3(0.09, 0.035, 0.035))
	for i in SEATS.size():
		var p: Vector3 = SEATS[i]
		var back := Basis(Vector3.RIGHT, 0.20)
		_box(m, "plastic", Transform3D(Basis.IDENTITY, Vector3(p.x, FLOOR + 0.13, p.z)), Vector3(0.40, 0.26, 0.40))
		_soft(m, "seat", Transform3D(Basis(Vector3.RIGHT, 0.06), Vector3(p.x, FLOOR + 0.32, p.z)), Vector3(0.52, 0.14, 0.52))
		_soft(m, "seat", Transform3D(back, Vector3(p.x, FLOOR + 0.62, p.z + 0.27)), Vector3(0.50, 0.56, 0.12))
		_box(m, "band", Transform3D(back, Vector3(p.x, FLOOR + 0.62, p.z + 0.27)), Vector3(0.10, 0.565, 0.125))


static func _fittings(m: Dictionary) -> void:
	# the windscreen's frame; the panes are glass()
	var g := pane()
	for i in g.size() - 1:
		_bar(m, "steel", g[i][1], g[i + 1][1], 0.022)
		_bar(m, "steel", g[i][0], g[i + 1][0], 0.016)
	for e: Array in g:
		_bar(m, "steel", e[0], e[1], 0.020)
	# a hand rail round the bow
	for s: float in [1.0, -1.0]:
		var last := Vector3.INF
		for i in 9:
			var t := lerpf(0.68, 0.985, i / 8.0)
			var foot := Vector3(s * maxf(0.0, half(t) - 0.09), rail(t) + 0.05, along(t))
			var top := foot + Vector3(0, 0.24 * smoothstep(0.0, 0.25, i / 8.0), 0)
			if last.is_finite():
				_bar(m, "steel", last, top, 0.014)
			if i % 2 == 0 and i > 0:
				_bar(m, "steel", foot, top, 0.012)
			last = top
	# cleats, the running lamps, a searchlight, a rope laid down on the deck
	for p: Vector3 in [Vector3(0, rail(0.9) + 0.09, along(0.9)), Vector3(0.93, rail(0.05) + 0.06, along(0.06)), Vector3(-0.93, rail(0.05) + 0.06, along(0.06))]:
		_box(m, "steel", Transform3D(Basis.IDENTITY, p), Vector3(0.05, 0.05, 0.08))
		_box(m, "steel", Transform3D(Basis.IDENTITY, p + Vector3(0, 0.03, 0)), Vector3(0.04, 0.025, 0.20))
	var lamp := Vector3(0, rail(0.8) + 0.20, along(0.8))
	_bar(m, "steel", lamp - Vector3(0, 0.12, 0), lamp, 0.02)
	_soft(m, "plastic", Transform3D(Basis.IDENTITY, lamp), Vector3(0.17, 0.16, 0.14))
	_box(m, "headlamp", Transform3D(Basis.IDENTITY, lamp - Vector3(0, 0, 0.068)), Vector3(0.12, 0.11, 0.015))
	for k in 3:
		var r := 0.13 + k * 0.035
		for i in 18:
			var a := TAU * i / 18.0
			var b := TAU * (i + 1) / 18.0
			var c := Vector3(0.02, rail(0.7) + 0.105 + 0.012 * (k % 2), along(0.7))
			_bar(m, "rope", c + Vector3(cos(a) * r, 0, sin(a) * r), c + Vector3(cos(b) * r, 0, sin(b) * r), 0.02)
	# fenders that hang by the jetty
	for s: float in [1.0, -1.0]:
		for t: float in [0.22, 0.5]:
			var p := Vector3(s * (half(t) + 0.085), 0.30, along(t))
			_soft(m, "band", Transform3D(Basis.IDENTITY, p), Vector3(0.15, 0.40, 0.15))
			_bar(m, "rope", p + Vector3(0, 0.18, 0), Vector3(s * (half(t) - 0.03), rail(t) + 0.05, along(t)), 0.012)


## The windscreen: [its foot, its head] from one side round to the other.
static func pane() -> Array:
	var z := along(DECK_FROM)
	var w := half(DECK_FROM) - 0.07
	var y := rail(DECK_FROM) + 0.05
	var out := []
	for p: Array in [[Vector3(w, y, z + 0.62), Vector3(w - 0.05, y + 0.26, z + 0.72)], [Vector3(w, y, z + 0.02), Vector3(w - 0.09, y + 0.40, z + 0.24)], [Vector3(w * 0.42, y + 0.05, z - 0.16), Vector3(w * 0.40, y + 0.45, z + 0.10)]]:
		out.append(p)
	for i in [2, 1, 0]:
		out.append([out[i][0] * Vector3(-1, 1, 1), out[i][1] * Vector3(-1, 1, 1)])
	return out


## Across the hull's inside, a little over the lake: never seen, it only
## keeps the lake from being drawn over the floor (Speedboat._dry).
const LID := 0.27


static func lid() -> ArrayMesh:
	var m := {}
	_strip(m, "deck", func(t: float, u: float) -> Vector3:
		var w := maxf(0.0, half(t) - RIM * 0.5)
		return Vector3(lerpf(w, -w, u), LID, along(t)), 0.0, 1.0, 2, 1.0, 0.03, DECK_FROM + 0.02)
	return _commit(m)


static func glass() -> ArrayMesh:
	var m := {}
	var g := pane()
	for i in g.size() - 1:
		var out := ((g[i][0] + g[i + 1][0]) as Vector3) * Vector3(1, 0, 1) - Vector3(0, 0, 1)
		_tri(m, "glass", g[i][0], g[i + 1][0], g[i + 1][1], out)
		_tri(m, "glass", g[i][0], g[i + 1][1], g[i][1], out)
	return _commit(m)


## In its own space: it turns about its middle's upright line.
static func _motor(m: Dictionary) -> void:
	_soft(m, "cowl", Transform3D(Basis(Vector3.RIGHT, -0.05), Vector3(0, 0.40, 0.16)), Vector3(0.38, 0.46, 0.56))
	_box(m, "band", Transform3D(Basis(Vector3.RIGHT, -0.05), Vector3(0, 0.33, 0.16)), Vector3(0.385, 0.05, 0.50))
	_soft(m, "plastic", Transform3D(Basis.IDENTITY, Vector3(0, 0.12, 0.13)), Vector3(0.28, 0.20, 0.42))
	_box(m, "plastic", Transform3D(Basis.IDENTITY, Vector3(0, -0.02, -0.04)), Vector3(0.24, 0.32, 0.12))
	_soft(m, "cowl", Transform3D(Basis(Vector3.RIGHT, 0.04), Vector3(0, -0.36, 0.16)), Vector3(0.11, 0.86, 0.26))
	_box(m, "cowl", Transform3D(Basis.IDENTITY, Vector3(0, -0.60, 0.24)), Vector3(0.24, 0.02, 0.42))
	_soft(m, "cowl", Transform3D(Basis.IDENTITY, Vector3(0, -0.80, 0.20)), Vector3(0.13, 0.13, 0.40))
	_box(m, "cowl", Transform3D(Basis(Vector3.RIGHT, 0.25), Vector3(0, -0.94, 0.18)), Vector3(0.02, 0.22, 0.18))


const PROP := Vector3(0, -0.80, 0.45)    ## the propeller, in the motor's space


# --- the cutting ------------------------------------------------------------------------

static func _bag(m: Dictionary, id: String) -> Dictionary:
	if not m.has(id):
		m[id] = {"v": PackedVector3Array(), "n": PackedVector3Array(), "i": PackedInt32Array()}
	return m[id]


## A sheet swept along the hull, smooth within itself. `s` is the side that
## is outside.
static func _strip(m: Dictionary, id: String, at: Callable, u0: float, u1: float, rows: int, s: float, t0 := 0.0, t1 := 1.0) -> void:
	var b := _bag(m, id)
	var n := maxi(4, roundi((t1 - t0) * STATIONS))
	var from: int = b.v.size()
	for i in n + 1:
		for k in rows + 1:
			var t := lerpf(t0, t1, float(i) / n)
			var u := lerpf(u0, u1, float(k) / rows)
			var p: Vector3 = at.call(t, u)
			var dt: Vector3 = (at.call(minf(t1, t + 0.01), u) as Vector3) - (at.call(maxf(t0, t - 0.01), u) as Vector3)
			var du: Vector3 = (at.call(t, minf(1.0, u + 0.02)) as Vector3) - (at.call(t, maxf(0.0, u - 0.02)) as Vector3)
			var nm := dt.cross(du) * s
			b.v.append(p)
			b.n.append(nm.normalized() if nm.length_squared() > 1e-12 else Vector3.UP)
	for i in n:
		for k in rows:
			var a := from + i * (rows + 1) + k
			var c := a + rows + 1
			for q: Array in [[a, a + 1, c + 1], [a, c + 1, c]]:
				var want: Vector3 = b.n[q[0]] + b.n[q[1]] + b.n[q[2]]
				var is_so: Vector3 = ((b.v[q[1]] as Vector3) - b.v[q[0]]).cross((b.v[q[2]] as Vector3) - b.v[q[0]])
				b.i.append_array([q[0], q[2], q[1]] if is_so.dot(want) > 0.0 else q)


static func _tri(m: Dictionary, id: String, a: Vector3, b: Vector3, c: Vector3, out: Vector3) -> void:
	var g := _bag(m, id)
	var n := (b - a).cross(c - a)
	if n.length_squared() < 1e-12:
		return
	var i: int = g.v.size()
	var flip := n.dot(out) > 0.0
	n = n.normalized() * (1.0 if flip else -1.0)
	g.v.append_array([a, b, c])
	g.n.append_array([n, n, n])
	g.i.append_array([i, i + 2, i + 1] if flip else [i, i + 1, i + 2])


static func _box(m: Dictionary, id: String, at: Transform3D, size: Vector3) -> void:
	for ax in 3:
		for s: float in [1.0, -1.0]:
			var n := Vector3.ZERO
			n[ax] = s
			var u := Vector3.ZERO
			u[(ax + 1) % 3] = size[(ax + 1) % 3] * 0.5
			var v := Vector3.ZERO
			v[(ax + 2) % 3] = size[(ax + 2) % 3] * 0.5
			var c := n * size[ax] * 0.5
			var out := at.basis * n
			_tri(m, id, at * (c - u - v), at * (c + u - v), at * (c + u + v), out)
			_tri(m, id, at * (c - u - v), at * (c + u + v), at * (c - u + v), out)


## A box with round corners: a cushion, a cowling.
static func _soft(m: Dictionary, id: String, at: Transform3D, size: Vector3) -> void:
	const N := 12
	const R := 8
	var b := _bag(m, id)
	var from: int = b.v.size()
	var h := size * 0.5
	for r in R + 1:
		for i in N * 2 + 1:
			var la := -PI * 0.5 + PI * r / R
			var lo := TAU * i / (N * 2)
			var d := Vector3(cos(la) * cos(lo), sin(la), cos(la) * sin(lo))
			var p := Vector3(_pull(d.x), _pull(d.y), _pull(d.z))
			b.v.append(at * (p * h))
			var g := Vector3(pow(absf(p.x), 4.0) * signf(p.x) / h.x, pow(absf(p.y), 4.0) * signf(p.y) / h.y, pow(absf(p.z), 4.0) * signf(p.z) / h.z)
			b.n.append((at.basis * (g if g.length_squared() > 1e-9 else d)).normalized())
	for r in R:
		for i in N * 2:
			var a := from + r * (N * 2 + 1) + i
			var c := a + N * 2 + 1
			b.i.append_array([a, a + 1, c + 1, a, c + 1, c])


static func _pull(v: float) -> float:
	return signf(v) * pow(absf(v), 0.42)


static func _bar(m: Dictionary, id: String, a: Vector3, b: Vector3, thick: float) -> void:
	var d := b - a
	if d.length() < 0.001:
		return
	var z := d.normalized()
	var x := z.cross(Vector3.UP if absf(z.y) < 0.9 else Vector3.RIGHT).normalized()
	var y := z.cross(x)
	var g := _bag(m, id)
	var from: int = g.v.size()
	for e in 2:
		for i in 7:
			var o := x * cos(TAU * i / 6.0) + y * sin(TAU * i / 6.0)
			g.v.append((a if e == 0 else b) + o * thick * 0.5)
			g.n.append(o)
	for i in 6:
		g.i.append_array([from + i, from + i + 1, from + i + 8, from + i, from + i + 8, from + i + 7])


static func _ring(m: Dictionary, id: String, r: float, thick: float) -> void:
	for i in 20:
		var a := TAU * i / 20.0
		var b := TAU * (i + 1) / 20.0
		_bar(m, id, Vector3(cos(a), sin(a), 0) * r, Vector3(cos(b), sin(b), 0) * r, thick * 2.0)


static func _commit(m: Dictionary) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	for id: String in m:
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = m[id].v
		a[Mesh.ARRAY_NORMAL] = m[id].n
		a[Mesh.ARRAY_INDEX] = m[id].i
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		var mat := StandardMaterial3D.new()
		mat.resource_name = id
		mat.albedo_color = COLOURS.get(id, Color.WHITE)
		mesh.surface_set_material(mesh.get_surface_count() - 1, mat)
	return mesh
