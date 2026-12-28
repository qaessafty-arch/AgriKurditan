class_name RojanWares
extends RefCounted
## The small things of daily life, cut in code: tea glasses, a kettle, trays
## of fruit, bread, cloths with a harvest drying on them, a stall's awning.
## Everything a place needs goes into two surfaces, wood and plain colour,
## so a tea table or a whole market costs a phone two draw calls.

const TEA := Color("7a2f12")
const GLASS := Color("c9cbbf")
const METAL := Color("6e6a62")
const SOOT := Color("2c2a27")
const BREAD := Color("b98f58")
const CLOTH := Color("8a7c62")
const SEEN := 110.0            ## metres; on a phone's medium, SEEN_PHONE
const SEEN_PHONE := 70.0

## What each hamlet has to spare, laid out to dry there and brought to the
## market. The food its host names where a source gives one
## (docs/CULTURE_SOURCES.md, "Food"), else plain bread or wheat.
## name; col, col2: the two shades of it; size: of one piece; spread: a flat
## layer of grain, not a heap of pieces
const GOODS := {
	"west_terrace": {"name": "pomegranates", "col": Color("8a2a22"), "col2": Color("a8543a"), "size": Vector3(0.05, 0.048, 0.05)},
	"mill_hamlet": {"name": "wheat", "col": Color("8c7a58"), "col2": Color("9a8967"), "size": Vector3.ZERO, "spread": true},
	"spring_hamlet": {"name": "dried plums", "col": Color("33202b"), "col2": Color("4a2b33"), "size": Vector3(0.026, 0.017, 0.02)},
	"north_hamlet": {"name": "aubergines", "col": Color("2d1c33"), "col2": Color("3e2742"), "size": Vector3(0.035, 0.035, 0.085)},
	"south_hamlet": {"name": "bread", "col": Color("b98f58"), "col2": Color("a37a46"), "size": Vector3(0.16, 0.012, 0.16)},
	"lodge_hamlet": {"name": "dried yogurt", "col": Color("d9d0ba"), "col2": Color("c9bea4"), "size": Vector3(0.028, 0.025, 0.028)},
	"pasture_hamlet": {"name": "olives", "col": Color("4f5529"), "col2": Color("2f2b2a"), "size": Vector3(0.017, 0.014, 0.014)},
	"riverside_hamlet": {"name": "bulgur", "col": Color("7f684a"), "col2": Color("8f7757"), "size": Vector3.ZERO, "spread": true},
	"long_valley_hamlet": {"name": "wheat", "col": Color("9a8558"), "col2": Color("a89565"), "size": Vector3.ZERO, "spread": true},
	"far_hills_hamlet": {"name": "walnuts", "col": Color("6b5338"), "col2": Color("7d6345"), "size": Vector3(0.03, 0.03, 0.032)},
	"gate_hamlet": {"name": "bread", "col": Color("b98f58"), "col2": Color("a37a46"), "size": Vector3(0.16, 0.012, 0.16)},
	"lower_hills_hamlet": {"name": "walnuts", "col": Color("6b5338"), "col2": Color("7d6345"), "size": Vector3(0.03, 0.03, 0.032)},
	"reed_hamlet": {"name": "wheat", "col": Color("9a8558"), "col2": Color("a89565"), "size": Vector3.ZERO, "spread": true},
	"poplar_hamlet": {"name": "bulgur", "col": Color("7f684a"), "col2": Color("8f7757"), "size": Vector3.ZERO, "spread": true},
	"shepherd_hamlet": {"name": "dried yogurt", "col": Color("d9d0ba"), "col2": Color("c9bea4"), "size": Vector3(0.028, 0.025, 0.028)},
	"threshing_hamlet": {"name": "bulgur", "col": Color("7f684a"), "col2": Color("8f7757"), "size": Vector3.ZERO, "spread": true},
	"pass_hamlet": {"name": "dried plums", "col": Color("33202b"), "col2": Color("4a2b33"), "size": Vector3(0.026, 0.017, 0.02)},
	"ford_hamlet": {"name": "dried plums", "col": Color("33202b"), "col2": Color("4a2b33"), "size": Vector3(0.026, 0.017, 0.02)},
	"walnut_hamlet": {"name": "walnuts", "col": Color("6b5338"), "col2": Color("7d6345"), "size": Vector3(0.03, 0.03, 0.032)},
	"ridge_hamlet": {"name": "aubergines", "col": Color("2d1c33"), "col2": Color("3e2742"), "size": Vector3(0.035, 0.035, 0.085)},
	"bend_hamlet": {"name": "wheat", "col": Color("9a8558"), "col2": Color("a89565"), "size": Vector3.ZERO, "spread": true},
	"wheat_village": {"name": "wheat", "col": Color("9a8558"), "col2": Color("a89565"), "size": Vector3.ZERO, "spread": true},
	"orchard_village": {"name": "walnuts", "col": Color("6b5338"), "col2": Color("7d6345"), "size": Vector3(0.03, 0.03, 0.032)},
	"meadow_village": {"name": "bread", "col": Color("b98f58"), "col2": Color("a37a46"), "size": Vector3(0.16, 0.012, 0.16)},
	"scarp_village": {"name": "pomegranates", "col": Color("8a2a22"), "col2": Color("a8543a"), "size": Vector3(0.05, 0.048, 0.05)},
}

var wood := RojanBuilder.new()
var rng := RandomNumberGenerator.new()
var _st := SurfaceTool.new()
var _any := false


func _init(seed_value: int) -> void:
	rng.seed = seed_value
	_st.begin(Mesh.PRIMITIVE_TRIANGLES)


func _tri(a: Vector3, b: Vector3, c: Vector3, col: Color) -> void:
	for p: Vector3 in [a, b, c]:
		_st.set_color(col)
		_st.add_vertex(p)
	_any = true


## Turned on a wheel: `profile` is [radius, height] from the foot up.
func turned(at: Vector3, profile: Array, col: Color, sides := 8) -> void:
	for k in profile.size() - 1:
		var lo: Array = profile[k]
		var hi: Array = profile[k + 1]
		for i in sides:
			var u := Vector3.RIGHT.rotated(Vector3.UP, TAU * i / sides)
			var w := Vector3.RIGHT.rotated(Vector3.UP, TAU * (i + 1) / sides)
			var a := at + u * float(lo[0]) + Vector3.UP * float(lo[1])
			var b := at + w * float(lo[0]) + Vector3.UP * float(lo[1])
			var c := at + w * float(hi[0]) + Vector3.UP * float(hi[1])
			var d := at + u * float(hi[0]) + Vector3.UP * float(hi[1])
			if float(lo[0]) > 0.0:
				_tri(a, c, b, col)
			if float(hi[0]) > 0.0:
				_tri(a, d, c, col)


## A rounded piece (a fruit, a loaf), `r` its half sizes.
func piece(at: Vector3, r: Vector3, col: Color, turn := 0.0) -> void:
	var b := Basis(Vector3.UP, turn)
	const N := 6
	for k in 3:
		var y0 := -0.5 + k * 0.5
		var y1 := y0 + 0.5
		var r0 := sqrt(1.0 - y0 * y0)
		var r1 := sqrt(maxf(0.0, 1.0 - y1 * y1))
		for i in N:
			var u := Vector2.from_angle(TAU * i / N)
			var w := Vector2.from_angle(TAU * (i + 1) / N)
			var q: Array[Vector3] = []
			for c: Vector3 in [Vector3(u.x * r0, y0, u.y * r0), Vector3(w.x * r0, y0, w.y * r0), Vector3(w.x * r1, y1, w.y * r1), Vector3(u.x * r1, y1, u.y * r1)]:
				q.append(at + b * (c * r))
			_tri(q[0], q[2], q[1], col)
			if r1 > 0.01:
				_tri(q[0], q[3], q[2], col)


## A small thing among many (an olive, a plum): eight sides only.
func bead(at: Vector3, r: Vector3, col: Color, turn := 0.0) -> void:
	var b := Basis(Vector3.UP, turn)
	for i in 4:
		var u := b * (Vector3(cos(TAU * i / 4.0), 0, sin(TAU * i / 4.0)) * r)
		var w := b * (Vector3(cos(TAU * (i + 1) / 4.0), 0, sin(TAU * (i + 1) / 4.0)) * r)
		_tri(at + u, at + Vector3.UP * r.y, at + w, col)
		_tri(at + u, at + w, at + Vector3.DOWN * r.y, col)


## A bowl heaped with small things.
func bowl(at: Vector3, r: float, g: Dictionary) -> void:
	turned(at, [[0.0, 0.0], [r * 0.6, 0.0], [r, 0.09], [r * 0.93, 0.09]], CLOTH, 10)
	_mound(at + Vector3.UP * 0.07, r * 0.92, 0.06, (g.col as Color).darkened(0.3))
	var one: Vector3 = g.size
	for i in 46:
		var d := sqrt((i + 0.5) / 46.0) * r * 0.86
		var a := i * 2.399963
		var up := 0.075 + 0.06 * (1.0 - pow(d / r, 2.0))
		bead(at + Vector3(cos(a) * d, up, sin(a) * d), one * rng.randf_range(0.95, 1.25), (g.col as Color).lerp(g.col2, rng.randf()), rng.randf() * TAU)


## A small glass of tea.
func glass(at: Vector3, tea := true) -> void:
	saucer(at)
	tumbler(at, tea)


func saucer(at: Vector3) -> void:
	turned(at, [[0.042, 0.0], [0.045, 0.006], [0.0, 0.007]], GLASS)


func tumbler(at: Vector3, tea: bool) -> void:
	turned(at + Vector3.UP * 0.007, [[0.02, 0.0], [0.024, 0.02], [0.018, 0.04], [0.025, 0.065], [0.0, 0.065 if tea else 0.012]], TEA if tea else GLASS, 7)
	turned(at + Vector3.UP * 0.072, [[0.025, 0.0], [0.027, 0.012]], GLASS, 7)


func kettle(at: Vector3, size := 1.0, col := METAL) -> void:
	var s := size
	turned(at, [[0.09 * s, 0.0], [0.115 * s, 0.05 * s], [0.1 * s, 0.12 * s], [0.055 * s, 0.155 * s], [0.0, 0.17 * s]], col, 10)
	piece(at + Vector3.UP * 0.18 * s, Vector3.ONE * 0.018 * s, SOOT)
	# the spout, and the handle over the top
	_bar(at + Vector3(0.09, 0.06, 0) * s, at + Vector3(0.18, 0.15, 0) * s, 0.016 * s, col)
	_bar(at + Vector3(-0.08, 0.13, 0) * s, at + Vector3(-0.06, 0.25, 0) * s, 0.008 * s, SOOT)
	_bar(at + Vector3(-0.06, 0.25, 0) * s, at + Vector3(0.06, 0.25, 0) * s, 0.008 * s, SOOT)
	_bar(at + Vector3(0.06, 0.25, 0) * s, at + Vector3(0.08, 0.13, 0) * s, 0.008 * s, SOOT)


func bucket(at: Vector3) -> void:
	turned(at, [[0.0, 0.0], [0.1, 0.0], [0.14, 0.24], [0.125, 0.24], [0.12, 0.19], [0.0, 0.19]], METAL, 10)
	_bar(at + Vector3(-0.13, 0.24, 0), at + Vector3(0, 0.4, 0), 0.006, SOOT)
	_bar(at + Vector3(0.13, 0.24, 0), at + Vector3(0, 0.4, 0), 0.006, SOOT)


## A thin square bar from a to b.
func _bar(a: Vector3, b: Vector3, r: float, col: Color) -> void:
	var d := (b - a).normalized()
	var u := d.cross(Vector3.FORWARD if absf(d.z) < 0.9 else Vector3.UP).normalized() * r
	var w := d.cross(u)
	var ring := [u, w, -u, -w]
	for i in 4:
		var p: Vector3 = ring[i]
		var q: Vector3 = ring[(i + 1) % 4]
		_tri(a + p, b + q, a + q, col)
		_tri(a + p, b + p, b + q, col)


## Bread, flat and round, a few laid over each other.
func bread(at: Vector3, n := 3) -> void:
	for i in n:
		piece(at + Vector3(rng.randf_range(-0.03, 0.03), 0.012 + i * 0.016, rng.randf_range(-0.03, 0.03)),
			Vector3(0.14, 0.012, 0.13), BREAD * rng.randf_range(0.85, 1.08), rng.randf() * TAU)


## A flat box in plain colour: grain levelled in a tray, a cloth's edge.
func slab(at: Vector3, size: Vector3, turn: float, col: Color) -> void:
	var b := Basis(Vector3.UP, turn)
	var h := size * 0.5
	var p: Array[Vector3] = []
	for k: Vector3 in [Vector3(-1, -1, -1), Vector3(1, -1, -1), Vector3(1, -1, 1), Vector3(-1, -1, 1), Vector3(-1, 1, -1), Vector3(1, 1, -1), Vector3(1, 1, 1), Vector3(-1, 1, 1)]:
		p.append(at + b * (k * h))
	for f: Array in [[4, 5, 6, 7], [0, 1, 5, 4], [1, 2, 6, 5], [2, 3, 7, 6], [3, 0, 4, 7]]:
		_tri(p[f[0]], p[f[1]], p[f[2]], col)
		_tri(p[f[0]], p[f[2]], p[f[3]], col)


## A tray of a hamlet's goods, `size` wide and deep, `at` its foot.
func tray(id: String, at: Vector3, size: Vector2, turn: float) -> void:
	var g: Dictionary = GOODS[id]
	var b := Basis(Vector3.UP, turn)
	wood.box("wood", at + Vector3.UP * 0.02, Vector3(size.x, 0.03, size.y), turn)
	for e: Array in [[Vector3(0, 0.05, size.y * 0.5), Vector3(size.x, 0.1, 0.02)], [Vector3(0, 0.05, -size.y * 0.5), Vector3(size.x, 0.1, 0.02)],
			[Vector3(size.x * 0.5, 0.05, 0), Vector3(0.02, 0.1, size.y)], [Vector3(-size.x * 0.5, 0.05, 0), Vector3(0.02, 0.1, size.y)]]:
		wood.box("wood", at + b * (e[0] as Vector3), e[1], turn)
	if g.has("spread"):
		slab(at + Vector3.UP * 0.055, Vector3(size.x - 0.04, 0.05, size.y - 0.04), turn, g.col)
		_mound(at + Vector3.UP * 0.08, minf(size.x, size.y) * 0.4, 0.07, g.col2)
		return
	var r: Vector3 = g.size
	if r.x < 0.03:
		for q: Vector2 in [Vector2(-0.23, -0.2), Vector2(0.22, -0.17), Vector2(-0.02, 0.2)]:
			bowl(at + b * Vector3(q.x, 0.035, q.y), 0.17, g)
		return
	# a layer under them, so no tray shows its boards between the pieces
	slab(at + Vector3.UP * 0.045, Vector3(size.x - 0.04, 0.03, size.y - 0.04), turn, (g.col as Color).darkened(0.35))
	var across := maxi(1, int((size.x - 0.06) / (r.x * 2.0)))
	var deep := maxi(1, int((size.y - 0.06) / (r.z * 2.0)))
	# small pieces are drawn larger than life rather than by the hundred
	var big := maxf(1.0, sqrt(across * deep / 40.0))
	r *= big
	across = maxi(1, int((size.x - 0.06) / (r.x * 2.0)))
	deep = maxi(1, int((size.y - 0.06) / (r.z * 2.0)))
	for i in across:
		for k in deep:
			var q := Vector3((i + 0.5) * r.x * 2.0 - across * r.x, 0.06 + r.y * 0.7 + rng.randf_range(0.0, r.y * 0.8), (k + 0.5) * r.z * 2.0 - deep * r.z)
			piece(at + b * q, r, (g.col as Color).lerp(g.col2, rng.randf()), turn + rng.randf_range(-0.3, 0.3))


func _mound(at: Vector3, r: float, h: float, col: Color) -> void:
	turned(at, [[r, 0.0], [r * 0.72, h * 0.45], [r * 0.35, h * 0.86], [0.0, h]], col, 10)


## A cloth on the ground with a hamlet's harvest drying on it. `ground`
## gives the height at a point (x, z from `at`).
func drying(id: String, at: Vector2, size: Vector2, turn: float, ground: Callable) -> void:
	const N := 5
	var g: Dictionary = GOODS[id]
	var on := func(x: float, z: float, up: float) -> Vector3:
		var q := at + Vector2(x, z).rotated(-turn)
		return Vector3(q.x, float(ground.call(q)) + up, q.y)
	for layer: Array in [[size, 0.035, CLOTH]] + ([[size * 0.84, 0.06, g.col]] if g.has("spread") else []):
		var sz: Vector2 = layer[0]
		for i in N:
			for k in N:
				var x0 := (float(i) / N - 0.5) * sz.x
				var z0 := (float(k) / N - 0.5) * sz.y
				var x1 := x0 + sz.x / N
				var z1 := z0 + sz.y / N
				var up: float = layer[1]
				var col := (layer[2] as Color) * rng.randf_range(0.94, 1.04)
				_tri(on.call(x0, z0, up), on.call(x1, z0, up), on.call(x1, z1, up), col)
				_tri(on.call(x0, z0, up), on.call(x1, z1, up), on.call(x0, z1, up), col)
	if g.has("spread"):
		for i in 5:
			var q: Vector3 = on.call(rng.randf_range(-0.36, 0.36) * size.x, rng.randf_range(-0.34, 0.34) * size.y, 0.055)
			_mound(q, rng.randf_range(0.14, 0.26), 0.07, g.col2)
		return
	var r: Vector3 = g.size
	r *= maxf(1.0, 0.03 / r.x)
	# small things lie thick, larger ones apart
	var nx := clampi(int(size.x / (r.x * 3.4)), 5, 22)
	var nz := clampi(int(size.y / (r.z * 3.4)), 4, 14)
	for i in nx:
		for k in nz:
			var x := ((i + 0.5) / nx - 0.5 + rng.randf_range(-0.3, 0.3) / nx) * size.x * 0.9
			var z := ((k + 0.5) / nz - 0.5 + rng.randf_range(-0.3, 0.3) / nz) * size.y * 0.88
			var q: Vector3 = on.call(x, z, 0.04 + r.y * 0.6)
			var col := (g.col as Color).lerp(g.col2, rng.randf())
			if r.x < 0.035:
				bead(q, r, col, rng.randf() * TAU)
			else:
				piece(q, r, col, rng.randf() * TAU)


## An awning of plain dyed cloth between four corners, sagging a little,
## each width of it faded its own way.
func awning(a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color) -> void:
	const N := 10
	for i in N:
		var u0 := float(i) / N
		var u1 := float(i + 1) / N
		var tone := col * (0.9 + 0.12 * sin(floorf(i / 3.0) * 2.7))
		for k in 4:
			var q: Array[Vector3] = []
			for e: Array in [[u0, k / 4.0], [u1, k / 4.0], [u1, (k + 1) / 4.0], [u0, (k + 1) / 4.0]]:
				var u: float = e[0]
				var v: float = e[1]
				q.append(a.lerp(b, u).lerp(d.lerp(c, u), v) + Vector3.DOWN * 0.09 * sin(u * PI) * sin(v * PI))
			_tri(q[0], q[1], q[2], tone)
			_tri(q[0], q[2], q[3], tone)


## The plain coloured things alone, for something carried.
func small_mesh() -> ArrayMesh:
	_st.generate_normals()
	var m := _st.commit()
	m.surface_set_material(0, RojanVillage.cloth_material())
	return m


## Everything as one node: wood, then colour.
func node(p_name: String) -> MeshInstance3D:
	var m := wood.mesh()
	if _any:
		_st.generate_normals()
		_st.commit(m)
		m.surface_set_material(m.get_surface_count() - 1, RojanVillage.cloth_material())
	var mi := MeshInstance3D.new()
	mi.name = p_name
	mi.mesh = m
	mi.visibility_range_end = float(Settings.phone_value(SEEN_PHONE, SEEN))
	if Settings.phone_value(true, false):
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi
