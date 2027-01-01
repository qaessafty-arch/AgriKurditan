extends "res://world/history/era_thirties.gd"
## The seventh drawer of EraThings: 1187. Camels under their loads and lying
## down, long shields and straight swords, the crossbow, lances in a rack,
## bundles of arrows and skins of water. After pictures in manuscripts and
## finds of the time; what each is copied from stands in docs/HISTORY.md.


## One camel is a few skins drawn over rings: body with its hump, neck, head,
## legs. `down`: lying on its folded legs, as they wait to be loaded.
func _beast(down: bool) -> void:
	var up := -0.98 if down else 0.0
	var body: Array = []
	# along the back from rump to breast: [z, middle height, half wide, half high]
	for r: Array in [[-0.86, 1.46, 0.05, 0.06], [-0.82, 1.45, 0.17, 0.20], [-0.66, 1.46, 0.27, 0.31], [-0.40, 1.47, 0.32, 0.36], [-0.10, 1.47, 0.36, 0.39], [0.20, 1.46, 0.36, 0.40], [0.46, 1.44, 0.31, 0.37], [0.66, 1.40, 0.24, 0.31], [0.80, 1.36, 0.15, 0.20], [0.86, 1.34, 0.05, 0.07]]:
		body.append(_round(Vector3(0, float(r[1]) + up, r[0]), r[2], r[3], 0.12, 14))
	skin("camel", body)
	var hump: Array = []
	for r: Array in [[0.0, 0.25, 0.40], [0.14, 0.22, 0.33], [0.26, 0.15, 0.22], [0.34, 0.07, 0.10], [0.36, 0.01, 0.02]]:
		var ring := PackedVector3Array()
		for i in 12:
			var a := TAU * i / 12
			ring.append(Vector3(cos(a) * float(r[1]), 1.72 + float(r[0]) + up, -0.06 + sin(a) * float(r[2])))
		hump.append(ring)
	skin("camel", hump, 0.94)
	# the neck goes down before it goes up
	var neck: Array = []
	for r: Array in [[0.70, 1.42, 0.16, 0.20, 0.2], [0.94, 1.28, 0.13, 0.17, 0.5], [1.16, 1.30, 0.115, 0.15, 1.0], [1.32, 1.50, 0.10, 0.13, 1.35], [1.40, 1.78, 0.088, 0.115, 1.5], [1.44, 2.02, 0.080, 0.10, 1.5]]:
		neck.append(_tilted(Vector3(0, float(r[1]) + up, r[0]), r[2], r[3], r[4]))
	skin("camel", neck)
	var head: Array = []
	for r: Array in [[1.36, 2.08, 0.05, 0.06], [1.42, 2.10, 0.092, 0.105], [1.54, 2.09, 0.088, 0.098], [1.68, 2.04, 0.066, 0.074], [1.80, 2.00, 0.058, 0.064], [1.87, 1.975, 0.045, 0.046], [1.89, 1.97, 0.01, 0.01]]:
		head.append(_round(Vector3(0, float(r[1]) + up, r[0]), r[2], r[3], 0.1, 12))
	skin("camel", head)
	for s: float in [-1.0, 1.0]:
		ball("camel", Vector3(s * 0.085, 2.19 + up, 1.40), Vector3(0.022, 0.05, 0.030), 0.8)
		ball("dark", Vector3(s * 0.082, 2.125 + up, 1.53), Vector3(0.014, 0.016, 0.020))
		for z: float in [0.52, -0.56]:
			var x := s * 0.19
			if down:
				bar("camel", Vector3(x * 1.3, 0.42, z), Vector3(x * 1.5, 0.12, z + 0.34), 0.12, 0.075, 9, 0.9)
				bar("camel", Vector3(x * 1.5, 0.10, z + 0.34), Vector3(x * 1.55, 0.07, z - 0.22), 0.070, 0.055, 9, 0.86)
				ball("camel", Vector3(x * 1.55, 0.05, z - 0.30), Vector3(0.10, 0.05, 0.12), 0.8)
				continue
			var knee := Vector3(x, 0.74, z + (0.05 if z > 0.0 else 0.10))
			bar("camel", Vector3(x, 1.36, z), knee, 0.135 if z < 0.0 else 0.115, 0.066, 10)
			ball("camel", knee, Vector3(0.072, 0.085, 0.075), 0.9)
			bar("camel", knee, Vector3(x, 0.08, z - (0.02 if z > 0.0 else 0.06)), 0.056, 0.046, 10, 0.92)
			ball("camel", Vector3(x, 0.055, z + 0.02), Vector3(0.105, 0.055, 0.135), 0.82)
	bar("camel", Vector3(0, 1.50 + up, -0.84), Vector3(0, 1.04 + up, -0.98), 0.030, 0.014, 7, 0.85)
	ball("goathair", Vector3(0, 1.00 + up, -0.985), Vector3(0.028, 0.08, 0.028), 0.8)
	bar("rope", Vector3(0, 2.02 + up, 1.72), Vector3(0.10, 1.30 + up, 1.30), 0.008, 0.008, 5)


## A ring of the neck, tilted with the way it goes.
static func _tilted(at: Vector3, wide: float, high: float, tilt: float, sides := 12) -> PackedVector3Array:
	var out := PackedVector3Array()
	for i in sides:
		var a := TAU * i / sides
		var p := Vector3(cos(a) * wide, sin(a) * high, 0.0).rotated(Vector3.RIGHT, -tilt + PI * 0.25)
		out.append(at + p)
	return out


func _saddle_and_skins(up: float) -> void:
	box("red_cloth", Vector3(0, 1.86 + up, -0.06), Vector3(0.66, 0.05, 1.02), Vector3.ZERO, 1.1)
	for s: float in [-1.0, 1.0]:
		box("red_cloth", Vector3(s * 0.36, 1.62 + up, -0.06), Vector3(0.04, 0.5, 1.0), Vector3(0, 0, s * 0.12), 0.95)
		for z: float in [-0.44, 0.34]:
			bar("timber", Vector3(s * 0.42, 1.50 + up, z), Vector3(-s * 0.10, 2.26 + up, z), 0.026, 0.022, 7)
		lump("goatskin", Vector3(s * 0.56, 1.50 + up, -0.22), Vector3(0.22, 0.30, 0.36), 0.10, 5, 1.1)
		lump("goatskin", Vector3(s * 0.55, 1.46 + up, 0.34), Vector3(0.20, 0.27, 0.30), 0.12, 11, 1.0)
		bar("rope", Vector3(s * 0.60, 1.80 + up, -0.50), Vector3(s * 0.60, 1.74 + up, 0.54), 0.012, 0.012, 5)


func _camel() -> void:
	_beast(false)
	_saddle_and_skins(0.0)


func _camel_bare() -> void:
	_beast(false)


func _camel_lying() -> void:
	_beast(true)


func _camel_lying_laden() -> void:
	_beast(true)
	_saddle_and_skins(-0.98)


## Skins of water set down together, one open and hanging from three poles.
func _water_skins() -> void:
	for i in 5:
		var a := i * 1.26
		lump("goatskin", Vector3(cos(a) * 0.48, 0.17, sin(a) * 0.42), Vector3(0.24, 0.17, 0.38), 0.12, i * 7, 1.0 + 0.1 * sin(i * 2.0))
	for i in 3:
		var a := i * TAU / 3.0
		bar("timber", Vector3(1.3 + cos(a) * 0.55, 0, sin(a) * 0.55), Vector3(1.3, 1.45, 0), 0.022, 0.018, 7)
	lump("goatskin", Vector3(1.3, 0.86, 0), Vector3(0.17, 0.42, 0.17), 0.10, 3, 1.1)
	bar("rope", Vector3(1.3, 1.24, 0), Vector3(1.3, 1.44, 0), 0.012, 0.012, 5)


## Arrows by the thousand came up with the camels: sheaves tied and stacked.
func _arrow_sheaves() -> void:
	for i in 6:
		var at := Vector3((i % 3) * 0.24 - 0.24, 0.10 + (i / 3) * 0.17, 0.03 * sin(i * 2.0))
		for k in 9:
			var b := k * 2.4
			var r := 0.075 * sqrt((k + 0.5) / 9.0)
			var o := at + Vector3(cos(b) * r, sin(b) * r, 0)
			bar("straw", o + Vector3(0, 0, -0.40), o + Vector3(0, 0, 0.40), 0.007, 0.007, 4, 0.9)
			box("white_cloth", o + Vector3(0, 0, -0.34), Vector3(0.024, 0.024, 0.11), Vector3(0, 0, b), 0.9)
		for z: float in [-0.15, 0.2]:
			bar("rope", at + Vector3(0, 0, z), at + Vector3(0, 0, z + 0.03), 0.088, 0.088, 9)


# --- arms --------------------------------------------------------------------------------

## The long shield of the Frankish foot: rounded above, pointed below, bent
## about the arm. Lies face up as the round one does, its point toward -z.
func _long_shield() -> void:
	var rows: Array = []
	for j in 9:
		var t := j / 8.0
		var z := lerpf(0.42, -0.66, t)
		var w := 0.25 * (sqrt(maxf(0.02, 1.0 - pow(1.0 - t * 3.2, 2.0))) if t < 0.3125 else pow(1.0 - (t - 0.3125) / 0.6875, 0.72) + 0.02)
		rows.append([z, w])
	for face in 2:
		_plate("ochre_cloth" if face == 0 else "timber", rows, 0.10 - 0.016 * face, face == 1)
	ball("iron", Vector3(0, 0.115, 0.12), Vector3(0.055, 0.035, 0.055))
	box("red_cloth", Vector3(0, 0.103, -0.06), Vector3(0.05, 0.008, 0.90), Vector3.ZERO, 1.2)


func _plate(key: String, rows: Array, high: float, under: bool) -> void:
	const ACROSS := 6
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var uv := PackedVector2Array()
	var idx := PackedInt32Array()
	for r: Array in rows:
		for i in ACROSS + 1:
			var s := (i / float(ACROSS) - 0.5) * 2.0
			v.append(Vector3(s * float(r[1]), high * (1.0 - s * s * 0.75 * float(r[1]) / 0.25), r[0]))
			n.append(Vector3(s * 0.7, 1.0, 0.0).normalized() * (-1.0 if under else 1.0))
			uv.append(Vector2(s, r[0]))
	for j in rows.size() - 1:
		for i in ACROSS:
			var a := j * (ACROSS + 1) + i
			var b := a + ACROSS + 1
			idx.append_array([a, b, a + 1, a + 1, b, b + 1] if under else [a, a + 1, b, a + 1, b + 1, b])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_COLOR] = EraMason._tinted(v.size(), Color(0.7, 0.7, 0.7) if under else Color.WHITE)
	arr[Mesh.ARRAY_INDEX] = idx
	_g(key).add(arr, Transform3D.IDENTITY)


## Straight, two-edged, a plain bar for a guard and a round pommel; along z.
func _straight_sword() -> void:
	box("steel", Vector3(0, 0, 0.36), Vector3(0.007, 0.046, 0.70))
	box("steel", Vector3(0, 0, 0.76), Vector3(0.006, 0.030, 0.12))
	box("iron", Vector3(0, 0, 0.36), Vector3(0.009, 0.012, 0.56), Vector3.ZERO, 0.7)
	box("iron", Vector3(0, 0, 0.0), Vector3(0.018, 0.19, 0.020))
	bar("hide", Vector3(0, 0, -0.01), Vector3(0, 0, -0.11), 0.014)
	ball("iron", Vector3(0, 0, -0.13), Vector3(0.012, 0.028, 0.028))


## A bow on a stock, held like a gun: a stirrup to put the foot in, a nut of
## horn, a long lever under it. Along z, the bow at +z.
func _crossbow() -> void:
	box("timber", Vector3(0, 0.0, 0.02), Vector3(0.042, 0.050, 0.86), Vector3.ZERO, 0.8)
	box("timber", Vector3(0, -0.02, -0.52), Vector3(0.038, 0.060, 0.26), Vector3(0.08, 0, 0), 0.75)
	for s: float in [-1.0, 1.0]:
		bar("walnut", Vector3(0, 0.01, 0.42), Vector3(s * 0.22, 0.01, 0.40), 0.020, 0.016, 7)
		bar("walnut", Vector3(s * 0.22, 0.01, 0.40), Vector3(s * 0.40, 0.01, 0.30), 0.016, 0.009, 7)
		bar("rope", Vector3(s * 0.40, 0.022, 0.30), Vector3(0, 0.032, 0.02), 0.004, 0.004, 4)
	bar("iron", Vector3(-0.05, 0.0, 0.46), Vector3(-0.05, 0.0, 0.56), 0.007, 0.007, 5)
	bar("iron", Vector3(0.05, 0.0, 0.46), Vector3(0.05, 0.0, 0.56), 0.007, 0.007, 5)
	bar("iron", Vector3(-0.05, 0.0, 0.56), Vector3(0.05, 0.0, 0.56), 0.007, 0.007, 5)
	bar("iron", Vector3(0, -0.02, -0.06), Vector3(0, -0.10, -0.34), 0.006, 0.006, 5)


## A mace with flanges, for iron hats.
func _mace() -> void:
	bar("timber", Vector3(0, 0, -0.14), Vector3(0, 0, 0.46), 0.014, 0.014, 8)
	for i in 6:
		var a := i * TAU / 6.0
		box("steel", Vector3(cos(a) * 0.038, sin(a) * 0.038, 0.52), Vector3(0.050, 0.008, 0.11), Vector3(0, 0, a))
	bar("steel", Vector3(0, 0, 0.46), Vector3(0, 0, 0.59), 0.020, 0.014, 8)


## Lances stood together against a rail.
func _lance_rack() -> void:
	for s: float in [-0.9, 0.9]:
		bar("timber", Vector3(s, 0, 0), Vector3(s, 1.3, 0), 0.035, 0.03, 7)
	bar("timber", Vector3(-1.0, 1.22, 0), Vector3(1.0, 1.22, 0), 0.03, 0.03, 7)
	for i in 8:
		var x := -0.75 + i * 0.21
		bar("timber", Vector3(x, 0, 0.45), Vector3(x + 0.03 * sin(i * 2.0), 3.0, -0.62), 0.016, 0.012, 7, 0.9 + 0.1 * sin(i))
		bar("steel", Vector3(x + 0.03 * sin(i * 2.0), 3.0, -0.62), Vector3(x + 0.03 * sin(i * 2.0), 3.24, -0.706), 0.024, 0.002, 4)


## A yellow flag, the colour that is written of.
func _yellow_banner() -> void:
	bar("timber", Vector3.ZERO, Vector3(0, 4.2, 0), 0.03, 0.022, 7)
	ball("brass", Vector3(0, 4.25, 0), Vector3(0.05, 0.08, 0.05))
	for k in 2:
		var side := 1.0 if k == 0 else -1.0
		var rows := 7
		var v := PackedVector3Array()
		var n := PackedVector3Array()
		var uv := PackedVector2Array()
		var c := PackedColorArray()
		var idx := PackedInt32Array()
		for j in rows:
			for i in 9:
				var u := i / 8.0
				var t := j / float(rows - 1)
				v.append(Vector3(0.02 + u * 1.5 * (1.0 - 0.2 * t), 4.1 - t * 1.05 - 0.16 * u * u, 0.10 * sin(u * 7.0 + t * 2.0) * u))
				n.append(Vector3(-0.3 * cos(u * 7.0 + t * 2.0), 0.0, 1.0).normalized() * side)
				uv.append(Vector2(u, t))
				var s := 0.9 + 0.1 * cos(u * 7.0 + t * 2.0)
				c.append(Color(s, s, s))
		for j in rows - 1:
			for i in 8:
				var a := j * 9 + i
				idx.append_array([a, a + 1, a + 9, a + 1, a + 10, a + 9] if k == 1 else [a, a + 9, a + 1, a + 1, a + 9, a + 10])
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = v
		arr[Mesh.ARRAY_NORMAL] = n
		arr[Mesh.ARRAY_TEX_UV] = uv
		arr[Mesh.ARRAY_COLOR] = c
		arr[Mesh.ARRAY_INDEX] = idx
		_g("yellow_cloth").add(arr, Transform3D.IDENTITY)


## A tent of one pole and a round roof, plain linen with a coloured edge.
func _linen_tent() -> void:
	const R := 2.5
	const N := 18
	for i in N:
		if i in [4, 5]:                       # the door, toward +z
			continue
		var a := TAU * (i + 0.5) / N
		box("white_cloth", Vector3(cos(a) * R, 0.85, sin(a) * R), Vector3(0.03, 1.7, TAU * R / N + 0.03), Vector3(0, -a, 0), 0.88 + 0.12 * absf(sin(i * 1.9)))
	bar("white_cloth", Vector3(0, 1.68, 0), Vector3(0, 2.6, 0), R + 0.22, 0.9, N, 0.95)
	bar("white_cloth", Vector3(0, 2.6, 0), Vector3(0, 3.25, 0), 0.9, 0.06, N, 1.0)
	bar("blue_cloth", Vector3(0, 1.54, 0), Vector3(0, 1.70, 0), R + 0.24, R + 0.22, N, 1.1)
	bar("timber", Vector3.ZERO, Vector3(0, 3.5, 0), 0.045, 0.035, 7)
	for i in 8:
		var a := TAU * (i + 0.25) / 8.0
		bar("rope", Vector3(cos(a) * (R + 0.2), 1.62, sin(a) * (R + 0.2)), Vector3(cos(a) * (R + 1.5), 0, sin(a) * (R + 1.5)), 0.010, 0.010, 4)


## The king's: red, and the last to stand.
func _red_tent() -> void:
	const R := 3.3
	const N := 20
	for i in N:
		if i in [4, 5]:
			continue
		var a := TAU * (i + 0.5) / N
		box("red_cloth", Vector3(cos(a) * R, 1.05, sin(a) * R), Vector3(0.03, 2.1, TAU * R / N + 0.03), Vector3(0, -a, 0), 1.15 + 0.15 * sin(i * 1.9))
	bar("red_cloth", Vector3(0, 2.05, 0), Vector3(0, 4.1, 0), R + 0.25, 0.08, N, 1.35)
	bar("ochre_cloth", Vector3(0, 1.88, 0), Vector3(0, 2.08, 0), R + 0.27, R + 0.25, N)
	bar("timber", Vector3.ZERO, Vector3(0, 4.5, 0), 0.055, 0.04, 7)
	ball("brass", Vector3(0, 4.55, 0), Vector3(0.10, 0.14, 0.10))
	for i in 10:
		var a := TAU * (i + 0.25) / 10.0
		bar("rope", Vector3(cos(a) * (R + 0.2), 1.95, sin(a) * (R + 0.2)), Vector3(cos(a) * (R + 1.9), 0, sin(a) * (R + 1.9)), 0.012, 0.012, 4)


# --- seen from afar only -------------------------------------------------------------------

## Three men of a rank who are never nearer than a hundred metres.
func _far_foot() -> void:
	for i in 3:
		var x := (i - 1) * 0.95 + 0.1 * sin(i * 2.0)
		var z := 0.25 * sin(i * 3.1)
		var cloth: String = ["ochre_cloth", "white_cloth", "timber"][i]
		bar(cloth, Vector3(x, 0.45, z), Vector3(x, 1.42, z), 0.25, 0.20, 6, 0.8)
		bar("dark", Vector3(x, 0, z), Vector3(x, 0.5, z), 0.14, 0.17, 6, 1.6)
		ball("iron", Vector3(x, 1.62, z), Vector3(0.12, 0.15, 0.12), 1.1)
		box("ochre_cloth" if i % 2 else "red_cloth", Vector3(x + 0.1, 1.0, z + 0.26), Vector3(0.44, 0.9, 0.04))
		bar("timber", Vector3(x - 0.25, 0, z), Vector3(x - 0.25, 2.5, z), 0.02, 0.015, 4)


## And two in the saddle.
func _far_horse() -> void:
	for i in 2:
		var x := (i - 0.5) * 1.5
		var z := 0.6 * sin(i * 2.4)
		var coat := "hide" if i else "dark_clay"
		ball(coat, Vector3(x, 1.12, z), Vector3(0.28, 0.33, 0.80))
		bar(coat, Vector3(x, 1.25, z + 0.62), Vector3(x, 1.80, z + 0.98), 0.17, 0.10, 6)
		ball(coat, Vector3(x, 1.78, z + 1.14), Vector3(0.09, 0.11, 0.26))
		for q: Vector2 in [Vector2(-0.16, 0.5), Vector2(0.16, 0.56), Vector2(-0.16, -0.5), Vector2(0.16, -0.58)]:
			bar(coat, Vector3(x + q.x, 1.0, z + q.y), Vector3(x + q.x, 0.0, z + q.y + 0.05), 0.085, 0.05, 5, 0.85)
		bar("white_cloth" if i else "blue_cloth", Vector3(x, 1.25, z - 0.05), Vector3(x, 1.98, z - 0.05), 0.26, 0.20, 6, 0.9)
		ball("white_cloth" if i else "iron", Vector3(x, 2.18, z - 0.05), Vector3(0.14, 0.15, 0.14))
		bar("timber", Vector3(x + 0.3, 0.9, z), Vector3(x + 0.34, 3.3, z + 0.1), 0.02, 0.014, 4)
		ball("red_cloth", Vector3(x - 0.3, 1.55, z + 0.05), Vector3(0.05, 0.27, 0.27))


## What the sun and the animals have left on a battlefield after a year: some
## long bones, a horse's ribs, a strap's iron.
func _old_bones() -> void:
	for i in 7:
		var a := i * 2.3
		var p := Vector3(cos(a) * (0.25 + 0.09 * i), 0.035, sin(a) * (0.25 + 0.09 * i))
		var d := Vector3(cos(a * 1.7), 0.05 * sin(i * 3.0), sin(a * 1.7)) * (0.15 + 0.03 * (i % 3))
		bar("white_cloth", p - d, p + d, 0.016, 0.014, 5, 0.95)
		ball("white_cloth", p - d, Vector3(0.026, 0.022, 0.026), 0.95)
		ball("white_cloth", p + d, Vector3(0.028, 0.022, 0.024), 0.95)
	for i in 6:
		var x := -0.5 + i * 0.13
		bar("white_cloth", Vector3(x, 0.03, -0.62), Vector3(x + 0.03, 0.24 - 0.02 * absf(i - 2.5), -0.74), 0.011, 0.010, 4, 0.9)
		bar("white_cloth", Vector3(x + 0.03, 0.24 - 0.02 * absf(i - 2.5), -0.74), Vector3(x + 0.05, 0.28 - 0.02 * absf(i - 2.5), -0.92), 0.010, 0.006, 4, 0.9)
	ball("iron", Vector3(0.42, 0.03, 0.30), Vector3(0.07, 0.03, 0.07), 0.8)
