extends "res://world/history/era_things.gd".Turner
## The sixth drawer of EraThings: the 1930s on the Great Zab. A raft on blown
## skins, sheaves of rice, an army's crates and its light machine gun, and an
## aeroplane with two pairs of wings and two men in it. A military report
## describes the raft: ten skins under a frame of poles and reeds, one paddle.
## The aeroplane is of the kind that flew here then, with no marks on it
## (docs/HISTORY.md).

const SPAN := 7.0                 ## half the wings' width


## Skin over rings: each a run of points round a middle, first to last. Closed
## at both ends; the shade is darker underneath.
func skin(key: String, rings: Array, shade := 1.0) -> void:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var uv := PackedVector2Array()
	var c := PackedColorArray()
	var idx := PackedInt32Array()
	var sides: int = (rings[0] as PackedVector3Array).size()
	var middles: Array[Vector3] = []
	for r: PackedVector3Array in rings:
		var mid := Vector3.ZERO
		for p in r:
			mid += p / sides
		middles.append(mid)
	for j in rings.size() - 1:
		for i in sides:
			var a: Vector3 = rings[j][i]
			var b: Vector3 = rings[j][(i + 1) % sides]
			var d: Vector3 = rings[j + 1][i]
			var e: Vector3 = rings[j + 1][(i + 1) % sides]
			var out := (b - a).cross(d - a)
			if out.length() < 1e-7:
				out = (e - b).cross(d - b)
			out = out.normalized()
			var flip := out.dot((a + e) * 0.5 - (middles[j] + middles[j + 1]) * 0.5) < 0.0
			if flip:
				out = -out
			var base := v.size()
			v.append_array([a, b, e, d])
			for k in 4:
				n.append(out)
				uv.append(Vector2(float(i + (1 if k in [1, 2] else 0)) / sides, j + (1 if k > 1 else 0)))
				var s := shade * lerpf(0.72, 1.04, smoothstep(-0.8, 0.5, out.y))
				c.append(Color(s, s, s))
			idx.append_array([base, base + 1, base + 2, base, base + 2, base + 3] if flip else [base, base + 2, base + 1, base, base + 3, base + 2])
	# round it: a point's light is the mean of the faces it stands between
	var sum := {}
	for i in v.size():
		var key_of := Vector3i((v[i] * 500.0).round())
		sum[key_of] = sum.get(key_of, []) + [n[i]]
	var soft := PackedVector3Array()
	for i in v.size():
		var all := Vector3.ZERO
		for other: Vector3 in sum[Vector3i((v[i] * 500.0).round())]:
			if other.dot(n[i]) > 0.55:
				all += other
		soft.append(all.normalized())
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = soft
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_COLOR] = c
	arr[Mesh.ARRAY_INDEX] = idx
	_g(key).add(arr, Transform3D.IDENTITY)


static func _round(at: Vector3, wide: float, high: float, square: float, sides := 14) -> PackedVector3Array:
	var out := PackedVector3Array()
	for i in sides:
		var a := TAU * i / sides
		var p := Vector2(cos(a), sin(a))
		var k := lerpf(1.0, 1.0 / maxf(absf(p.x), absf(p.y)), square)
		out.append(at + Vector3(p.x * k * wide, p.y * k * high, 0))
	return out


# --- the river --------------------------------------------------------------------------

## Ten blown skins tied under a frame of poplar poles, a mat of reeds on it:
## 3.6 m by 2.8 m, its deck 0.42 m over the water at y 0.
func _raft() -> void:
	for i in 10:
		var c := Vector3(-1.02 + (i % 4) * 0.68 if i < 8 else -0.34 + (i - 8) * 0.68, 0.10, (-1.30 if i < 4 else 1.30) if i < 8 else 0.0)
		lump("goatskin", c, Vector3(0.31, 0.24, 0.60), 0.10, i * 3, 1.05 + 0.18 * sin(i * 2.1))
		for s: float in [-1.0, 1.0]:                 # the legs, tied off
			bar("goatskin", c + Vector3(0.12 * s, 0.03, -0.52), c + Vector3(0.20 * s, 0.10, -0.78), 0.055, 0.028, 7, 0.9)
		bar("rope", c + Vector3(0, 0.0, -0.55), c + Vector3(0, 0.0, -0.61), 0.13, 0.13, 9, 0.8)
	for i in 5:
		var x := -1.28 + i * 0.64
		bar("timber", Vector3(x, 0.325, -1.86), Vector3(x + 0.03 * sin(i * 2.0), 0.335, 1.84), 0.042, 0.034, 7, 0.95 + 0.06 * sin(i * 3.0))
	for i in 9:
		var z := -1.72 + i * 0.43
		bar("timber", Vector3(-1.44, 0.385, z), Vector3(1.42, 0.38, z + 0.04 * sin(i * 1.7)), 0.030, 0.024, 6, 0.88 + 0.08 * cos(i * 2.0))
	for i in 44:                                     # reeds, laid close
		var x := -1.34 + i * 0.062
		bar("straw", Vector3(x, 0.415 + 0.006 * sin(i * 2.6), -1.62 + 0.10 * sin(i * 1.9)), Vector3(x + 0.02 * sin(i), 0.412, 1.60 + 0.09 * cos(i * 2.3)), 0.017, 0.012, 5, 0.80 + 0.22 * absf(sin(i * 1.3)))
	for z: float in [-1.2, 0.0, 1.2]:
		bar("rope", Vector3(-1.38, 0.43, z), Vector3(1.38, 0.43, z), 0.010, 0.010, 5)


## Skins blown and unblown on the bank, a bellows of reed beside them.
func _skins_drying() -> void:
	for i in 3:
		lump("goatskin", Vector3(-0.7 + i * 0.68, 0.20, 0.05 * sin(i * 2.0)), Vector3(0.29, 0.22, 0.56), 0.10, i * 5, 1.0 + 0.12 * i)
	for i in 2:
		lump("goatskin", Vector3(-0.2 + i * 0.9, 0.05, 1.1), Vector3(0.40, 0.045, 0.55), 0.10, i + 8, 1.3)
	bar("timber", Vector3(-1.2, 0.03, 0.9), Vector3(-0.2, 0.05, 1.7), 0.03, 0.022, 6)


## A pole flattened at its end; held at y 0.
func _paddle() -> void:
	bar("timber", Vector3(0, -1.15, 0), Vector3(0, 1.05, 0), 0.021, 0.019, 8)
	box("timber", Vector3(0, -1.42, 0), Vector3(0.17, 0.62, 0.022), Vector3.ZERO, 0.9)


## Cut rice stood up to dry, three sheaves leaning on one another.
func _rice_sheaves() -> void:
	for i in 3:
		var a := i * TAU / 3.0 + 0.4
		var foot := Vector3(cos(a) * 0.32, 0, sin(a) * 0.32)
		var top := Vector3(cos(a) * -0.05, 0.86, sin(a) * -0.05)
		for k in 14:
			var b := k * 2.4
			var r := 0.13 * sqrt((k + 0.5) / 14.0)
			var off := Vector3(cos(b) * r, 0, sin(b) * r)
			bar("straw", foot + off * 1.15, top + off * 0.7, 0.020, 0.012, 5, 0.85 + 0.2 * absf(sin(k * 1.7)))
			bar("straw", top + off * 0.7, top + off * 2.6 + Vector3(0, 0.06 - 0.10 * (k % 3), 0), 0.013, 0.022, 5, 1.12)
		bar("rope", foot.lerp(top, 0.62), foot.lerp(top, 0.68), 0.13, 0.13, 9)


# --- an army of 1932 ----------------------------------------------------------------------

## Four crates and a sack, as they are set down from a mule.
func _crates() -> void:
	for q: Array in [[Vector3(-0.32, 0.16, 0), 0.1, 0.95], [Vector3(0.36, 0.16, 0.05), -0.12, 0.85], [Vector3(0.02, 0.48, 0.02), 0.5, 1.0], [Vector3(-0.1, 0.16, 0.62), 1.4, 0.8]]:
		var turn := Vector3(0, q[1], 0)
		box("timber", q[0], Vector3(0.60, 0.30, 0.36), turn, q[2])
		for s: float in [-0.24, 0.24]:
			box("timber", (q[0] as Vector3) + Basis.from_euler(turn) * Vector3(s, 0, 0), Vector3(0.05, 0.315, 0.375), turn, float(q[2]) * 0.8)
	lump("khaki_cloth", Vector3(0.62, 0.17, 0.60), Vector3(0.28, 0.19, 0.24), 0.14, 4, 0.9)


## A crate tied on each side of a mule's saddle (EraBeast hangs it).
func _mule_crates() -> void:
	for s: float in [-1.0, 1.0]:
		for k in 2:
			box("timber", Vector3(s * 0.40, -0.02 - k * 0.27, 0.0), Vector3(0.30, 0.25, 0.60), Vector3(0, 0, s * 0.10), 0.92 - 0.1 * k)
	lump("khaki_cloth", Vector3(0, 0.20, 0), Vector3(0.34, 0.11, 0.42), 0.14, 7, 0.9)
	for z: float in [-0.2, 0.2]:
		bar("rope", Vector3(-0.56, -0.05, z), Vector3(0.0, 0.32, z), 0.010, 0.010, 5)
		bar("rope", Vector3(0.56, -0.05, z), Vector3(0.0, 0.32, z), 0.010, 0.010, 5)


## A light machine gun of the last war on two legs: a fat jacket round the
## barrel, a flat round magazine on top. Its muzzle to +z.
func _drum_gun() -> void:
	bar("iron", Vector3(0, 0.27, -0.02), Vector3(0, 0.27, 0.62), 0.050, 0.050, 14, 1.25)
	bar("iron", Vector3(0, 0.27, 0.60), Vector3(0, 0.27, 0.72), 0.052, 0.034, 14, 1.1)
	bar("dark", Vector3(0, 0.27, 0.721), Vector3(0, 0.27, 0.726), 0.026, 0.026, 10)
	box("iron", Vector3(0, 0.26, -0.18), Vector3(0.052, 0.085, 0.34))
	bar("iron", Vector3(0, 0.315, -0.10), Vector3(0, 0.355, -0.10), 0.105, 0.108, 20, 1.15)
	bar("iron", Vector3(0, 0.355, -0.10), Vector3(0, 0.366, -0.10), 0.034, 0.030, 12)
	box("walnut", Vector3(0, 0.235, -0.50), Vector3(0.042, 0.10, 0.32), Vector3(0.10, 0, 0), 1.1)
	box("walnut", Vector3(0, 0.185, -0.30), Vector3(0.030, 0.10, 0.045), Vector3(-0.35, 0, 0), 1.1)
	for s: float in [-1.0, 1.0]:
		bar("iron", Vector3(s * 0.02, 0.24, 0.50), Vector3(s * 0.20, 0.0, 0.58), 0.011, 0.009, 6)


## A bomb with its ring of a tail, as it falls: nose to +z.
func _bomb() -> void:
	skin("iron", [_round(Vector3(0, 0, 0.42), 0.01, 0.01, 0.0, 10), _round(Vector3(0, 0, 0.34), 0.07, 0.07, 0.0, 10), _round(Vector3(0, 0, 0.12), 0.11, 0.11, 0.0, 10), _round(Vector3(0, 0, -0.12), 0.10, 0.10, 0.0, 10), _round(Vector3(0, 0, -0.44), 0.03, 0.03, 0.0, 10)], 1.0)
	for i in 4:
		var a := i * PI * 0.5
		box("iron", Vector3(cos(a) * 0.075, sin(a) * 0.075, -0.40), Vector3(0.13 if i % 2 == 0 else 0.008, 0.008 if i % 2 == 0 else 0.13, 0.17))


# --- the aeroplane --------------------------------------------------------------------------

## Two pairs of wings, a round engine in front, two men behind one another.
## Its middle at the origin, its nose to +z. The screw is apart (`_screw`).
func _biplane() -> void:
	# the body: metal in front, cloth behind
	var rings: Array = []
	for r: Array in [[3.05, 0.40, 0.42, 0.0, 0.0], [2.75, 0.52, 0.55, 0.0, 0.15], [2.2, 0.54, 0.62, 0.02, 0.35], [1.2, 0.54, 0.68, 0.05, 0.55], [0.0, 0.54, 0.70, 0.06, 0.62], [-1.2, 0.50, 0.66, 0.06, 0.60]]:
		rings.append(_round(Vector3(0, r[3], r[0]), r[1], r[2], r[4], 16))
	skin("dope", rings, 1.12)
	rings = []
	for r: Array in [[-1.2, 0.50, 0.66, 0.06, 0.60], [-2.6, 0.40, 0.52, 0.12, 0.55], [-4.2, 0.24, 0.34, 0.20, 0.4], [-5.6, 0.07, 0.20, 0.28, 0.2]]:
		rings.append(_round(Vector3(0, r[3], r[0]), r[1], r[2], r[4], 16))
	skin("dope", rings, 1.0)
	# the engine: nine cylinders round a case
	bar("iron", Vector3(0, 0, 3.0), Vector3(0, 0, 3.42), 0.30, 0.17, 14, 0.9)
	for i in 9:
		var a := TAU * i / 9.0
		var out := Vector3(cos(a), sin(a), 0)
		bar("iron", out * 0.24 + Vector3(0, 0, 3.12), out * 0.64 + Vector3(0, 0, 3.12), 0.105, 0.095, 9, 0.75)
		bar("steel", out * 0.64 + Vector3(0, 0, 3.12), out * 0.69 + Vector3(0, 0, 3.12), 0.06, 0.05, 8, 0.8)
	for s: float in [-1.0, 1.0]:                         # what leads the smoke back
		bar("iron", Vector3(s * 0.52, -0.38, 2.9), Vector3(s * 0.60, -0.46, 1.5), 0.055, 0.050, 8, 1.2)
	# the wings: upper a little before the lower
	for s: float in [-1.0, 1.0]:
		_wing(Vector3(s * 0.05, 1.36, 0.78), s, SPAN, 0.06)
		_wing(Vector3(s * 0.46, -0.52, 0.42), s, SPAN - 0.1, 0.07)
		for x: float in [2.55, 5.35]:                     # struts, and the wires between them
			for z: float in [0.42, -0.62]:
				bar("dope", Vector3(s * x, -0.50 + 0.07 * (x - 0.46), z - 0.10), Vector3(s * x, 1.36 + 0.06 * x, z + 0.22), 0.030, 0.030, 7, 0.8)
		for z: float in [0.55, -0.55]:
			bar("steel", Vector3(s * 0.5, -0.50, z - 0.1), Vector3(s * 2.55, 1.50, z + 0.2), 0.007, 0.007, 4)
			bar("steel", Vector3(s * 2.55, -0.36, z - 0.1), Vector3(s * 5.35, 1.66, z + 0.2), 0.007, 0.007, 4)
			bar("steel", Vector3(s * 0.4, 1.36, z + 0.2), Vector3(s * 2.55, -0.36, z - 0.1), 0.007, 0.007, 4)
			bar("steel", Vector3(s * 2.55, 1.50, z + 0.2), Vector3(s * 5.35, -0.16, z - 0.1), 0.007, 0.007, 4)
			bar("dope", Vector3(s * 0.38, 0.62, z + 0.35), Vector3(s * 0.52, 1.38, z + 0.25), 0.026, 0.026, 7, 0.8)
		# the wheels, and what holds them
		bar("dope", Vector3(s * 0.42, -0.50, 1.6), Vector3(s * 0.92, -1.52, 1.35), 0.040, 0.036, 7, 0.8)
		bar("dope", Vector3(s * 0.42, -0.52, 0.2), Vector3(s * 0.92, -1.52, 1.30), 0.036, 0.032, 7, 0.8)
		bar("dark", Vector3(s * 0.88, -1.52, 1.33), Vector3(s * 1.04, -1.52, 1.33), 0.40, 0.40, 20, 2.4)
		bar("dope", Vector3(s * 1.03, -1.52, 1.33), Vector3(s * 1.055, -1.52, 1.33), 0.26, 0.24, 16, 0.9)
		# bombs under the lower wing
		for x: float in [1.5, 2.1]:
			bar("iron", Vector3(s * x, -0.66, 0.65), Vector3(s * x, -0.66, 0.0), 0.10, 0.07, 9)
	bar("iron", Vector3(-0.95, -1.52, 1.33), Vector3(0.95, -1.52, 1.33), 0.030, 0.030, 7)
	# the tail
	_fin([Vector3(0, 0.42, -4.35), Vector3(0, 1.30, -4.95), Vector3(0, 1.52, -5.35), Vector3(0, 1.42, -5.85), Vector3(0, 0.20, -6.05), Vector3(0, 0.05, -5.5)], Vector3(0.035, 0, 0))
	for s: float in [-1.0, 1.0]:
		_fin([Vector3(s * 0.10, 0.40, -4.45), Vector3(s * 1.45, 0.42, -4.75), Vector3(s * 1.95, 0.42, -5.10), Vector3(s * 1.95, 0.42, -5.65), Vector3(s * 0.15, 0.40, -5.80)], Vector3(0, 0.035, 0))
	bar("iron", Vector3(0, -0.02, -5.2), Vector3(0, -0.42, -5.55), 0.03, 0.03, 6)
	# two holes in the body, a pane before each, a gun on a ring behind
	for z: float in [0.18, -1.05]:
		bar("hide", Vector3(0, 0.70, z), Vector3(0, 0.79, z), 0.36, 0.34, 18, 0.7)
		bar("dark", Vector3(0, 0.785, z), Vector3(0, 0.793, z), 0.29, 0.29, 16)
		lump("hide", Vector3(0, 1.00, z - 0.02), Vector3(0.115, 0.145, 0.135), 0.03, 3, 0.75)      # a helmet
		lump("hide", Vector3(0, 0.78, z - 0.04), Vector3(0.25, 0.14, 0.17), 0.06, 5, 0.55)
	box("glass", Vector3(0, 0.95, 0.62), Vector3(0.50, 0.26, 0.012), Vector3(-0.45, 0, 0))
	bar("iron", Vector3(0.30, 0.86, -1.35), Vector3(0.30, 0.98, -1.95), 0.030, 0.026, 8)
	bar("iron", Vector3(0.30, 0.94, -1.45), Vector3(0.30, 0.975, -1.45), 0.095, 0.095, 14)


## One wing out from `root` to its side, `up` metres higher a metre.
func _wing(root: Vector3, s: float, span: float, up: float) -> void:
	var rings: Array = []
	for r: Array in [[0.0, 1.78], [0.35, 1.78], [0.70, 1.76], [0.90, 1.66], [0.965, 1.40], [1.0, 0.80]]:
		var x: float = (span - absf(root.x)) * float(r[0])
		var c: float = r[1]
		var ring := PackedVector3Array()
		for p: Array in [[0.50, 0.0], [0.42, 0.055], [0.22, 0.085], [-0.05, 0.080], [-0.32, 0.040], [-0.50, 0.0], [-0.30, -0.018], [0.0, -0.028], [0.30, -0.032]]:
			ring.append(root + Vector3(s * x, up * x + float(p[1]) * minf(1.0, c / 1.5), float(p[0]) * c))
		rings.append(ring)
	skin("dope", rings, 1.0)


## A flat piece of the tail: its rim, and half its thickness.
func _fin(rim: Array, thick: Vector3) -> void:
	var a := PackedVector3Array()
	var b := PackedVector3Array()
	var ra := PackedVector3Array()
	var rb := PackedVector3Array()
	var mid := Vector3.ZERO
	for p: Vector3 in rim:
		mid += p / rim.size()
	for p: Vector3 in rim:
		a.append(p + thick)
		b.append(p - thick)
		ra.append(mid + (p - mid) * 0.02 + thick)
		rb.append(mid + (p - mid) * 0.02 - thick)
	skin("dope", [ra, a, b, rb], 1.0)


## The screw, standing: two blades and a boss, turning round z.
func _screw() -> void:
	bar("steel", Vector3(0, 0, -0.10), Vector3(0, 0, 0.16), 0.11, 0.05, 12)
	for s: float in [-1.0, 1.0]:
		skin("walnut", [_round(Vector3(0, s * 0.05, 0), 0.05, 0.05, 0.0, 8)].map(func(_r: PackedVector3Array) -> PackedVector3Array: return _blade(s, 0.08, 0.055, 0.06, 0.9)) + [_blade(s, 0.60, 0.12, 0.030, 0.65), _blade(s, 1.20, 0.115, 0.020, 0.40), _blade(s, 1.62, 0.05, 0.010, 0.30)], 1.1)


static func _blade(s: float, y: float, wide: float, thick: float, turn: float) -> PackedVector3Array:
	var out := PackedVector3Array()
	for i in 8:
		var a := TAU * i / 8.0
		var p := Vector2(cos(a) * wide, sin(a) * thick).rotated(turn * s)
		out.append(Vector3(p.x, s * y, p.y))
	return out


## A cart's wheel off its axle, leaning on a stone.
func _cart_wheel() -> void:
	var lean := Vector3(0.94, 0.34, 0.0)
	var c := Vector3(0.0, 0.50, 0.0)
	bar("timber", c - lean * 0.05, c + lean * 0.05, 0.52, 0.52, 18, 0.72)
	bar("iron", c - lean * 0.07, c + lean * 0.07, 0.09, 0.09, 8)
	box("timber", Vector3(0.24, 0.10, 0.0), Vector3(0.3, 0.24, 0.4), Vector3(0, 0.3, 0), 0.6)
