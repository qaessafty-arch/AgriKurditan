extends "res://world/history/era_things.gd".Turner
## The fourth drawer of EraThings: the 1830s. What stands in a gun foundry and
## a mint, field guns on wheels, flintlocks with and without a bayonet, the
## round tents of the sultan's new army.


## A heap of charcoal and the sacks it came in.
func _charcoal() -> void:
	lump("dark", Vector3(0, 0.12, 0), Vector3(1.15, 0.52, 0.95), 0.34, 7, 1.6)
	for i in 9:
		var a := i * 2.4
		box("dark", Vector3(cos(a) * (0.9 + 0.1 * (i % 3)), 0.05, sin(a) * 0.95), Vector3(0.14, 0.09, 0.10), Vector3(0.3, a, 0.2), 1.9)
	for i in 2:
		lump("sackcloth", Vector3(-1.35 + i * 0.1, 0.34, -0.3 + i * 0.72), Vector3(0.32, 0.40, 0.30), 0.16, 3 + i, 0.6)


## The pair of leather bellows that blow the furnace, their pipe toward +z.
func _bellows() -> void:
	for s: float in [-1.0, 1.0]:
		var c := Vector3(s * 0.42, 0.55, -0.3)
		for k in 5:
			box("hide", c + Vector3(0, 0.05 * k - 0.02, 0), Vector3(0.58 - 0.05 * (k % 2), 0.05, 1.05 - 0.05 * (k % 2)), Vector3(0.05 * k * s, 0, 0), 0.8 + 0.2 * (k % 2))
		box("timber", c + Vector3(0, -0.07, 0), Vector3(0.62, 0.05, 1.15))
		box("timber", c + Vector3(0, 0.27, -0.03), Vector3(0.62, 0.05, 1.2), Vector3(0.22 * s, 0, 0))
		bar("timber", c + Vector3(0, 0.40, -0.55), c + Vector3(0, 0.52, -1.2), 0.03, 0.025, 7)
		bar("iron", c + Vector3(0, -0.02, 0.5), Vector3(0, 0.42, 1.15), 0.05, 0.03, 8)
	for q: Vector2 in [Vector2(-0.75, -0.8), Vector2(0.75, -0.8), Vector2(-0.75, 0.2), Vector2(0.75, 0.2)]:
		bar("timber", Vector3(q.x, 0, q.y), Vector3(q.x, 0.5, q.y), 0.05, 0.05, 7)


func _anvil() -> void:
	bar("timber", Vector3.ZERO, Vector3(0, 0.52, 0), 0.25, 0.23, 14)
	box("iron", Vector3(0, 0.60, 0), Vector3(0.14, 0.14, 0.24))
	box("iron", Vector3(0, 0.71, 0.02), Vector3(0.17, 0.10, 0.40))
	bar("iron", Vector3(0, 0.71, 0.20), Vector3(0, 0.73, 0.42), 0.055, 0.012, 9)
	bar("timber", Vector3(0.05, 0.79, -0.32), Vector3(-0.02, 0.79, 0.08), 0.016, 0.016, 7)
	box("iron", Vector3(-0.03, 0.80, 0.11), Vector3(0.13, 0.07, 0.07))
	bar("iron", Vector3(0.32, 0, 0.2), Vector3(0.24, 0.62, 0.06), 0.012, 0.012, 6)
	bar("iron", Vector3(0.36, 0, 0.16), Vector3(0.26, 0.62, 0.10), 0.012, 0.012, 6)


## A bronze barrel without its carriage, along z, resting on the ground.
func _gun_barrel() -> void:
	bar("bronze", Vector3(0, 0.17, -0.85), Vector3(0, 0.17, 0.95), 0.155, 0.10, 20)
	for q: Vector2 in [Vector2(-0.85, 0.17), Vector2(-0.25, 0.150), Vector2(0.25, 0.135), Vector2(0.87, 0.128)]:
		bar("bronze", Vector3(0, 0.17, q.x), Vector3(0, 0.17, q.x + 0.06), q.y, q.y, 20, 0.85)
	ball("bronze", Vector3(0, 0.17, -0.95), Vector3(0.06, 0.06, 0.09))
	bar("dark", Vector3(0, 0.17, 0.945), Vector3(0, 0.17, 0.955), 0.058, 0.058, 14)
	bar("bronze", Vector3(-0.24, 0.17, -0.05), Vector3(0.24, 0.17, -0.05), 0.045, 0.045, 10)


## A field gun of the 1830s: a barrel on two tall spoked wheels and a trail.
func _field_gun() -> void:
	bar("bronze", Vector3(0, 0.98, -0.75), Vector3(0, 1.06, 1.05), 0.155, 0.10, 20)
	for q: Vector2 in [Vector2(-0.75, 0.17), Vector2(-0.15, 0.150), Vector2(0.35, 0.135), Vector2(0.97, 0.128)]:
		bar("bronze", Vector3(0, 0.98 + 0.0444 * (q.x + 0.75), q.x), Vector3(0, 0.983 + 0.0444 * (q.x + 0.75), q.x + 0.06), q.y, q.y, 20, 0.85)
	ball("bronze", Vector3(0, 0.975, -0.85), Vector3(0.06, 0.06, 0.09))
	bar("dark", Vector3(0, 1.06, 1.045), Vector3(0, 1.0605, 1.055), 0.058, 0.058, 14)
	for s: float in [-1.0, 1.0]:
		box("timber", Vector3(s * 0.24, 0.80, -0.30), Vector3(0.09, 0.26, 1.5), Vector3(-0.22, 0, 0))
		var hub := Vector3(s * 0.72, 0.66, 0)
		bar("timber", hub - Vector3(0.14, 0, 0), hub + Vector3(0.14, 0, 0), 0.10, 0.10, 12)
		bar("iron", hub + Vector3(s * 0.13, 0, 0), hub + Vector3(s * 0.15, 0, 0), 0.105, 0.105, 12)
		for k in 14:
			var a := TAU * k / 14.0
			var b := TAU * (k + 1) / 14.0
			var p := hub + Vector3(0, sin(a), cos(a)) * 0.62
			var q := hub + Vector3(0, sin(b), cos(b)) * 0.62
			box("timber", (p + q) * 0.5, Vector3(0.08, 0.09, p.distance_to(q) + 0.02), Vector3(-(a + b) * 0.5 - PI * 0.5, 0, 0), 0.85)
			box("iron", (p + q) * 0.5 + ((p + q) * 0.5 - hub).normalized() * 0.05, Vector3(0.085, 0.014, p.distance_to(q) + 0.03), Vector3(-(a + b) * 0.5 - PI * 0.5, 0, 0))
			if k % 2 == 0:
				bar("timber", hub, hub + Vector3(0, sin(a), cos(a)) * 0.60, 0.030, 0.024, 6)
	bar("iron", Vector3(-0.72, 0.66, 0), Vector3(0.72, 0.66, 0), 0.05, 0.05, 8)
	box("timber", Vector3(0, 0.42, -1.35), Vector3(0.22, 0.16, 1.7), Vector3(-0.34, 0, 0))
	bar("iron", Vector3(0, 0.12, -2.1), Vector3(0, 0.30, -2.16), 0.03, 0.03, 8)
	bar("timber", Vector3(0.45, 0.95, -0.9), Vector3(0.45, 0.98, 0.95), 0.018, 0.018, 7)             # the rammer
	ball("felt", Vector3(0.45, 0.98, 1.0), Vector3(0.05, 0.05, 0.09), 0.7)


## A screw press for coins: a beam across two posts, the screw and its arms.
func _coin_press() -> void:
	box("timber", Vector3(0, 0.36, 0), Vector3(0.9, 0.72, 0.62), Vector3.ZERO, 0.8)
	for s: float in [-1.0, 1.0]:
		box("iron", Vector3(s * 0.26, 1.02, 0), Vector3(0.09, 0.62, 0.12))
	box("iron", Vector3(0, 1.34, 0), Vector3(0.66, 0.14, 0.16))
	bar("iron", Vector3(0, 0.92, 0), Vector3(0, 1.72, 0), 0.032, 0.032, 10)
	box("iron", Vector3(0, 0.80, 0), Vector3(0.16, 0.14, 0.14))
	bar("iron", Vector3(-0.7, 1.70, 0), Vector3(0.7, 1.70, 0), 0.018, 0.018, 7)
	for s: float in [-1.0, 1.0]:
		ball("iron", Vector3(s * 0.7, 1.70, 0), Vector3.ONE * 0.07)
	for i in 7:
		bar("steel", Vector3(0.28 + 0.03 * (i % 3), 0.722 + i * 0.004, 0.20 - 0.03 * (i % 2)), Vector3(0.28 + 0.03 * (i % 3), 0.725 + i * 0.004, 0.20 - 0.03 * (i % 2)), 0.016, 0.016, 10)


## A workbench with shears, a scale and small hammers.
func _bench() -> void:
	box("timber", Vector3(0, 0.74, 0), Vector3(1.8, 0.07, 0.62))
	for x: float in [-0.8, 0.8]:
		for z: float in [-0.24, 0.24]:
			box("timber", Vector3(x, 0.36, z), Vector3(0.08, 0.72, 0.08))
	bar("brass", Vector3(-0.4, 0.78, 0), Vector3(-0.4, 1.12, 0), 0.010, 0.008, 7)
	bar("brass", Vector3(-0.62, 1.10, 0), Vector3(-0.18, 1.10, 0), 0.006, 0.006, 6)
	for s: float in [-1.0, 1.0]:
		bar("brass", Vector3(-0.4 + s * 0.22, 0.90, 0), Vector3(-0.4 + s * 0.22, 0.91, 0), 0.07, 0.075, 12)
		bar("rope", Vector3(-0.4 + s * 0.22, 0.91, 0), Vector3(-0.4 + s * 0.22, 1.10, 0), 0.003, 0.003, 4)
	bar("timber", Vector3(0.2, 0.79, -0.1), Vector3(0.42, 0.79, 0.04), 0.012, 0.012, 6)
	box("iron", Vector3(0.44, 0.80, 0.05), Vector3(0.09, 0.045, 0.045), Vector3(0, -0.6, 0))
	for i in 5:
		bar("steel", Vector3(0.62 + 0.05 * (i % 3), 0.776, -0.1 + 0.05 * i), Vector3(0.62 + 0.05 * (i % 3), 0.782, -0.1 + 0.05 * i), 0.018, 0.018, 10)


## Hanks of wool, dyed, hung on a rail.
func _dyed_wool() -> void:
	for s: float in [-0.7, 0.7]:
		bar("timber", Vector3(s, 0, 0), Vector3(s, 1.3, 0), 0.025, 0.02, 6)
	bar("timber", Vector3(-0.75, 1.28, 0), Vector3(0.75, 1.28, 0), 0.018, 0.018, 6)
	for i in 6:
		var key: String = ["red_cloth", "blue_cloth", "ochre_cloth"][i % 3]
		lump(key, Vector3(-0.55 + i * 0.22, 0.92, 0), Vector3(0.085, 0.36, 0.07), 0.25, i, 0.9 + 0.1 * (i % 2))


func _powder_flask() -> void:
	bar("hide", Vector3(0, 0.02, 0), Vector3(0, 0.10, 0.18), 0.05, 0.03, 9)
	bar("brass", Vector3(0, 0.10, 0.18), Vector3(0, 0.12, 0.24), 0.018, 0.010, 8)


# --- arms held in a hand, along z --------------------------------------------------

## The long gun of the hills: a slim barrel, a narrow butt, a flint in its lock.
func _flintlock() -> void:
	bar("iron", Vector3(0, 0.035, -0.30), Vector3(0, 0.038, 1.0), 0.013, 0.010, 8)
	box("walnut", Vector3(0, 0.012, 0.18), Vector3(0.032, 0.034, 1.1))
	box("walnut", Vector3(0, -0.014, -0.46), Vector3(0.032, 0.046, 0.34), Vector3(0.13, 0, 0))
	box("walnut", Vector3(0, -0.05, -0.66), Vector3(0.038, 0.115, 0.11), Vector3(0.13, 0, 0))
	box("steel", Vector3(0.020, 0.028, -0.28), Vector3(0.010, 0.036, 0.13))
	bar("steel", Vector3(0.022, 0.045, -0.32), Vector3(0.016, 0.088, -0.28), 0.006, 0.004, 6)
	box("steel", Vector3(0.016, 0.066, -0.235), Vector3(0.018, 0.034, 0.008), Vector3(0.3, 0, 0))
	bar("iron", Vector3(0, -0.02, -0.36), Vector3(0, -0.05, -0.33), 0.004)
	for i in 6:
		box("brass", Vector3(0, 0.022, -0.05 + i * 0.17), Vector3(0.036, 0.046, 0.014))


## The new army's musket: thicker, iron bands, and a long three-edged bayonet.
func _musket() -> void:
	bar("iron", Vector3(0, 0.038, -0.30), Vector3(0, 0.038, 0.86), 0.016, 0.013, 8)
	box("walnut", Vector3(0, 0.012, 0.10), Vector3(0.042, 0.042, 1.0))
	box("walnut", Vector3(0, -0.012, -0.48), Vector3(0.042, 0.062, 0.32), Vector3(0.11, 0, 0))
	box("walnut", Vector3(0, -0.05, -0.66), Vector3(0.048, 0.125, 0.14), Vector3(0.11, 0, 0))
	box("steel", Vector3(0.025, 0.030, -0.28), Vector3(0.010, 0.040, 0.14))
	bar("steel", Vector3(0.027, 0.048, -0.32), Vector3(0.018, 0.094, -0.28), 0.007, 0.005, 6)
	bar("iron", Vector3(0, -0.02, -0.38), Vector3(0, -0.055, -0.34), 0.005)
	for z: float in [0.02, 0.30, 0.56]:
		box("steel", Vector3(0, 0.022, z), Vector3(0.047, 0.056, 0.022))
	bar("hide", Vector3(0, -0.02, -0.5), Vector3(0, -0.02, 0.5), 0.007, 0.007, 5)
	bar("steel", Vector3(0.022, 0.038, 0.82), Vector3(0.022, 0.038, 0.90), 0.012, 0.012, 7)
	bar("steel", Vector3(0.026, 0.040, 0.88), Vector3(0.026, 0.044, 1.32), 0.010, 0.002, 3)


func _slung_flintlock() -> void:
	_slung("flintlock")


func _slung_musket() -> void:
	_slung("musket")


## A long gun across the back, on its strap.
func _slung(kind: String) -> void:
	var m := EraThings.make(kind)
	for s in m.mesh.get_surface_count():
		_g(EraThings.paint_of(m.mesh.surface_get_material(s))).add(m.mesh.surface_get_arrays(s), Transform3D(Basis(Vector3.BACK, -0.42) * Basis.from_euler(Vector3(-PI * 0.5, 0, 0)), Vector3(0, -0.10, -0.02)))
	m.free()
	bar("hide", Vector3(-0.20, -0.34, 0.03), Vector3(0.20, 0.24, 0.03), 0.012, 0.012, 6)


# --- a camp of the new army --------------------------------------------------------

## A round tent on one pole, its wall a hand high, laced shut but for the door.
func _bell_tent() -> void:
	const R := 2.3
	const N := 16
	for i in N:
		var a := TAU * i / N
		var b := TAU * (i + 1) / N
		if i == N / 4:
			continue                            # the door, toward +z
		var shade := 0.90 + 0.10 * sin(i * 2.6)
		_panel(Vector3(cos(a) * R, 0.0, sin(a) * R), Vector3(cos(b) * R, 0.0, sin(b) * R), Vector3(cos(b) * R, 0.45, sin(b) * R), Vector3(cos(a) * R, 0.45, sin(a) * R), shade * 0.92)
		var sag := 0.62
		_panel(Vector3(cos(a) * R, 0.45, sin(a) * R), Vector3(cos(b) * R, 0.45, sin(b) * R), Vector3(cos(b) * R * 0.46, 0.45 + 2.45 * 0.5 * sag * 1.45, sin(b) * R * 0.46), Vector3(cos(a) * R * 0.46, 0.45 + 2.45 * 0.5 * sag * 1.45, sin(a) * R * 0.46), shade)
		_panel(Vector3(cos(a) * R * 0.46, 0.45 + 2.45 * 0.5 * sag * 1.45, sin(a) * R * 0.46), Vector3(cos(b) * R * 0.46, 0.45 + 2.45 * 0.5 * sag * 1.45, sin(b) * R * 0.46), Vector3(cos(b) * 0.05, 2.95, sin(b) * 0.05), Vector3(cos(a) * 0.05, 2.95, sin(a) * 0.05), shade)
	bar("timber", Vector3.ZERO, Vector3(0, 3.1, 0), 0.04, 0.03, 6)
	for i in 8:
		var a := TAU * (i + 0.5) / 8.0
		bar("rope", Vector3(cos(a) * R, 0.5, sin(a) * R), Vector3(cos(a) * (R + 0.75), 0.0, sin(a) * (R + 0.75)), 0.008, 0.008, 4)


## Canvas of four corners, seen from both sides.
func _panel(a: Vector3, b: Vector3, c: Vector3, d: Vector3, shade: float) -> void:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var out := (d - a).cross(b - a).normalized()
	if out.dot(Vector3(a.x + b.x, 0.4, a.z + b.z)) < 0.0:
		out = -out
	for s: float in [1.0, -1.0]:
		for p: Vector3 in [a, b, c, d]:
			v.append(p)
			n.append(out * s)
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	var uv := PackedVector2Array()
	for p in v:
		uv.append(Vector2(atan2(p.z, p.x) * 2.0, p.y))
	arr[Mesh.ARRAY_TEX_UV] = uv
	var col := EraMason._tinted(8, Color(shade, shade, shade))
	for i in range(4, 8):
		col[i] = Color(shade, shade, shade) * 0.55
	arr[Mesh.ARRAY_COLOR] = col
	var front: Array = [0, 1, 2, 0, 2, 3, 4, 6, 5, 4, 7, 6] if (c - a).cross(b - a).dot(out) > 0.0 else [0, 2, 1, 0, 3, 2, 4, 5, 6, 4, 6, 7]
	arr[Mesh.ARRAY_INDEX] = PackedInt32Array(front)
	_g("canvas").add(arr, Transform3D.IDENTITY)
