extends "res://world/history/era_things.gd".Turner
## The fifth drawer of EraThings: the 1960s. An army's square tents and its
## cars, a wireless set, a bolt rifle, a wall of sacks, what a tea house in a
## mountain town has on its tables. No maker's shape or badge is copied.


# --- a tea house and a home ----------------------------------------------------------

## A valve wireless: a wooden case, cloth over the speaker, a glass dial, two
## knobs, and a wire going up for the air.
func _wireless() -> void:
	box("walnut", Vector3(0, 0.17, 0), Vector3(0.52, 0.32, 0.22), Vector3.ZERO, 1.25)
	box("ochre_cloth", Vector3(-0.09, 0.20, 0.111), Vector3(0.28, 0.20, 0.006), Vector3.ZERO, 0.85)
	for i in 4:
		box("walnut", Vector3(-0.19 + i * 0.066, 0.20, 0.116), Vector3(0.010, 0.21, 0.008))
	box("white_cloth", Vector3(0.155, 0.235, 0.112), Vector3(0.15, 0.10, 0.006), Vector3.ZERO, 1.05)
	box("red_cloth", Vector3(0.175, 0.235, 0.1165), Vector3(0.004, 0.09, 0.003))
	for s: float in [0.115, 0.195]:
		bar("iron", Vector3(s, 0.105, 0.108), Vector3(s, 0.105, 0.135), 0.022, 0.019, 12)
	bar("iron", Vector3(-0.22, 0.32, -0.08), Vector3(-0.30, 1.15, -0.14), 0.003, 0.002, 4)


## A samovar with its pot on top, a tray of small glasses.
func _tea_things() -> void:
	bar("brass", Vector3.ZERO, Vector3(0, 0.03, 0), 0.10, 0.095, 14)
	pot("brass", Vector3(0, 0.03, 0), [Vector2(0.05, 0.0), Vector2(0.06, 0.05), Vector2(0.12, 0.12), Vector2(0.13, 0.26), Vector2(0.09, 0.34), Vector2(0.07, 0.38)], 14)
	pot("white_cloth", Vector3(0, 0.41, 0), [Vector2(0.05, 0.0), Vector2(0.08, 0.05), Vector2(0.06, 0.11), Vector2(0.02, 0.13)], 12)
	bar("brass", Vector3(0, 0.14, 0.11), Vector3(0, 0.13, 0.19), 0.012, 0.010, 7)
	for s: float in [-1.0, 1.0]:
		bar("brass", Vector3(s * 0.12, 0.28, 0), Vector3(s * 0.18, 0.24, 0), 0.010, 0.010, 6)
	bar("steel", Vector3(0.36, 0.0, 0.05), Vector3(0.36, 0.012, 0.05), 0.17, 0.18, 16)
	for i in 5:
		var a := i * TAU / 5.0
		var p := Vector3(0.36 + cos(a) * 0.10, 0.012, 0.05 + sin(a) * 0.10)
		_tea_glass(p)


## Tea, dark red, and the empty rim of its glass over it.
func _tea_glass(p: Vector3) -> void:
	bar("red_cloth", p + Vector3.UP * 0.004, p + Vector3.UP * 0.058, 0.022, 0.0255, 9, 0.8)
	bar("glass", p + Vector3.UP * 0.058, p + Vector3.UP * 0.076, 0.0255, 0.027, 9)
	bar("white_cloth", p, p + Vector3.UP * 0.005, 0.038, 0.042, 12, 1.1)


## A low table and three stools with seats of straw rope.
func _tea_table() -> void:
	box("timber", Vector3(0, 0.50, 0), Vector3(0.78, 0.045, 0.62))
	for x: float in [-0.33, 0.33]:
		for z: float in [-0.25, 0.25]:
			box("timber", Vector3(x, 0.24, z), Vector3(0.05, 0.48, 0.05))
	for i in 3:
		var a := i * 2.2 + 0.5
		var c := Vector3(cos(a) * 0.85, 0, sin(a) * 0.75)
		for k in 4:
			var q := c + Vector3(-0.15 if k < 2 else 0.15, 0, -0.15 if k % 2 else 0.15)
			bar("timber", q, q + Vector3.UP * 0.36, 0.018, 0.018, 6)
		box("straw", c + Vector3.UP * 0.37, Vector3(0.36, 0.05, 0.36), Vector3(0, 0.1 * i, 0), 0.95)
	for i in 3:
		var a := i * 2.2 + 0.4
		_tea_glass(Vector3(cos(a) * 0.2, 0.523, sin(a) * 0.16))


func _tin() -> void:
	bar("steel", Vector3.ZERO, Vector3.UP * 0.115, 0.038, 0.038, 12, 0.95)
	bar("red_cloth", Vector3.UP * 0.014, Vector3.UP * 0.10, 0.0386, 0.0386, 12, 1.0)
	bar("dark", Vector3.UP * 0.114, Vector3.UP * 0.1165, 0.033, 0.033, 12)


## Two tins of lamp oil roped for a mule, a funnel.
func _oil_tins() -> void:
	for s: float in [-0.14, 0.14]:
		box("steel", Vector3(s, 0.18, 0), Vector3(0.235, 0.35, 0.235), Vector3(0, s * 0.3, 0), 0.75)
		bar("steel", Vector3(s + 0.06, 0.355, 0.06), Vector3(s + 0.06, 0.375, 0.06), 0.022, 0.022, 8)
	bar("rope", Vector3(-0.28, 0.24, 0.12), Vector3(0.28, 0.24, 0.12), 0.008, 0.008, 5)


## Loaves: flat breads in a cloth, tied.
func _bread_bundle() -> void:
	lump("white_cloth", Vector3(0, 0.15, 0), Vector3(0.30, 0.15, 0.28), 0.10, 6, 0.95)
	for i in 3:
		bar("bread", Vector3(0.02 * i, 0.27 + i * 0.012, 0.01), Vector3(0.02 * i, 0.281 + i * 0.012, 0.01), 0.19 - i * 0.02, 0.185 - i * 0.02, 16, 0.9 + 0.05 * i)
	for s: float in [-1.0, 1.0]:
		bar("white_cloth", Vector3(s * 0.05, 0.29, 0.02), Vector3(s * 0.16, 0.38, 0.05), 0.03, 0.012, 6)


## A lath bed with a man's bedding rolled on it (the tea house, the cave).
func _cot() -> void:
	for x: float in [-0.92, 0.92]:
		for z: float in [-0.36, 0.36]:
			box("timber", Vector3(x, 0.20, z), Vector3(0.06, 0.40, 0.06))
	for z: float in [-0.36, 0.36]:
		box("timber", Vector3(0, 0.36, z), Vector3(1.9, 0.06, 0.05))
	box("canvas", Vector3(0, 0.38, 0), Vector3(1.86, 0.03, 0.70), Vector3.ZERO, 0.7)
	lump("felt", Vector3(0.05, 0.44, 0), Vector3(0.80, 0.07, 0.30), 0.14, 5, 0.75)


# --- arms ----------------------------------------------------------------------------

## A bolt rifle of the wars before: the wood goes almost to the muzzle.
func _bolt_rifle() -> void:
	bar("iron", Vector3(0, 0.036, -0.28), Vector3(0, 0.036, 0.62), 0.012, 0.009, 8)
	box("walnut", Vector3(0, 0.012, 0.12), Vector3(0.040, 0.044, 0.84), Vector3.ZERO, 1.15)
	box("walnut", Vector3(0, -0.018, -0.42), Vector3(0.038, 0.054, 0.26), Vector3(0.12, 0, 0), 1.15)
	box("walnut", Vector3(0, -0.055, -0.60), Vector3(0.042, 0.115, 0.17), Vector3(0.12, 0, 0), 1.15)
	box("iron", Vector3(0, -0.055, -0.69), Vector3(0.043, 0.118, 0.012), Vector3(0.12, 0, 0))
	bar("steel", Vector3(0, 0.044, -0.30), Vector3(0, 0.044, -0.14), 0.013, 0.013, 8)
	bar("steel", Vector3(0.010, 0.044, -0.27), Vector3(0.055, 0.015, -0.27), 0.005, 0.005, 6)
	ball("steel", Vector3(0.060, 0.012, -0.27), Vector3.ONE * 0.010)
	bar("iron", Vector3(0, -0.02, -0.24), Vector3(0, -0.045, -0.20), 0.004)
	for z: float in [0.22, 0.48]:
		box("steel", Vector3(0, 0.018, z), Vector3(0.044, 0.054, 0.016))
	box("iron", Vector3(0, 0.056, 0.60), Vector3(0.005, 0.018, 0.006))
	bar("hide", Vector3(0, -0.03, -0.48), Vector3(0, -0.012, 0.22), 0.006, 0.006, 5)


func _slung_rifle() -> void:
	var m := EraThings.make("bolt_rifle")
	for s in m.mesh.get_surface_count():
		_g(EraThings.paint_of(m.mesh.surface_get_material(s))).add(m.mesh.surface_get_arrays(s), Transform3D(Basis(Vector3.BACK, -0.42) * Basis.from_euler(Vector3(-PI * 0.5, 0, 0)), Vector3(0, -0.02, -0.02)))
	m.free()
	bar("hide", Vector3(-0.17, -0.32, 0.03), Vector3(0.18, 0.24, 0.03), 0.011, 0.011, 6)


## Rifles laid across a rail against the rock.
func _rifles_leaning() -> void:
	var m := EraThings.make("bolt_rifle")
	for i in 4:
		var xf := Transform3D(Basis.from_euler(Vector3(-PI * 0.5 + 0.22, 0.05 * sin(i * 2.0), 0.04 * cos(i * 3.0))), Vector3(-0.36 + i * 0.24, 0.70, 0.10))
		for s in m.mesh.get_surface_count():
			_g(EraThings.paint_of(m.mesh.surface_get_material(s))).add(m.mesh.surface_get_arrays(s), xf)
	m.free()
	bar("timber", Vector3(-0.6, 0.92, 0.0), Vector3(0.6, 0.94, 0.0), 0.025, 0.02, 7)
	for s: float in [-0.55, 0.55]:
		bar("timber", Vector3(s, 0, -0.02), Vector3(s, 1.0, 0.0), 0.03, 0.022, 7)


## A box of cartridges, open, clips of five in grease paper.
func _cartridge_box() -> void:
	box("timber", Vector3(0, 0.12, 0), Vector3(0.52, 0.24, 0.30), Vector3.ZERO, 0.7)
	box("dark", Vector3(0, 0.235, 0), Vector3(0.46, 0.012, 0.24))
	box("timber", Vector3(0.05, 0.17, -0.26), Vector3(0.52, 0.025, 0.30), Vector3(1.0, 0.1, 0), 0.8)
	for i in 5:
		for k in 5:
			bar("brass", Vector3(-0.18 + i * 0.085 + k * 0.012, 0.245, -0.06 + 0.02 * (i % 2)), Vector3(-0.18 + i * 0.085 + k * 0.012, 0.245, 0.01 + 0.02 * (i % 2)), 0.0055, 0.0045, 6)
	for s: float in [-1.0, 1.0]:
		bar("rope", Vector3(s * 0.265, 0.17, -0.06), Vector3(s * 0.275, 0.17, 0.06), 0.012, 0.012, 6)


## An infantry mortar on its plate and two legs.
func _mortar() -> void:
	bar("iron", Vector3(0, 0.0, -0.30), Vector3(0, 0.05, -0.30), 0.24, 0.20, 14)
	bar("iron", Vector3(0, 0.05, -0.30), Vector3(0, 1.16, 0.30), 0.052, 0.050, 14)
	bar("dark", Vector3(0, 1.155, 0.297), Vector3(0, 1.162, 0.301), 0.042, 0.042, 12)
	for s: float in [-1.0, 1.0]:
		bar("iron", Vector3(s * 0.32, 0.0, 0.52), Vector3(s * 0.05, 0.80, 0.16), 0.016, 0.014, 7)
	bar("iron", Vector3(-0.22, 0.28, 0.40), Vector3(0.22, 0.28, 0.40), 0.009, 0.009, 6)


# --- an army's camp ------------------------------------------------------------------

## Filled sacks laid like bricks, two metres of them: they sag into one
## another, and the row behind shuts the gaps.
func _sack_wall() -> void:
	box("khaki_cloth", Vector3(0, 0.36, 0.0), Vector3(1.84, 0.70, 0.10), Vector3.ZERO, 0.45)
	for row in 6:
		for i in 5:
			var x := -0.92 + i * 0.46 + (0.23 if row % 2 else 0.0)
			if x > 1.0:
				continue
			lump("khaki_cloth", Vector3(x, 0.075 + row * 0.142, 0.03 * sin(i * 3.0 + row)), Vector3(0.275, 0.105, 0.20), 0.10, row * 5 + i, 0.92 + 0.12 * sin(i * 2.0 + row * 1.7), 13)


## A square tent with a ridge, its walls a metre high, one flap tied back.
func _army_tent() -> void:
	const W := 2.1
	const L := 2.7
	const LOW := 1.05
	const TOP := 2.55
	for s: float in [-1.0, 1.0]:
		_cloth(Vector3(s * W, 0, -L), Vector3(s * W, 0, L), Vector3(s * W, LOW, L), Vector3(s * W, LOW, -L), 0.80, Vector3(s, 0, 0))
		# the roof in three strips, sagging between the poles
		for k in 3:
			var a := k / 3.0
			var b := (k + 1) / 3.0
			var sag := func(t: float) -> float: return lerpf(TOP, LOW, t) - 0.14 * sin(t * PI)
			_cloth(Vector3(s * W * 1.08 * a, sag.call(a), -L), Vector3(s * W * 1.08 * a, sag.call(a), L), Vector3(s * W * 1.08 * b, sag.call(b), L), Vector3(s * W * 1.08 * b, sag.call(b), -L), 0.98 - 0.07 * k, Vector3(s * 0.6, 1, 0))
		_cloth(Vector3(0, 0, -L), Vector3(s * W, 0, -L), Vector3(s * W, LOW, -L), Vector3(0, TOP, -L), 0.75, Vector3(0, 0, -1))
		_cloth(Vector3(s * 0.62, 0, L), Vector3(s * W, 0, L), Vector3(s * W, LOW, L), Vector3(s * 0.12, TOP - 0.08, L), 0.84, Vector3(0, 0, 1))
		for z: float in [-L, 0.0, L]:
			bar("rope", Vector3(s * W, LOW, z), Vector3(s * (W + 1.25), 0.0, z * 1.05), 0.008, 0.008, 4)
			bar("timber", Vector3(s * (W + 1.25), -0.05, z * 1.05), Vector3(s * (W + 1.30), 0.16, z * 1.05), 0.018, 0.018, 5)
	for z: float in [-L, L]:
		bar("timber", Vector3(0, 0, z), Vector3(0, TOP + 0.12, z), 0.035, 0.03, 7)
	box("dark", Vector3(0, 0.02, 0), Vector3(W * 1.9, 0.02, L * 1.9), Vector3.ZERO, 1.6)
	for s: float in [-1.0, 1.0]:
		box("felt", Vector3(s * 1.2, 0.26, -0.6), Vector3(0.75, 0.10, 1.9), Vector3.ZERO, 0.6)


## Canvas of four corners, seen from both sides, `out` its outside.
func _cloth(a: Vector3, b: Vector3, c: Vector3, d: Vector3, shade: float, out: Vector3) -> void:
	var n := (d - a).cross(b - a).normalized()
	if n.dot(out) < 0.0:
		n = -n
	var v := PackedVector3Array()
	var ns := PackedVector3Array()
	var cols := PackedColorArray()
	var uv := PackedVector2Array()
	for s: float in [1.0, -1.0]:
		var k := shade * (1.0 if s > 0.0 else 0.6)
		uv.append_array([Vector2.ZERO, Vector2(a.distance_to(b), 0), Vector2(a.distance_to(b), b.distance_to(c)), Vector2(0, b.distance_to(c))])
		for p: Vector3 in [a, b, c, d]:
			v.append(p)
			ns.append(n * s)
			cols.append(Color(k, k, k))
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = ns
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_COLOR] = cols
	arr[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 0, 2, 3, 4, 6, 5, 4, 7, 6]) if (b - a).cross(c - a).dot(n) < 0.0 else PackedInt32Array([0, 2, 1, 0, 3, 2, 4, 5, 6, 4, 6, 7])
	_g("khaki_cloth").add(arr, Transform3D.IDENTITY)


## A field telephone in its case and a drum of wire.
func _field_phone() -> void:
	box("hide", Vector3(0, 0.11, 0), Vector3(0.26, 0.22, 0.14), Vector3.ZERO, 0.8)
	bar("dark", Vector3(-0.10, 0.25, 0), Vector3(0.10, 0.25, 0), 0.016, 0.016, 8)
	for s: float in [-0.10, 0.10]:
		bar("dark", Vector3(s, 0.25, 0), Vector3(s, 0.21, 0), 0.028, 0.032, 10)
	bar("iron", Vector3(0.13, 0.12, 0), Vector3(0.18, 0.12, 0), 0.006, 0.006, 6)
	bar("iron", Vector3(0.34, 0.14, -0.09), Vector3(0.34, 0.14, 0.09), 0.10, 0.10, 14)
	for s: float in [-0.10, 0.10]:
		bar("iron", Vector3(0.34, 0.14, s), Vector3(0.34, 0.14, s * 1.1), 0.14, 0.14, 16)


## A folding table with a map held down by stones and a lamp.
func _map_table() -> void:
	box("timber", Vector3(0, 0.74, 0), Vector3(1.3, 0.035, 0.8))
	for x: float in [-0.5, 0.5]:
		bar("timber", Vector3(x, 0, -0.34), Vector3(x, 0.73, 0.34), 0.02, 0.02, 6)
		bar("timber", Vector3(x, 0, 0.34), Vector3(x, 0.73, -0.34), 0.02, 0.02, 6)
	box("parchment", Vector3(0.02, 0.760, 0.0), Vector3(0.92, 0.004, 0.62), Vector3(0, 0.05, 0))
	for l: Array in [[-0.2, -0.1, 0.5, 0.3], [0.1, 0.05, 0.6, -0.4], [0.2, 0.18, 0.4, 0.1], [-0.15, 0.15, 0.3, 0.8]]:
		box("ochre_cloth", Vector3(l[0], 0.7632, l[1]), Vector3(l[2], 0.0012, 0.006), Vector3(0, l[3], 0), 0.8)
	box("blue_cloth", Vector3(0.05, 0.7634, -0.05), Vector3(0.7, 0.0012, 0.008), Vector3(0, 0.15, 0))
	for p: Vector3 in [Vector3(-0.42, 0.78, -0.28), Vector3(0.45, 0.78, 0.29)]:
		ball("pale_stone", p, Vector3(0.05, 0.03, 0.04))


# --- cars ------------------------------------------------------------------------------

func _wheel(at: Vector3, r: float, wide: float) -> void:
	bar("rubber", at - Vector3(wide * 0.5, 0, 0), at + Vector3(wide * 0.5, 0, 0), r, r, 22, 1.8)
	bar("rubber", at - Vector3(wide * 0.56, 0, 0), at + Vector3(wide * 0.56, 0, 0), r * 0.90, r * 0.90, 22, 1.4)
	bar("khaki", at - Vector3(wide * 0.58, 0, 0), at + Vector3(wide * 0.58, 0, 0), r * 0.56, r * 0.56, 16, 0.85)
	bar("iron", at - Vector3(wide * 0.62, 0, 0), at + Vector3(wide * 0.62, 0, 0), r * 0.18, r * 0.18, 10)
	for k in 5:
		var a := TAU * k / 5.0
		for s: float in [-1.0, 1.0]:
			var nut := at + Vector3(s * wide * 0.58, sin(a) * r * 0.33, cos(a) * r * 0.33)
			bar("iron", nut, nut + Vector3(s * 0.018, 0, 0), 0.019, 0.015, 6)


## An open army car: flat sides, a folded windscreen frame, four seats. +z is forward.
func _army_car() -> void:
	for s: float in [-1.0, 1.0]:
		for z: float in [-1.05, 1.12]:
			_wheel(Vector3(s * 0.68, 0.38, z), 0.38, 0.19)
			# the mudguard: a flat plate and its lip
			box("khaki", Vector3(s * 0.70, 0.82, z), Vector3(0.30, 0.025, 0.92))
			box("khaki", Vector3(s * 0.70, 0.75, z + 0.47), Vector3(0.30, 0.16, 0.025), Vector3(0.35, 0, 0))
			box("khaki", Vector3(s * 0.70, 0.75, z - 0.47), Vector3(0.30, 0.16, 0.025), Vector3(-0.35, 0, 0))
		box("khaki", Vector3(s * 0.64, 0.72, -0.62), Vector3(0.035, 0.46, 1.72), Vector3.ZERO, 0.95)
		box("khaki", Vector3(s * 0.64, 0.60, 0.22), Vector3(0.035, 0.22, 0.62))
		box("dark", Vector3(s * 0.66, 0.44, 0.03), Vector3(0.22, 0.03, 1.1), Vector3.ZERO, 2.0)
		bar("glass", Vector3(s * 0.40, 0.84, 1.66), Vector3(s * 0.40, 0.84, 1.69), 0.085, 0.085, 14)
		bar("khaki", Vector3(s * 0.40, 0.84, 1.58), Vector3(s * 0.40, 0.84, 1.675), 0.085, 0.097, 14)
		bar("iron", Vector3(s * 0.60, 0.98, 0.52), Vector3(s * 0.60, 1.46, 0.40), 0.014, 0.014, 6)
	box("khaki", Vector3(0, 0.50, -0.28), Vector3(1.26, 0.05, 2.5), Vector3.ZERO, 0.7)
	box("khaki", Vector3(0, 0.83, 1.05), Vector3(0.92, 0.30, 1.05))
	box("khaki", Vector3(0, 0.985, 1.05), Vector3(0.80, 0.03, 1.0), Vector3.ZERO, 1.05)
	box("dark", Vector3(0, 0.80, 1.582), Vector3(0.56, 0.24, 0.02))
	for i in 4:                                        # a guard of flat bars, across
		box("khaki", Vector3(0, 0.71 + i * 0.06, 1.595), Vector3(0.58, 0.022, 0.02))
	box("khaki", Vector3(0, 0.80, 0.50), Vector3(1.28, 0.36, 0.05))
	box("khaki", Vector3(0, 0.72, -1.47), Vector3(1.28, 0.46, 0.035), Vector3.ZERO, 0.95)
	box("iron", Vector3(0, 0.48, 1.80), Vector3(1.35, 0.11, 0.05), Vector3.ZERO, 0.9)
	box("glass", Vector3(0, 1.22, 0.46), Vector3(1.14, 0.42, 0.010), Vector3(-0.24, 0, 0))
	for y: float in [1.00, 1.45]:
		bar("iron", Vector3(-0.60, y, 0.515 - (y - 1.0) * 0.25), Vector3(0.60, y, 0.515 - (y - 1.0) * 0.25), 0.014, 0.014, 6)
	for s: float in [-0.32, 0.32]:
		box("hide", Vector3(s, 0.72, -0.12), Vector3(0.44, 0.12, 0.44), Vector3.ZERO, 0.8)
		box("hide", Vector3(s, 0.96, -0.36), Vector3(0.44, 0.44, 0.09), Vector3(-0.16, 0, 0), 0.8)
	box("hide", Vector3(0, 0.72, -1.05), Vector3(1.1, 0.12, 0.44), Vector3.ZERO, 0.75)
	bar("dark", Vector3(-0.32, 0.98, 0.22), Vector3(-0.32, 1.0, 0.20), 0.18, 0.18, 18, 1.6)
	bar("iron", Vector3(-0.32, 0.80, 0.44), Vector3(-0.32, 0.99, 0.22), 0.015, 0.015, 6)
	bar("dark", Vector3(0, 0.80, -1.50), Vector3(0, 0.80, -1.68), 0.36, 0.36, 22, 1.8)


## The same car with a white cloth on a stick tied to its windscreen.
func _army_car_flag() -> void:
	_army_car()
	bar("timber", Vector3(0.58, 0.95, 0.52), Vector3(0.62, 2.75, 0.40), 0.018, 0.013, 6)
	_white(Vector3(0.62, 2.68, 0.40), 1.15, 0.80)


func _white(at: Vector3, long: float, high: float) -> void:
	const N := 8
	for i in N:
		var a := float(i) / N
		var b := float(i + 1) / N
		var bow := func(t: float) -> Vector3: return Vector3(0.10 * sin(t * 7.0) * t, -0.10 * t * t, -t * long)
		var pa: Vector3 = at + bow.call(a)
		var pb: Vector3 = at + bow.call(b)
		var v := PackedVector3Array()
		var n := PackedVector3Array()
		var c := PackedColorArray()
		var side := (pb - pa).normalized().cross(Vector3.UP).normalized()
		for s: float in [1.0, -1.0]:
			for p: Vector3 in [pa, pb, pb + Vector3.DOWN * high, pa + Vector3.DOWN * high]:
				v.append(p)
				n.append((side * s + Vector3.UP * 0.3).normalized())
				var k := 1.18 + 0.12 * side.x * s
				c.append(Color(k, k, k))
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = v
		arr[Mesh.ARRAY_NORMAL] = n
		arr[Mesh.ARRAY_TEX_UV] = PackedVector2Array([Vector2(a, 0), Vector2(b, 0), Vector2(b, 1), Vector2(a, 1), Vector2(a, 0), Vector2(b, 0), Vector2(b, 1), Vector2(a, 1)])
		arr[Mesh.ARRAY_COLOR] = c
		arr[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 0, 2, 3, 4, 6, 5, 4, 7, 6])
		_g("white_cloth").add(arr, Transform3D.IDENTITY)


## A lorry with a canvas tilt over its bed. +z is forward.
func _army_lorry() -> void:
	for z: float in [-2.35, -1.25, 1.75]:
		for s: float in [-1.0, 1.0]:
			_wheel(Vector3(s * 0.90, 0.50, z), 0.50, 0.26)
	box("iron", Vector3(0, 0.74, -0.4), Vector3(0.80, 0.16, 5.6), Vector3.ZERO, 0.7)
	# the cab
	box("khaki", Vector3(0, 1.22, 0.72), Vector3(1.96, 0.78, 1.25))
	box("khaki", Vector3(0, 2.18, 0.60), Vector3(1.90, 0.06, 1.15))
	for s: float in [-1.0, 1.0]:
		for z: float in [0.08, 1.20]:
			box("khaki", Vector3(s * 0.92, 1.88, z), Vector3(0.07, 0.62, 0.07))
		box("glass", Vector3(s * 0.94, 1.86, 0.64), Vector3(0.012, 0.50, 1.02))
		box("khaki", Vector3(s * 0.93, 1.04, 1.86), Vector3(0.36, 0.05, 1.30))
		box("khaki", Vector3(s * 0.93, 0.92, 2.50), Vector3(0.36, 0.24, 0.05), Vector3(0.3, 0, 0))
		bar("khaki", Vector3(s * 0.66, 1.20, 2.30), Vector3(s * 0.66, 1.20, 2.44), 0.11, 0.13, 14)
		bar("glass", Vector3(s * 0.66, 1.20, 2.44), Vector3(s * 0.66, 1.20, 2.46), 0.12, 0.12, 14)
		box("dark", Vector3(s * 0.98, 0.72, 0.72), Vector3(0.24, 0.05, 1.0), Vector3.ZERO, 1.8)
	box("glass", Vector3(0, 1.88, 1.22), Vector3(1.76, 0.50, 0.012), Vector3(-0.05, 0, 0))
	box("khaki", Vector3(0, 1.88, 1.235), Vector3(0.05, 0.54, 0.03))
	box("khaki", Vector3(0, 1.88, 0.06), Vector3(1.86, 0.62, 0.05), Vector3.ZERO, 0.9)
	box("khaki", Vector3(0, 1.26, 1.82), Vector3(1.10, 0.62, 1.10))
	box("khaki", Vector3(0, 1.59, 1.80), Vector3(0.90, 0.06, 1.05), Vector3.ZERO, 1.05)
	box("dark", Vector3(0, 1.22, 2.38), Vector3(0.80, 0.52, 0.02))
	for i in 9:
		box("khaki", Vector3(-0.36 + i * 0.09, 1.22, 2.395), Vector3(0.028, 0.54, 0.02))
	box("iron", Vector3(0, 0.72, 2.66), Vector3(2.05, 0.20, 0.07), Vector3.ZERO, 0.9)
	# the bed and its cloth
	box("timber", Vector3(0, 1.06, -1.75), Vector3(2.10, 0.09, 3.6), Vector3.ZERO, 0.7)
	for s: float in [-1.0, 1.0]:
		box("khaki", Vector3(s * 1.05, 1.36, -1.75), Vector3(0.05, 0.56, 3.6), Vector3.ZERO, 0.95)
		for i in 5:
			box("khaki", Vector3(s * 1.08, 1.36, -3.4 + i * 0.83), Vector3(0.05, 0.60, 0.06), Vector3.ZERO, 0.85)
	box("khaki", Vector3(0, 1.36, -3.55), Vector3(2.10, 0.56, 0.05), Vector3.ZERO, 0.95)
	const N := 8
	for i in N:
		var a := PI * i / N
		var b := PI * (i + 1) / N
		var arch := func(t: float) -> Vector2: return Vector2(cos(t) * 1.06, 1.62 + pow(sin(t), 0.55) * 1.0)
		var p: Vector2 = arch.call(a)
		var q: Vector2 = arch.call(b)
		_cloth(Vector3(p.x, p.y, -3.56), Vector3(p.x, p.y, 0.02), Vector3(q.x, q.y, 0.02), Vector3(q.x, q.y, -3.56), 0.82 + 0.10 * sin(a * 3.0), Vector3(p.x + q.x, p.y + q.y - 3.0, 0))
	_cloth(Vector3(-1.05, 1.62, 0.0), Vector3(1.05, 1.62, 0.0), Vector3(0.8, 2.5, 0.0), Vector3(-0.8, 2.5, 0.0), 0.7, Vector3(0, 0, 1))
