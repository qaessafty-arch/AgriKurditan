extends "res://world/history/era_things.gd".Turner
## The third drawer of EraThings: what lies about a house, a yard and a camp
## while people live there. Light shapes, for they are built into a yard's one
## mesh by the dozen (EraMason.thing).


## A small rounded thing: a fruit, a cobble, a ball of wool.
func _bit(key: String, at: Vector3, r: Vector3, shade := 1.0) -> void:
	var sm := SphereMesh.new()
	sm.radial_segments = 8
	sm.rings = 3
	sm.radius = 1.0
	sm.height = 2.0
	var arr := sm.get_mesh_arrays()
	arr[Mesh.ARRAY_COLOR] = EraMason._tinted((arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size(), Color(shade, shade, shade))
	_g(key).add(arr, Transform3D(Basis.from_scale(r), at))


## A cloth hanging from a line along x, in folds; its upper edge at `at`.
func _hung(key: String, at: Vector3, wide: float, long: float, shade := 1.0) -> void:
	_sheet(key, 9, 3, shade, func(u: float, t: float) -> Vector3:
		return at + Vector3((u - 0.5) * wide * (1.0 - 0.06 * t), -t * long * (1.0 + 0.04 * sin(u * 9.0)), 0.05 * t * sin(u * 14.0) + 0.02 * sin(u * 5.0)))


## A sheet from a function of (u, t) in 0 .. 1.
func _sheet(key: String, nu: int, nt: int, shade: float, where: Callable) -> void:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var uv := PackedVector2Array()
	var idx := PackedInt32Array()
	for j in nt + 1:
		for i in nu + 1:
			var u := float(i) / nu
			var t := float(j) / nt
			var p: Vector3 = where.call(u, t)
			var a: Vector3 = where.call(u + 0.02, t) - where.call(u - 0.02, t)
			var b: Vector3 = where.call(u, t + 0.02) - where.call(u, t - 0.02)
			v.append(p)
			uv.append(Vector2(u, t))
			n.append(b.cross(a).normalized())
			var k := shade * (0.86 + 0.14 * sin(i * 2.1 + j))
			c.append(Color(k, k, k))
	for j in nt:
		for i in nu:
			var a := j * (nu + 1) + i
			idx.append_array([a, a + 1, a + nu + 1, a + 1, a + nu + 2, a + nu + 1])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_COLOR] = c
	arr[Mesh.ARRAY_INDEX] = idx
	_g(key).add(arr, Transform3D.IDENTITY)


# --- on the roof ------------------------------------------------------------

## The stone that is rolled over an earth roof after every rain.
func _roof_roller() -> void:
	bar("pale_stone", Vector3(-0.34, 0.16, 0), Vector3(0.34, 0.16, 0), 0.155, 0.15, 14, 0.85)
	for s: float in [-1.0, 1.0]:
		bar("timber", Vector3(s * 0.38, 0.16, 0), Vector3(s * 0.30, 0.10, 0.75), 0.018, 0.018, 5)
	bar("timber", Vector3(-0.34, 0.10, 0.75), Vector3(0.34, 0.10, 0.75), 0.02, 0.02, 5)


## Grapes and apricots drying on a sheet.
func _drying_cloth() -> void:
	box("white_cloth", Vector3(0, 0.01, 0), Vector3(1.7, 0.02, 1.1), Vector3.ZERO, 0.85)
	for i in int(Settings.phone_value(14, 34)):
		var p := Vector3(-0.72 + (i % 9) * 0.18 + 0.05 * sin(i * 2.7), 0.035, -0.4 + (i / 9) * 0.26 + 0.05 * cos(i * 3.9))
		_bit("ochre_cloth" if i % 9 < 5 else "goatskin", p, Vector3(0.055, 0.02, 0.05), 0.8 + 0.3 * sin(i * 1.3))


# --- against the wall ---------------------------------------------------------

## Dried cakes of dung and straw, the winter's fuel, stacked in a round heap.
func _dung_fuel() -> void:
	for l in 7:
		var r := 0.52 - 0.062 * l
		var n := maxi(1, 9 - l)
		for i in n:
			var a := TAU * i / n + l * 0.4
			bar("hide", Vector3(cos(a) * r * 0.72, l * 0.115, sin(a) * r * 0.72), Vector3(cos(a) * r * 0.72, l * 0.115 + 0.10, sin(a) * r * 0.72), 0.19, 0.17, 7, 0.75 + 0.25 * float((i * 3 + l) % 4) / 3.0)


func _basket() -> void:
	for j in 4:
		var r: float = [0.17, 0.21, 0.235, 0.24][j]
		bar("wicker", Vector3.UP * j * 0.075, Vector3.UP * (j + 1) * 0.075, r, r + 0.02, 11, 0.72 + 0.26 * (j % 2))
	bar("dark", Vector3.UP * 0.285, Vector3.UP * 0.302, 0.225, 0.225, 11)


func _basket_of_apples() -> void:
	_basket()
	for i in 13:
		var a := i * 2.4
		var r := 0.17 * sqrt(i / 13.0)
		_bit("red_cloth" if i % 3 else "ochre_cloth", Vector3(cos(a) * r, 0.33 - r * 0.2, sin(a) * r), Vector3.ONE * 0.05, 1.25)


func _broom() -> void:
	bar("timber", Vector3(0, 0.35, 0), Vector3(0, 1.3, -0.24), 0.014, 0.012, 5)
	for i in 7:
		bar("straw", Vector3(-0.09 + i * 0.03, 0.0, 0.06 + 0.02 * sin(i * 2.0)), Vector3(-0.02 + i * 0.007, 0.40, -0.01), 0.018, 0.01, 4, 0.75)


## Wooden forks and a shovel for the threshing floor, leaning together.
func _forks() -> void:
	for i in 3:
		var x := -0.22 + i * 0.22
		bar("timber", Vector3(x, 0.0, 0.10), Vector3(x + 0.05, 1.45, -0.22), 0.017, 0.015, 5, 0.9 + 0.1 * i)
		for k in 3 if i < 2 else 1:
			if i < 2:
				bar("timber", Vector3(x + 0.05, 1.42, -0.21), Vector3(x + 0.05 + (k - 1) * 0.11, 1.80, -0.27), 0.012, 0.007, 4)
			else:
				box("timber", Vector3(x + 0.055, 1.60, -0.25), Vector3(0.22, 0.36, 0.02), Vector3(-0.2, 0, 0))


## A round clay house for hens, with their door.
func _hen_house() -> void:
	pot("clay", Vector3.ZERO, [Vector2(0.50, 0.0), Vector2(0.49, 0.25), Vector2(0.40, 0.46), Vector2(0.22, 0.60), Vector2(0.05, 0.64)], 14)
	box("dark", Vector3(0, 0.15, 0.485), Vector3(0.22, 0.28, 0.05))
	for i in 5:
		bar("straw", Vector3(-0.2 + i * 0.1, 0.02, 0.62), Vector3(-0.1 + i * 0.08, 0.03, 0.95), 0.012, 0.008, 4)


## A log hollowed out, for water or fodder.
func _trough() -> void:
	bar("timber", Vector3(-0.85, 0.22, 0), Vector3(0.85, 0.22, 0), 0.22, 0.20, 10, 0.8)
	box("dark", Vector3(0, 0.40, 0), Vector3(1.45, 0.05, 0.24))
	for s: float in [-0.6, 0.6]:
		box("pale_stone", Vector3(s, 0.03, 0), Vector3(0.24, 0.12, 0.5), Vector3(0, s, 0), 0.7)


func _chopping_block() -> void:
	_log(Vector3.ZERO, Vector3.UP * 0.38, 0.25, 0.22, 0.95)
	bar("timber", Vector3(0.10, 0.42, 0.02), Vector3(0.52, 0.72, 0.10), 0.016, 0.014, 5)
	box("iron", Vector3(0.06, 0.40, 0.01), Vector3(0.05, 0.13, 0.035), Vector3(0, 0, 0.6))
	for i in 9:
		var a := i * 2.4
		box("timber", Vector3(cos(a) * (0.35 + 0.05 * i), 0.02, sin(a) * (0.35 + 0.04 * i)), Vector3(0.15, 0.03, 0.05), Vector3(0, a, 0.1), 1.25)


## A bed's felts and quilts put out to air over a low rail.
func _airing() -> void:
	for s: float in [-0.95, 0.95]:
		bar("timber", Vector3(s, 0, 0), Vector3(s, 1.15, 0), 0.035, 0.03, 6)
	bar("timber", Vector3(-1.1, 1.12, 0), Vector3(1.1, 1.12, 0), 0.028, 0.028, 6)
	var keys: Array[String] = ["red_cloth", "felt", "blue_cloth"]
	for i in 3:
		var x := -0.62 + i * 0.62
		for s: float in [-1.0, 1.0]:
			_sheet(keys[i], 5, 2, 1.0, func(u: float, t: float) -> Vector3:
				return Vector3(x + (u - 0.5) * 0.54, 1.155 - t * (0.62 + 0.1 * i), s * (0.03 + 0.05 * t + 0.02 * sin(u * 8.0 + i))))
		for k in 3:
			box("ochre_cloth" if i != 1 else "goathair", Vector3(x, 0.75 + 0.12 * k, 0.075), Vector3(0.50, 0.025, 0.012), Vector3(0.05, 0, 0))


## Washing on a line between two poles.
func _washing() -> void:
	for s: float in [-1.0, 1.0]:
		bar("timber", Vector3(s * 1.7, 0, 0), Vector3(s * 1.7, 1.85, 0.03), 0.035, 0.025, 6)
	bar("rope", Vector3(-1.7, 1.80, 0), Vector3(0, 1.70, 0), 0.006, 0.006, 4)
	bar("rope", Vector3(0, 1.70, 0), Vector3(1.7, 1.80, 0), 0.006, 0.006, 4)
	_hung("white_cloth", Vector3(-1.05, 1.74, 0), 0.75, 0.95)
	_hung("blue_cloth", Vector3(-0.18, 1.70, 0), 0.62, 0.70)
	_hung("white_cloth", Vector3(0.52, 1.72, 0), 0.50, 0.55, 0.9)
	_hung("red_cloth", Vector3(1.16, 1.76, 0), 0.55, 0.85)


# --- work in the yard -----------------------------------------------------------

## The skin that is swung to make butter, on its three poles.
func _churn() -> void:
	var top := Vector3(0, 1.62, 0)
	for k in 3:
		var a := TAU * k / 3.0 + 0.5
		bar("timber", Vector3(cos(a) * 0.72, 0, sin(a) * 0.72), top + Vector3(-cos(a), 0.6, -sin(a)) * 0.07, 0.026, 0.02, 6)
	for s: float in [-1.0, 1.0]:
		bar("rope", top, Vector3(s * 0.34, 0.90, 0), 0.008, 0.008, 4)
	ball("goatskin", Vector3(0, 0.76, 0), Vector3(0.40, 0.17, 0.18))
	for s: float in [-1.0, 1.0]:
		bar("goatskin", Vector3(s * 0.33, 0.80, 0), Vector3(s * 0.46, 0.90, 0), 0.06, 0.03, 6)
	pot("dark_clay", Vector3(0.35, 0, 0.55), [Vector2(0.13, 0.0), Vector2(0.22, 0.09), Vector2(0.25, 0.16)], 11)


## A pot over a fire, between stones, and what goes in it.
func _cooking() -> void:
	for k in 3:
		var a := TAU * k / 3.0
		bar("timber", Vector3(cos(a) * 0.62, 0, sin(a) * 0.62), Vector3(-cos(a) * 0.05, 1.25, -sin(a) * 0.05), 0.02, 0.016, 5)
	bar("iron", Vector3(0, 1.18, 0), Vector3(0, 0.62, 0), 0.006, 0.006, 4)
	pot("bronze", Vector3(0, 0.26, 0), [Vector2(0.12, 0.0), Vector2(0.23, 0.08), Vector2(0.24, 0.20), Vector2(0.20, 0.28), Vector2(0.23, 0.31)], 12)
	for k in 7:
		var a := TAU * k / 7.0
		_bit("pale_stone", Vector3(cos(a) * 0.36, 0.05, sin(a) * 0.36), Vector3(0.12, 0.09, 0.10), 0.55)
	bar("ember", Vector3.ZERO, Vector3.UP * 0.03, 0.28, 0.24, 9, 0.7)
	for k in 4:
		var a := k * 1.7 + 0.3
		bar("walnut", Vector3(cos(a) * 0.08, 0.05, sin(a) * 0.08), Vector3(cos(a) * 0.62, 0.06, sin(a) * 0.62), 0.03, 0.025, 5)


## A felt on the ground with a hand mill, grain and a sieve.
func _grinding() -> void:
	_sheet("felt", 6, 6, 0.95, func(u: float, t: float) -> Vector3: return Vector3((u - 0.5) * 1.7, 0.025 + 0.012 * sin(u * 11.0) * sin(t * 9.0), (t - 0.5) * -1.3))
	bar("pale_stone", Vector3(-0.25, 0.03, 0), Vector3(-0.25, 0.12, 0), 0.24, 0.24, 14, 0.8)
	bar("pale_stone", Vector3(-0.25, 0.125, 0), Vector3(-0.25, 0.20, 0), 0.22, 0.21, 14)
	bar("timber", Vector3(-0.10, 0.2, 0), Vector3(-0.10, 0.38, 0), 0.014, 0.012, 5)
	bar("timber", Vector3(0.40, 0.03, 0.22), Vector3(0.40, 0.11, 0.22), 0.23, 0.23, 14, 1.1)
	bar("bread", Vector3(0.40, 0.10, 0.22), Vector3(0.40, 0.115, 0.22), 0.21, 0.21, 12)
	lump("canvas", Vector3(0.42, 0.16, -0.32), Vector3(0.22, 0.20, 0.18), 0.12, 4, 0.8)


## Dough and thin bread on a board, by the oven.
func _bread_board() -> void:
	box("timber", Vector3(0, 0.20, 0), Vector3(1.05, 0.05, 0.62))
	for s: float in [-0.42, 0.42]:
		box("timber", Vector3(s, 0.09, 0), Vector3(0.07, 0.18, 0.52), Vector3.ZERO, 0.8)
	for i in 3:
		_bit("bread", Vector3(-0.36, 0.27, -0.16 + i * 0.17), Vector3(0.075, 0.05, 0.07), 1.15)
	for i in 5:
		bar("bread", Vector3(0.18, 0.235 + i * 0.016, 0.01 * (i % 2)), Vector3(0.18, 0.245 + i * 0.016, 0.01 * (i % 2)), 0.25, 0.24, 13, 0.85 + 0.12 * (i % 2))


## A shorn fleece spread out, and wool on a spindle.
func _wool() -> void:
	for i in 9:
		var a := i * 2.4
		var r := 0.42 * sqrt(i / 9.0)
		_bit("white_cloth" if i % 4 else "goathair", Vector3(cos(a) * r, 0.09 + 0.10 * (1.0 - r), sin(a) * r), Vector3(0.21, 0.12, 0.19), 0.95 + 0.1 * sin(i))
	bar("timber", Vector3(0.6, 0.02, 0.1), Vector3(0.72, 0.03, 0.32), 0.008, 0.006, 5)
	_bit("white_cloth", Vector3(0.65, 0.04, 0.2), Vector3(0.04, 0.04, 0.06))


func _stone_heap_low() -> void:
	for i in 10:
		var a := i * 2.399
		var r := 0.62 * sqrt(i / 10.0)
		_bit("pale_stone", Vector3(cos(a) * r, 0.08 + (0.17 if i < 4 else 0.0), sin(a) * r), Vector3(0.20 + 0.05 * sin(i * 3.0), 0.13, 0.17), 0.42 + 0.26 * float(i % 4) / 3.0)


## Squared poles and planks waiting to be built with.
func _timber_pile() -> void:
	for l in 3:
		for i in 4 - l:
			var x := (i - (3 - l) * 0.5) * 0.23
			_log(Vector3(x, 0.10 + l * 0.18, -1.5 + 0.12 * sin(i * 3.0 + l)), Vector3(x + 0.03, 0.10 + l * 0.18, 1.45), 0.10, 0.08, 0.8 + 0.25 * float((i + l) % 3) / 2.0)


## The heavy two-wheeled cart of the plains, wheels of solid planks, tipped on
## its pole.
func _cart() -> void:
	for s: float in [-1.0, 1.0]:
		bar("timber", Vector3(s * 0.66, 0.52, 0), Vector3(s * 0.76, 0.52, 0), 0.52, 0.52, 18, 0.72)
		bar("iron", Vector3(s * 0.65, 0.52, 0), Vector3(s * 0.80, 0.52, 0), 0.09, 0.09, 8)
		for x: float in [-0.24, 0.24]:
			box("timber", Vector3(s * 0.77, 0.52 + x, 0), Vector3(0.03, 0.09, 0.86), Vector3.ZERO, 0.9)
	bar("timber", Vector3(-0.8, 0.52, 0), Vector3(0.8, 0.52, 0), 0.06, 0.06, 7)
	var tip := 0.10
	for i in 5:
		box("timber", Vector3(-0.44 + i * 0.22, 0.66, 0.0), Vector3(0.20, 0.04, 2.1), Vector3(tip, 0, 0), 0.85 + 0.15 * (i % 2))
	for s: float in [-0.55, 0.55]:
		for z: float in [-0.95, -0.3, 0.3, 0.95]:
			bar("timber", Vector3(s, 0.64 - z * tip, z), Vector3(s * 1.12, 1.12 - z * tip, z), 0.022, 0.018, 5)
		bar("timber", Vector3(s * 1.12, 1.10 - 1.0 * tip, 1.0), Vector3(s * 1.12, 1.10 + 1.0 * tip, -1.0), 0.022, 0.022, 5)
	bar("timber", Vector3(0, 0.60, 0.8), Vector3(0, 0.12, 3.1), 0.055, 0.04, 7)
	bar("timber", Vector3(-0.55, 0.13, 3.05), Vector3(0.55, 0.13, 3.05), 0.045, 0.045, 7)


## A light wooden plough with its iron share.
func _plough() -> void:
	bar("timber", Vector3(0, 0.10, -0.35), Vector3(0, 0.95, -0.75), 0.03, 0.022, 6)
	bar("timber", Vector3(0, 0.08, -0.4), Vector3(0, 0.10, 0.35), 0.06, 0.05, 6)
	bar("iron", Vector3(0, 0.10, 0.32), Vector3(0, 0.03, 0.62), 0.055, 0.005, 5)
	bar("timber", Vector3(0, 0.12, -0.1), Vector3(0, 0.62, 0.55), 0.045, 0.04, 6)
	bar("timber", Vector3(0, 0.60, 0.5), Vector3(0, 0.10, 2.4), 0.045, 0.032, 6)


## A peg in the ground with what a beast has left of its fodder.
func _tether() -> void:
	bar("timber", Vector3.ZERO, Vector3(0.03, 0.72, 0), 0.04, 0.035, 6)
	bar("rope", Vector3(0.03, 0.5, 0.04), Vector3(0.5, 0.02, 0.5), 0.012, 0.012, 4)
	lump("straw", Vector3(0.7, 0.03, 0.2), Vector3(0.55, 0.13, 0.42), 0.25, 6, 0.8)


# --- to sit on -------------------------------------------------------------------

## Two field stones with a folded felt over them, as high as a knee.
func _seat() -> void:
	lump("pale_stone", Vector3(-0.12, 0.17, 0.0), Vector3(0.34, 0.25, 0.30), 0.10, 2, 0.75)
	lump("pale_stone", Vector3(0.24, 0.15, 0.03), Vector3(0.27, 0.24, 0.27), 0.12, 7, 0.68)
	_sheet("felt", 8, 6, 0.8, func(u: float, t: float) -> Vector3:
		var x := (u - 0.5) * 1.06
		var z := (0.5 - t) * 0.72
		return Vector3(x, 0.435 - 0.95 * maxf(absf(x) - 0.38, 0.0) - 1.1 * maxf(absf(z) - 0.24, 0.0) + 0.012 * sin(x * 13.0) , z))


func _log_seat() -> void:
	_log(Vector3(-0.8, 0.21, 0.03), Vector3(0.8, 0.22, -0.03), 0.22, 0.20, 0.95)


## A piece of a tree: bark round it, pale wood with a darker heart at its ends.
func _log(a: Vector3, b: Vector3, ra: float, rb: float, shade := 1.0) -> void:
	bar("log", a, b, ra, rb, 16, shade)
	var along := (b - a).normalized() * 0.004
	for e: Array in [[a - along, a, ra], [b, b + along, rb]]:
		bar("pale_wood", e[0], e[1], e[2] * 0.90, e[2] * 0.90, 16, 0.66 * shade)
		bar("pale_wood", e[0] - along * 0.3, e[1] + along * 0.3, e[2] * 0.42, e[2] * 0.42, 10, 0.50 * shade)


func _firewood() -> void:
	for l in 4:
		for i in 6 - l:
			var x := (i - (5 - l) * 0.5) * 0.15
			_log(Vector3(x, 0.07 + l * 0.125, -0.45 + 0.03 * sin(i * 5.0 + l)), Vector3(x + 0.02, 0.07 + l * 0.125, 0.45 + 0.03 * sin(i * 3.0 + l * 2.0)), 0.07, 0.06, 0.8 + 0.3 * float((i + l) % 3) / 2.0)


## A rug laid out to sit on, cushions round it, a tray in the middle.
func _sitting_rug() -> void:
	_sheet("kilim", 18, 12, 1.0, func(u: float, t: float) -> Vector3:
		# trodden flat, a corner or two not lying quite down
		var edge := maxf(absf(u - 0.5), absf(t - 0.5)) * 2.0
		return Vector3((u - 0.5) * 2.6, 0.018 + 0.006 * sin(u * 19.0) * sin(t * 13.0) + 0.022 * smoothstep(0.9, 1.0, edge) * maxf(0.0, sin(u * 5.0 + t * 4.0)), (0.5 - t) * 1.8))
	for s: float in [-1.0, 1.0]:
		for i in 46:
			box("white_cloth", Vector3(s * 1.33, 0.018, -0.88 + i * 1.76 / 45.0), Vector3(0.07, 0.006, 0.010), Vector3(0, 0.3 * sin(i * 4.1), 0), 0.8)
	for i in 4:
		soft(["red_cloth", "ochre_cloth", "felt", "blue_cloth"][i], Vector3(-1.0 + i * 0.67, 0.12, -0.70 + 0.04 * sin(i * 3.0)), Vector3(0.56, 0.20, 0.36), Vector3(0.12, 0.1 * sin(i * 5.0), 0))
	bar("bronze", Vector3(0.1, 0.035, 0.1), Vector3(0.1, 0.05, 0.1), 0.27, 0.29, 14)
	pot("bronze", Vector3(0.05, 0.05, 0.05), [Vector2(0.05, 0.0), Vector2(0.08, 0.06), Vector2(0.03, 0.15), Vector2(0.04, 0.19)], 9)


# --- shelters ------------------------------------------------------------------

## A black goat-hair tent, one long side open, as the herders pitch: long
## strips sewn together, sagging between the poles.
func _black_tent() -> void:
	for i in 3:
		var x := -2.6 + i * 2.6
		bar("timber", Vector3(x, 0, 0), Vector3(x, 2.12, 0), 0.05, 0.04, 7)
		bar("timber", Vector3(x, 0, 1.9), Vector3(x + 0.05, 1.66, 1.9), 0.04, 0.03, 6)
	var over := func(u: float, z: float) -> Vector3:
		var x := (u - 0.5) * 6.0
		var between := 0.5 - 0.5 * cos(u * TAU * 2.3 + 0.4)
		var y := lerpf(2.14, 1.68, z / 1.95) if z >= 0.0 else lerpf(2.14, 0.35, pow(-z / 2.0, 1.15))
		return Vector3(x, y - 0.17 * between * sin(clampf(absf(z) / 2.0, 0.0, 1.0) * PI) - 0.10 * between, z + 0.05 * sin(u * 9.0))
	const STRIPS := 7
	for k in STRIPS:
		var z0 := lerpf(-2.0, 1.98, float(k) / STRIPS)
		var z1 := lerpf(-2.0, 1.98, (k + 1.0) / STRIPS)
		_sheet("felt" if k == 4 else "goathair", 12, 1, (0.55 if k == 4 else 0.82 + 0.20 * (k % 2)), func(u: float, t: float) -> Vector3: return over.call(u, lerpf(z1, z0, t)))
	for s: float in [-1.0, 1.0]:
		_sheet("goathair", 5, 3, 0.8, func(u: float, t: float) -> Vector3:
			var z := lerpf(-1.9, 1.5, u)
			var top: Vector3 = over.call(0.5 + s * 0.495, z)
			return Vector3(top.x + s * 0.22 * t + 0.05 * sin(u * 8.0) * t, top.y * (1.0 - t), z))
	for i in 5:
		bar("rope", Vector3(-2.8 + i * 1.4, 1.62, 1.95), Vector3(-3.2 + i * 1.6, 0, 3.6), 0.012, 0.012, 4)
	for i in 4:
		bar("timber", Vector3(-3.2 + i * 2.1, 0, 3.6), Vector3(-3.25 + i * 2.1, 0.22, 3.68), 0.02, 0.02, 5)
	_sheet("red_cloth", 4, 3, 0.8, func(u: float, t: float) -> Vector3: return Vector3(-1.5 + u * 2.4, 0.03 + 0.01 * sin(u * 9.0), 1.0 - t * 1.6))
	_bit("ochre_cloth", Vector3(1.5, 0.22, -0.7), Vector3(0.55, 0.22, 0.32), 0.8)
	_bit("blue_cloth", Vector3(1.6, 0.52, -0.72), Vector3(0.50, 0.14, 0.30))


# --- the camp --------------------------------------------------------------------

## Spears and guns leaned together, a shield hung on them.
func _stacked_arms() -> void:
	for k in 5:
		var a := TAU * k / 5.0
		bar("timber", Vector3(cos(a) * 0.45, 0, sin(a) * 0.45), Vector3(-cos(a) * 0.10, 1.95, -sin(a) * 0.10), 0.015, 0.013, 5)
		bar("steel", Vector3(-cos(a) * 0.10, 1.95, -sin(a) * 0.10), Vector3(-cos(a) * 0.16, 2.2, -sin(a) * 0.16), 0.024, 0.002, 4)
	for i in 3:
		bar("hide", Vector3(0.36, 0.50, 0.02 - 0.02 * i), Vector3(0.40, 0.50, 0.02 - 0.02 * i), 0.29 - 0.08 * i, 0.21 - 0.08 * i, 14, 0.85)


## Baggage off a string of mules: chests, sacks, rolled felts.
func _baggage() -> void:
	for b: Array in [[-0.6, 0.24, 0.0, 0.2], [0.35, 0.24, -0.1, -0.15], [-0.15, 0.68, -0.05, 0.4]]:
		box("timber", Vector3(b[0], b[1], b[2]), Vector3(0.85, 0.42, 0.50), Vector3(0, b[3], 0), 0.75)
		for x: float in [-0.3, 0.3]:
			box("iron", Vector3(b[0], b[1], b[2]) + Vector3(x, 0, 0).rotated(Vector3.UP, b[3]), Vector3(0.05, 0.435, 0.515), Vector3(0, b[3], 0))
	for i in 3:
		lump("sackcloth", Vector3(1.08 + 0.07 * i, 0.21, -0.45 + i * 0.44), Vector3(0.21, 0.30, 0.19), 0.20, i + 2, 0.80 + 0.12 * i)
		bar("rope", Vector3(1.10 + 0.07 * i, 0.44, -0.45 + i * 0.44), Vector3(1.12 + 0.07 * i, 0.54, -0.44 + i * 0.44), 0.035, 0.075, 7)
	for i in 3:
		bar(["felt", "red_cloth", "goathair"][i], Vector3(-1.35, 0.14 + 0.24 * (i / 2), -0.35 + 0.28 * i - 0.42 * (i / 2)), Vector3(-1.30, 0.14 + 0.24 * (i / 2), 0.55 + 0.1 * i), 0.14, 0.14, 9)


## Two copper kettledrums on a stand, and their sticks.
func _drums() -> void:
	for s: float in [-0.33, 0.33]:
		pot("bronze", Vector3(s, 0.28, 0), [Vector2(0.06, 0.0), Vector2(0.20, 0.10), Vector2(0.28, 0.26), Vector2(0.30, 0.36)], 14)
		bar("parchment", Vector3(s, 0.635, 0), Vector3(s, 0.655, 0), 0.305, 0.30, 14)
		for k in 3:
			var a := TAU * k / 3.0
			bar("timber", Vector3(s + cos(a) * 0.26, 0, sin(a) * 0.26), Vector3(s + cos(a) * 0.12, 0.34, sin(a) * 0.12), 0.018, 0.018, 5)
	for s: float in [-0.06, 0.06]:
		bar("timber", Vector3(s - 0.2, 0.67, 0.1), Vector3(s + 0.1, 0.675, 0.2), 0.009, 0.013, 5)


## Skins of water hung from a pole on forked sticks.
func _hung_skins() -> void:
	for s: float in [-0.9, 0.9]:
		bar("timber", Vector3(s, 0, -0.25), Vector3(s, 1.25, 0.02), 0.03, 0.025, 6)
		bar("timber", Vector3(s, 0, 0.25), Vector3(s, 1.25, -0.02), 0.03, 0.025, 6)
	bar("timber", Vector3(-1.05, 1.2, 0), Vector3(1.05, 1.2, 0), 0.028, 0.028, 6)
	for i in 3:
		var x := -0.55 + i * 0.55
		ball("goatskin", Vector3(x, 0.72, 0), Vector3(0.16, 0.30, 0.13), 0.85 + 0.1 * i)
		bar("rope", Vector3(x, 1.0, 0), Vector3(x, 1.2, 0), 0.012, 0.012, 4)
