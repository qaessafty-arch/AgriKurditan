extends "res://world/history/era_things.gd".Turner
## More of EraThings' things, put together out of its first ones: what is
## slung on a back, the rack of arms by a gate, a mule's pack, the grain pits,
## the ladle, the tents of the camp. EraThings.make() asks here for what it has not got itself.


## All of another thing, laid at `xf`.
func _lay(kind: String, xf: Transform3D) -> void:
	var m := EraThings.make(kind)
	for s in m.mesh.get_surface_count():
		_g(EraThings.paint_of(m.mesh.surface_get_material(s))).add(m.mesh.surface_get_arrays(s), xf)
	m.free()


static func _turned(turn: Vector3, at: Vector3, tilt := 0.0) -> Transform3D:
	return Transform3D(Basis(Vector3.BACK, tilt) * Basis.from_euler(turn), at)


## A matchlock across the back, muzzle up over the left shoulder.
func _slung_matchlock() -> void:
	_lay("matchlock", _turned(Vector3(-PI * 0.5, 0, 0), Vector3(0, -0.10, -0.02), -0.42))
	bar("hide", Vector3(-0.20, -0.34, 0.03), Vector3(0.20, 0.24, 0.03), 0.012, 0.012, 6)


## A bow and its arrows across the back.
func _slung_bow() -> void:
	_lay("bow", _turned(Vector3(0, PI, 0), Vector3(-0.16, -0.62, -0.01), 0.30))
	_lay("arrows", _turned(Vector3.ZERO, Vector3(-0.12, -0.42, -0.06), -0.34))


## The round shield on the back.
func _slung_shield() -> void:
	_lay("shield", _turned(Vector3(-PI * 0.5, 0, 0), Vector3(0, -0.06, -0.02)))


## Arms ready to hand, leaning on a rail.
func _arms_rack() -> void:
	for s: float in [-1.15, 1.15]:
		for d: float in [-1.0, 1.0]:
			bar("timber", Vector3(s, 0, d * 0.24), Vector3(s, 1.06, 0), 0.032, 0.028, 7)
	bar("timber", Vector3(-1.28, 1.04, 0), Vector3(1.28, 1.04, 0), 0.035, 0.035, 8)
	for i in 4:
		_lay("matchlock", _turned(Vector3(-PI * 0.5 + 0.20, 0, 0), Vector3(-1.0 + i * 0.24, 0.74, 0.16), 0.03 * sin(i * 2.0)))
	for i in 2:
		_lay("bow", _turned(Vector3(-0.2, 0.5, 0), Vector3(0.10 + i * 0.22, 0.02, 0.24)))
	_lay("arrows", _turned(Vector3(-0.2, 0, 0), Vector3(0.56, 0.0, 0.24)))
	_lay("shield", _turned(Vector3(PI * 0.5 - 0.25, 0, 0), Vector3(0.86, 0.32, 0.22)))
	_lay("shield", _turned(Vector3(PI * 0.5 - 0.35, 0, 0), Vector3(0.80, 0.30, 0.36), 0.2))
	for i in 2:
		_lay("sabre", _turned(Vector3(PI * 0.5, 0, 0), Vector3(-0.1 + i * 0.16, 1.02, -0.06)))


## Two panniers and a rolled mat over a felt cloth; the origin is on the spine.
func _mule_pack() -> void:
	# the cloth lies over the back and hangs down past the girth
	for i in 13:
		var k := i - 6
		var a := clampf(k * 0.36, -1.5, 1.5)
		var hang := maxf(absf(k) - 4.0, 0.0) * 0.125
		box("felt", Vector3(sin(a) * 0.31, cos(a) * 0.30 - 0.265 - hang, 0), Vector3(0.165, 0.02, 0.86), Vector3(0, 0, -a), 0.60 + 0.05 * (i % 3))
	for z: float in [-0.20, 0.20]:
		bar("timber", Vector3(-0.24, -0.03, z), Vector3(0.05, 0.17, z), 0.024, 0.02, 6)
		bar("timber", Vector3(0.24, -0.03, z), Vector3(-0.05, 0.17, z), 0.024, 0.02, 6)
	for s: float in [-1.0, 1.0]:
		var c := Vector3(s * 0.45, -0.52, 0)
		for j in 5:
			bar("wicker", c + Vector3.UP * (j * 0.10), c + Vector3.UP * ((j + 1) * 0.10), 0.17 + 0.012 * j, 0.175 + 0.012 * j, 12, 0.8 + 0.2 * (j % 2))
		ball("canvas", c + Vector3(0, 0.50, 0), Vector3(0.20, 0.10, 0.20), 0.9)
		bar("rope", Vector3(s * 0.05, 0.15, 0.14), c + Vector3(0, 0.48, 0.14), 0.009, 0.009, 5)
		bar("rope", Vector3(s * 0.05, 0.15, -0.14), c + Vector3(0, 0.48, -0.14), 0.009, 0.009, 5)
	bar("felt", Vector3(0, 0.15, -0.36), Vector3(0, 0.15, 0.36), 0.105, 0.105, 12, 0.7)
	for z: float in [-0.22, 0.22]:
		bar("rope", Vector3(0, 0.15, z), Vector3(0, 0.15, z + 0.02), 0.11, 0.11, 12)
	bar("rope", Vector3(-0.27, -0.62, 0.05), Vector3(0.27, -0.62, 0.05), 0.012, 0.012, 5)


## A halter of rope and hide round the nose and behind the ears, placed on the
## horse's head as it stands at rest.
func _halter() -> void:
	for ring: Array in [[Vector3(0, 1.545, 1.045), 0.088, 0.075, -0.75], [Vector3(0, 1.70, 0.885), 0.098, 0.150, -0.55]]:
		var last := Vector3.INF
		for i in 17:
			var a := TAU * i / 16.0
			var p := (ring[0] as Vector3) + Basis(Vector3.RIGHT, ring[3]) * Vector3(cos(a) * float(ring[1]), 0.0, sin(a) * float(ring[2]))
			if last != Vector3.INF:
				bar("hide", last, p, 0.0085, 0.0085, 5)
			last = p
	for s: float in [-1.0, 1.0]:
		bar("hide", Vector3(s * 0.090, 1.56, 1.04), Vector3(s * 0.100, 1.70, 0.90), 0.008, 0.008, 5)


## A high-pommelled wooden saddle on a red felt, with its stirrup leathers;
## the origin is on the spine.
func _high_saddle() -> void:
	for i in 13:
		var k := i - 6
		var a := clampf(k * 0.36, -1.5, 1.5)
		var hang := maxf(absf(k) - 4.0, 0.0) * 0.125
		var c := Vector3(sin(a) * 0.31, cos(a) * 0.30 - 0.265 - hang, -0.04)
		box("red_cloth", c, Vector3(0.165, 0.02, 0.74), Vector3(0, 0, -a), 0.9)
		if absi(k) == 6:
			box("ochre_cloth", c - Vector3(0, 0.055, 0), Vector3(0.03, 0.024, 0.745), Vector3(0, 0, -a))
	for i in 7:
		var a := (i - 3) * 0.34
		box("walnut", Vector3(sin(a) * 0.20, cos(a) * 0.20 - 0.105, 0), Vector3(0.075, 0.035, 0.44), Vector3(0, 0, -a), 0.9)
		box("walnut", Vector3(sin(a) * 0.17, cos(a) * 0.22 - 0.06, 0.21), Vector3(0.075, 0.10, 0.04), Vector3(0.25, 0, -a))
		box("walnut", Vector3(sin(a) * 0.19, cos(a) * 0.21 - 0.06, -0.21), Vector3(0.08, 0.09, 0.04), Vector3(-0.35, 0, -a))
	bar("walnut", Vector3(0, 0.18, 0.215), Vector3(0, 0.27, 0.25), 0.026, 0.02, 8)
	for s: float in [-1.0, 1.0]:
		bar("hide", Vector3(s * 0.27, 0.0, 0.05), Vector3(s * 0.345, -0.64, 0.05), 0.012, 0.012, 5)
		bar("iron", Vector3(s * 0.345, -0.64, 0.05), Vector3(s * 0.345, -0.74, 0.12), 0.007, 0.007, 5)
		bar("iron", Vector3(s * 0.345, -0.64, 0.05), Vector3(s * 0.345, -0.74, -0.02), 0.007, 0.007, 5)
		box("iron", Vector3(s * 0.345, -0.745, 0.05), Vector3(0.075, 0.012, 0.15))
		box("red_cloth", Vector3(s * 0.29, -0.20, -0.50), Vector3(0.10, 0.32, 0.27), Vector3(0, 0, s * 0.25), 0.8)
		box("ochre_cloth", Vector3(s * 0.342, -0.187, -0.50), Vector3(0.006, 0.05, 0.27), Vector3(0, 0, s * 0.25))
	bar("red_cloth", Vector3(0, -0.02, -0.64), Vector3(0, -0.02, -0.37), 0.085, 0.085, 10, 0.8)


## A storage pit's mouth: a clay collar, grain not far down, its flat stone
## drawn half aside and a wooden scoop.
func _grain_pit() -> void:
	var n := 20
	for i in n:
		var a := TAU * i / n
		box("clay", Vector3(cos(a) * 0.62, 0.07, sin(a) * 0.62), Vector3(0.20, 0.20, 0.21), Vector3(0, -a, 0.1 * sin(i * 2.0)), 0.85 + 0.12 * sin(i * 1.7))
	bar("dark", Vector3(0, 0.0, 0), Vector3(0, 0.045, 0), 0.60, 0.60, 20)
	bar("straw", Vector3(0, 0.03, 0), Vector3(0, 0.075, 0), 0.54, 0.30, 18)
	bar("pale_stone", Vector3(0.52, 0.165, 0.14), Vector3(0.50, 0.235, 0.14), 0.56, 0.52, 9, 0.9)
	box("timber", Vector3(-0.20, 0.115, 0.12), Vector3(0.11, 0.05, 0.17), Vector3(0.1, 0.6, 0))
	bar("timber", Vector3(-0.15, 0.13, 0.19), Vector3(-0.02, 0.21, 0.40), 0.014, 0.014, 6)


## A long wooden ladle, hooked on the rim it hangs from (the origin).
func _ladle() -> void:
	bar("walnut", Vector3(0, -0.24, 0), Vector3(0.02, 0.10, 0.015), 0.010, 0.012, 7)
	bar("walnut", Vector3(0.02, 0.10, 0.015), Vector3(0.02, 0.115, -0.035), 0.011, 0.009, 7)
	ball("walnut", Vector3(0, -0.26, 0.035), Vector3(0.052, 0.036, 0.052), 0.9)
	bar("dark", Vector3(0, -0.232, 0.035), Vector3(0, -0.226, 0.035), 0.042, 0.042, 12)


# --- the camp -------------------------------------------------------------------

## A soldier's ridge tent.
func _tent() -> void:
	for s: float in [-1.0, 1.0]:
		box("canvas", Vector3(s * 0.72, 0.84, 0), Vector3(0.02, 2.2, 3.4), Vector3(0, 0, s * 0.70), 1.0 if s > 0.0 else 0.92)
	for z: float in [-1.68, 1.68]:
		bar("timber", Vector3(0, 0, z), Vector3(0, 1.75, z), 0.04)
	box("canvas", Vector3(0, 0.55, -1.66), Vector3(1.5, 1.1, 0.02), Vector3.ZERO, 0.8)
	box("canvas", Vector3(0, 1.2, -1.66), Vector3(0.6, 0.5, 0.02), Vector3.ZERO, 0.8)
	bar("timber", Vector3(0, 1.72, -1.75), Vector3(0, 1.72, 1.75), 0.03)


## A black goat-hair tent, one long side open, as the herders pitch.
func _black_tent() -> void:
	for i in 3:
		var x := -2.6 + i * 2.6
		bar("timber", Vector3(x, 0, 0), Vector3(x, 2.1, 0), 0.05)
		bar("timber", Vector3(x, 0, 1.9), Vector3(x, 1.6, 1.9), 0.04)
	box("goathair", Vector3(0, 1.86, 0.95), Vector3(6.0, 0.03, 2.05), Vector3(0.25, 0, 0))
	box("goathair", Vector3(0, 1.30, -0.98), Vector3(6.0, 0.03, 2.55), Vector3(-0.70, 0, 0), 0.9)
	for s: float in [-1.0, 1.0]:
		box("goathair", Vector3(s * 3.0, 0.85, 0.3), Vector3(0.03, 1.7, 2.8), Vector3(0, 0, s * 0.08), 0.85)
	for i in 5:
		bar("rope", Vector3(-2.8 + i * 1.4, 1.62, 1.95), Vector3(-3.2 + i * 1.6, 0, 3.6), 0.012, 0.012, 4)


func _banner() -> void:
	bar("timber", Vector3.ZERO, Vector3(0, 4.4, 0), 0.03, 0.022, 8)
	for i in 6:
		box("ochre_cloth", Vector3(0.12 + i * 0.19, 3.85 - i * 0.03, 0.05 * sin(i * 1.3)), Vector3(0.20, 0.72 - i * 0.075, 0.012), Vector3(0, 0.25 * cos(i * 1.3), 0))
	ball("brass", Vector3(0, 4.45, 0), Vector3(0.05, 0.09, 0.05))


func _casting_mould() -> void:
	bar("clay", Vector3(0, 0, 0), Vector3(0, 1.5, 0), 0.52, 0.44, 18, 0.8)
	for y: float in [0.25, 0.7, 1.15]:
		bar("iron", Vector3(0, y, 0), Vector3(0, y + 0.05, 0), 0.52 - y * 0.05, -1.0, 18)
	bar("dark", Vector3(0, 1.49, 0), Vector3(0, 1.505, 0), 0.20)


func _bronze_ingots() -> void:
	for l in 3:
		for i in 4 - l:
			box("bronze", Vector3((i - (3 - l) * 0.5) * 0.24, 0.06 + l * 0.11, 0), Vector3(0.21, 0.10, 0.55), Vector3(0, 0.05 * i, 0), 0.8 + 0.1 * i)


func _saddle_bag() -> void:
	for s: float in [-1.0, 1.0]:
		box("red_cloth", Vector3(s * 0.28, 0.20, 0), Vector3(0.20, 0.40, 0.42))
		box("ochre_cloth", Vector3(s * 0.385, 0.20, 0), Vector3(0.006, 0.05, 0.40))
	box("red_cloth", Vector3(0, 0.40, 0), Vector3(0.56, 0.02, 0.42))


func _open_book() -> void:
	for s: float in [-1.0, 1.0]:
		box("hide", Vector3(s * 0.11, 0.012, 0), Vector3(0.22, 0.012, 0.30), Vector3(0, 0, s * 0.08))
		box("parchment", Vector3(s * 0.105, 0.032, 0), Vector3(0.20, 0.03, 0.28), Vector3(0, 0, s * 0.10))
		for i in 9:
			box("dark", Vector3(s * 0.105, 0.051 + 0.0105, -0.10 + i * 0.024), Vector3(0.14 - 0.03 * (i % 3), 0.001, 0.004), Vector3(0, 0, s * 0.10))
