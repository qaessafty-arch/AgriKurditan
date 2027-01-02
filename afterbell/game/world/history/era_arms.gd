extends "res://world/history/era_things.gd".Turner
## EraThings' arms and siege gear of about 1600: the matchlock, the bow and the
## blades, the shah's guns, their shot and powder, and what the diggers work
## behind.


## A matchlock with a long barrel and a slim stock, lying along z, muzzle at +z.
func _matchlock() -> void:
	bar("iron", Vector3(0, 0.035, -0.32), Vector3(0, 0.035, 0.86), 0.015, 0.011, 8)
	box("walnut", Vector3(0, 0.012, 0.10), Vector3(0.036, 0.036, 1.0))
	box("walnut", Vector3(0, -0.012, -0.50), Vector3(0.036, 0.055, 0.34), Vector3(0.10, 0, 0))
	box("walnut", Vector3(0, -0.04, -0.68), Vector3(0.042, 0.10, 0.10), Vector3(0.10, 0, 0))
	box("iron", Vector3(0.024, 0.03, -0.30), Vector3(0.01, 0.035, 0.12))
	bar("iron", Vector3(0.028, 0.05, -0.34), Vector3(0.012, 0.085, -0.28), 0.005)
	bar("iron", Vector3(0, -0.02, -0.38), Vector3(0, -0.05, -0.35), 0.004)
	for z: float in [0.0, 0.25, 0.5]:
		box("brass", Vector3(0, 0.022, z), Vector3(0.040, 0.05, 0.018))
	bar("rope", Vector3(0.03, 0.05, -0.34), Vector3(0.045, -0.10, -0.44), 0.005)


## A curved sabre in its scabbard's shape, lying along z.
func _spear() -> void:
	bar("timber", Vector3(0, -0.95, 0), Vector3(0, 1.15, 0), 0.016, 0.013, 8)
	bar("steel", Vector3(0, 1.13, 0), Vector3(0, 1.24, 0), 0.018, 0.022, 8)
	bar("steel", Vector3(0, 1.24, 0), Vector3(0, 1.48, 0), 0.026, 0.002, 4)


func _sabre() -> void:
	var last := Vector3(0, 0, 0.0)
	for i in range(1, 9):
		var t := i / 8.0
		var p := Vector3(0, -0.13 * t * t, 0.80 * t)
		box("steel", (last + p) * 0.5, Vector3(0.006, 0.034 * (1.0 - 0.6 * t * t), p.distance_to(last) + 0.01), Vector3(atan2(last.y - p.y, p.z - last.z), 0, 0))
		last = p
	box("brass", Vector3(0, 0, -0.01), Vector3(0.016, 0.12, 0.018))
	bar("hide", Vector3(0, 0.0, -0.02), Vector3(0, -0.02, -0.13), 0.013)
	ball("brass", Vector3(0, -0.03, -0.14), Vector3(0.018, 0.022, 0.018))


## A round shield of hide with five iron bosses, lying face up.
func _shield() -> void:
	for i in 5:
		var r0 := 0.30 * (1.0 - i / 5.0)
		var r1 := 0.30 * (1.0 - (i + 1) / 5.0)
		bar("hide", Vector3(0, 0.012 + 0.018 * i, 0), Vector3(0, 0.030 + 0.018 * i, 0), r0, maxf(r1, 0.03), 24, 0.85 + 0.05 * i)
	ball("iron", Vector3(0, 0.10, 0), Vector3(0.05, 0.03, 0.05))
	for k in 4:
		var a := PI * 0.25 + k * PI * 0.5
		ball("iron", Vector3(cos(a) * 0.16, 0.06, sin(a) * 0.16), Vector3(0.025, 0.016, 0.025))


## A short bow, unstrung line and all, standing.
func _bow() -> void:
	var pts: Array[Vector3] = [Vector3(0.05, -0.60, 0), Vector3(-0.05, -0.50, 0), Vector3(-0.14, -0.24, 0), Vector3(-0.09, 0, 0), Vector3(-0.14, 0.24, 0), Vector3(-0.05, 0.50, 0), Vector3(0.05, 0.60, 0)]
	for i in 6:
		bar("walnut", pts[i] + Vector3.UP * 0.6, pts[i + 1] + Vector3.UP * 0.6, 0.012, 0.012, 8)
	bar("rope", pts[0] + Vector3.UP * 0.6, pts[6] + Vector3.UP * 0.6, 0.002, 0.002, 4)


func _arrows() -> void:
	pot("hide", Vector3.ZERO, [Vector2(0.05, 0), Vector2(0.06, 0.3), Vector2(0.07, 0.55)], 10)
	for i in 9:
		var a := i * 2.4
		var p := Vector3(cos(a), 0, sin(a)) * 0.04
		bar("timber", p + Vector3.UP * 0.3, p * 1.4 + Vector3.UP * 0.80, 0.004, 0.004, 5)
		box("white_cloth", p * 1.38 + Vector3.UP * 0.75, Vector3(0.022, 0.09, 0.002), Vector3(0, a, 0))


## A bronze siege gun on its bed of beams, muzzle toward +z.
func _cannon() -> void:
	bar("bronze", Vector3(0, 0.95, -1.35), Vector3(0, 1.12, 1.55), 0.31, 0.215, 22)
	for q: Vector2 in [Vector2(-1.35, 0.35), Vector2(-0.55, 0.325), Vector2(0.35, 0.295), Vector2(1.46, 0.27)]:
		var y := 0.95 + 0.0586 * (q.x + 1.35)
		bar("bronze", Vector3(0, y, q.x), Vector3(0, y + 0.005, q.x + 0.09), q.y, q.y, 22, 0.85)
	ball("bronze", Vector3(0, 0.94, -1.46), Vector3(0.15, 0.15, 0.17))
	bar("dark", Vector3(0, 1.121, 1.552), Vector3(0, 1.122, 1.565), 0.125, 0.125, 18)
	bar("bronze", Vector3(-0.45, 1.0, -0.15), Vector3(0.45, 1.0, -0.15), 0.07, 0.07, 12)
	for s: float in [-1.0, 1.0]:
		box("timber", Vector3(s * 0.42, 0.62, -0.35), Vector3(0.17, 0.62, 2.5), Vector3(-0.05, 0, 0))
		box("timber", Vector3(s * 0.42, 0.16, -1.5), Vector3(0.2, 0.32, 0.9), Vector3(-0.18, 0, 0))
		for z: float in [0.45, -0.95]:
			bar("timber", Vector3(s * 0.55, 0.42, z), Vector3(s * 0.70, 0.42, z), 0.42, 0.42, 22, 0.82)
			bar("iron", Vector3(s * 0.545, 0.42, z), Vector3(s * 0.705, 0.42, z), 0.10, 0.10, 12)
			for k in 6:
				var a := TAU * k / 6.0
				box("iron", Vector3(s * 0.708, 0.42 + sin(a) * 0.25, z + cos(a) * 0.25), Vector3(0.012, 0.05, 0.24), Vector3(-a, 0, 0))
	for z: float in [0.45, -0.95]:
		bar("timber", Vector3(-0.6, 0.42, z), Vector3(0.6, 0.42, z), 0.075, 0.075, 10)
	box("timber", Vector3(0, 0.72, -1.2), Vector3(0.7, 0.14, 0.3))


func _shot_pile() -> void:
	for l in 3:
		var n := 3 - l
		for i in n:
			for j in n:
				ball("iron", Vector3((i - (n - 1) * 0.5) * 0.235, 0.115 + l * 0.165, (j - (n - 1) * 0.5) * 0.235), Vector3.ONE * 0.117)


func _powder_keg() -> void:
	pot("timber", Vector3.ZERO, [Vector2(0.17, 0.0), Vector2(0.21, 0.13), Vector2(0.22, 0.25), Vector2(0.21, 0.37), Vector2(0.17, 0.5)], 16)
	for y: float in [0.06, 0.18, 0.32, 0.44]:
		bar("iron", Vector3.UP * y, Vector3.UP * (y + 0.025), 0.222 - absf(y - 0.25) * 0.14, -1.0, 16)


## A wicker screen the diggers work behind, two metres high.
func _wicker_screen() -> void:
	for i in 7:
		bar("timber", Vector3(-1.05 + i * 0.35, 0, 0), Vector3(-1.05 + i * 0.35, 2.05, 0), 0.03, 0.022, 6)
	for j in 22:
		for i in 6:
			var s := 1.0 if (i + j) % 2 == 0 else -1.0
			box("wicker", Vector3(-0.875 + i * 0.35, 0.10 + j * 0.088, s * 0.028), Vector3(0.38, 0.075, 0.022), Vector3(0, s * 0.10, 0), 0.8 + 0.2 * float((i * 7 + j * 5) % 5) / 4.0)
	for s: float in [-0.8, 0.8]:
		bar("timber", Vector3(s, 1.5, 0), Vector3(s, 0, -1.1), 0.035, 0.035, 6)


## An earth-filled wicker basket. Many stand together, so it is a light shape.
func _gabion() -> void:
	for j in 4:
		var r := 0.47 if j % 2 == 0 else 0.45
		bar("wicker", Vector3(0, j * 0.28, 0), Vector3(0, (j + 1) * 0.28, 0), r, r + 0.01, 10, 0.78 + 0.22 * float(j % 2))
	for k in 5:
		var a := TAU * k / 5.0
		box("timber", Vector3(cos(a) * 0.47, 0.64, sin(a) * 0.47), Vector3(0.035, 1.28, 0.035))
	bar("hide", Vector3(0, 1.1, 0), Vector3(0, 1.2, 0), 0.44, 0.15, 9, 1.1)


func _pick() -> void:
	bar("timber", Vector3.ZERO, Vector3(0, 0.95, 0), 0.018)
	box("iron", Vector3(0, 0.92, 0.12), Vector3(0.03, 0.035, 0.26), Vector3(0.18, 0, 0))
	box("iron", Vector3(0, 0.92, -0.12), Vector3(0.05, 0.02, 0.24), Vector3(-0.18, 0, 0))


## An ash stick with a cord-bound grip, for practice, lying along z.
func _practice_stick() -> void:
	bar("timber", Vector3(0, 0, -0.14), Vector3(0, 0, 0.78), 0.016, 0.014, 8)
	bar("rope", Vector3(0, 0, -0.10), Vector3(0, 0, 0.02), 0.019, 0.019, 8)


## A spear as it is held to fight with: along z, the hand near its middle.
func _levelled_spear() -> void:
	bar("timber", Vector3(0, 0, -0.75), Vector3(0, 0, 1.15), 0.016, 0.013, 8)
	bar("steel", Vector3(0, 0, 1.13), Vector3(0, 0, 1.24), 0.018, 0.022, 8)
	bar("steel", Vector3(0, 0, 1.24), Vector3(0, 0, 1.48), 0.026, 0.002, 4)
