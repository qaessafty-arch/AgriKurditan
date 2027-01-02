extends "res://world/history/era_things.gd".Turner
## The drawer of EraThings for 1991: what stands on a mosque's roof and in a
## tea house of the town, a tank, a tractor with everything a family owns on its
## trailer, a helicopter, shelters of plastic sheet, boxes that fell from
## aeroplanes, and the papers of an office nobody left of his own will. No
## maker's shape, badge, flag or writing is copied.


# --- the town ------------------------------------------------------------------------

## Two grey horns on a pipe, back to back, and their wire.
func _loudspeakers() -> void:
	bar("iron", Vector3.ZERO, Vector3(0, 1.5, 0), 0.03, 0.03, 8)
	for s: float in [-1.0, 1.0]:
		bar("grey_iron", Vector3(0, 1.34, s * 0.10), Vector3(0, 1.34, s * 0.24), 0.075, 0.055, 12)
		for k in 5:
			var a := k / 5.0
			var b := (k + 1) / 5.0
			bar("grey_iron", Vector3(0, 1.34, s * (0.24 + a * 0.36)), Vector3(0, 1.34, s * (0.24 + b * 0.36)), 0.05 + 0.20 * a * a, 0.05 + 0.20 * b * b, 18, 1.2)
		bar("dark", Vector3(0, 1.34, s * 0.598), Vector3(0, 1.34, s * 0.602), 0.235, 0.235, 18, 1.6)
	bar("dark", Vector3(0.03, 1.3, 0), Vector3(0.05, 0.0, 0.02), 0.006, 0.006, 5)


## An amplifier, a microphone on a bent neck, and the wires that lead up.
func _amplifier() -> void:
	box("grey_iron", Vector3(0, 0.09, 0), Vector3(0.44, 0.17, 0.28))
	box("iron", Vector3(0, 0.09, 0.142), Vector3(0.42, 0.15, 0.006), Vector3.ZERO, 0.7)
	for i in 4:
		bar("steel", Vector3(-0.15 + i * 0.08, 0.07, 0.145), Vector3(-0.15 + i * 0.08, 0.07, 0.165), 0.018, 0.016, 10)
	ball("ember", Vector3(0.17, 0.12, 0.147), Vector3(0.008, 0.008, 0.006), 3.0)
	var was := Vector3(0.36, 0.0, 0.08)
	bar("iron", was, was + Vector3.UP * 0.02, 0.06, 0.05, 12)
	for k in 6:
		var next := Vector3(0.36 - 0.012 * k * k * 0.5, 0.02 + (k + 1) * 0.055, 0.08 + 0.006 * k * k)
		bar("steel", was, next, 0.008, 0.008, 6)
		was = next
	ball("dark", was + Vector3(-0.01, 0.02, 0.02), Vector3(0.026, 0.034, 0.026), 2.0)


## A radio with a cassette in it, a handle, two speakers and a long aerial.
func _cassette_radio() -> void:
	box("dark", Vector3(0, 0.13, 0), Vector3(0.46, 0.25, 0.11), Vector3.ZERO, 2.2)
	for s: float in [-0.145, 0.145]:
		bar("iron", Vector3(s, 0.12, 0.055), Vector3(s, 0.12, 0.062), 0.082, 0.080, 16)
		bar("dark", Vector3(s, 0.12, 0.062), Vector3(s, 0.12, 0.065), 0.068, 0.066, 16, 1.5)
	box("steel", Vector3(0, 0.10, 0.056), Vector3(0.11, 0.075, 0.008))
	box("pane", Vector3(0, 0.10, 0.061), Vector3(0.09, 0.05, 0.004))
	box("white_cloth", Vector3(0, 0.215, 0.056), Vector3(0.40, 0.03, 0.004))
	box("red_cloth", Vector3(0.05, 0.215, 0.059), Vector3(0.004, 0.028, 0.003))
	for s: float in [-0.2, 0.2]:
		box("steel", Vector3(s, 0.28, -0.01), Vector3(0.014, 0.07, 0.014))
	box("steel", Vector3(0, 0.318, -0.01), Vector3(0.414, 0.014, 0.018))
	bar("steel", Vector3(0.2, 0.25, -0.04), Vector3(0.52, 0.86, -0.06), 0.004, 0.002, 5)


## A stall's table as it stands in a market, painted green once.
func _market_table() -> void:
	box("timber", Vector3(0, 0.78, 0), Vector3(1.9, 0.05, 0.95))
	for x: float in [-0.85, 0.85]:
		for z: float in [-0.38, 0.38]:
			box("green_iron", Vector3(x, 0.38, z), Vector3(0.06, 0.76, 0.06))
	for z: float in [-0.46, 0.46]:
		box("green_iron", Vector3(0, 0.72, z), Vector3(1.88, 0.12, 0.03))


## The same, on its side: a wall one can lie behind.
func _table_down() -> void:
	box("timber", Vector3(0, 0.48, 0), Vector3(1.9, 0.95, 0.055), Vector3(0.10, 0, 0))
	for x: float in [-0.85, 0.85]:
		for y: float in [0.14, 0.86]:
			box("green_iron", Vector3(x, y, -0.42), Vector3(0.06, 0.06, 0.76), Vector3(0.10, 0, 0))


## Three oil drums, one of them over.
func _oil_barrels() -> void:
	for d: Array in [[Vector3(-0.42, 0, 0), "blue_iron"], [Vector3(0.24, 0, 0.14), "brown_iron"]]:
		var p: Vector3 = d[0]
		bar(d[1], p, p + Vector3.UP * 0.88, 0.29, 0.29, 18)
		for y: float in [0.01, 0.30, 0.58, 0.87]:
			bar(d[1], p + Vector3.UP * (y - 0.012), p + Vector3.UP * (y + 0.012), 0.302, 0.302, 18, 1.15)
		bar("iron", p + Vector3.UP * 0.872, p + Vector3.UP * 0.885, 0.27, 0.27, 16)
	bar("grey_iron", Vector3(1.0, 0.29, -0.35), Vector3(1.0, 0.29, 0.53), 0.29, 0.29, 18)
	for z: float in [-0.34, -0.06, 0.24, 0.52]:
		bar("grey_iron", Vector3(1.0, 0.29, z - 0.012), Vector3(1.0, 0.29, z + 0.012), 0.302, 0.302, 18, 1.2)


## Worn tyres thrown on a heap.
func _tyres() -> void:
	for t: Array in [[Vector3(0, 0.1, 0), 0.0], [Vector3(0.1, 0.3, 0.05), 0.06], [Vector3(-0.05, 0.5, 0.02), -0.05], [Vector3(0.85, 0.1, 0.2), 0.0], [Vector3(0.78, 0.3, 0.14), 0.1]]:
		for k in 14:
			var a := TAU * k / 14.0
			var b := TAU * (k + 1) / 14.0
			var at: Vector3 = t[0]
			bar("rubber", at + Vector3(cos(a) * 0.27, sin(a) * float(t[1]), sin(a) * 0.27), at + Vector3(cos(b) * 0.27, sin(b) * float(t[1]), sin(b) * 0.27), 0.10, 0.10, 8, 1.3)


## The rifle of those years on somebody's back.
func _slung_automatic() -> void:
	# made of few parts: on a back, never in a hand, and a street has a dozen of them
	var turn := Vector3(0, 0, PI * 0.5 - 0.42)
	var b := Basis.from_euler(turn)
	var at := func(x: float, y: float, z := 0.0) -> Vector3: return b * Vector3(x, y, z) + Vector3(0, -0.04, -0.02)
	box("iron", at.call(0.02, 0.0), Vector3(0.26, 0.062, 0.036), turn)
	box("iron", at.call(0.01, 0.036), Vector3(0.22, 0.016, 0.030), turn)
	box("walnut", at.call(-0.245, -0.022), Vector3(0.27, 0.060, 0.036), turn + Vector3(0, 0, 0.07))
	box("iron", at.call(-0.383, -0.032), Vector3(0.010, 0.082, 0.036), turn)
	box("walnut", at.call(-0.085, -0.072), Vector3(0.034, 0.095, 0.030), turn + Vector3(0, 0, -0.35))
	box("walnut", at.call(0.235, -0.006), Vector3(0.17, 0.046, 0.042), turn)
	box("walnut", at.call(0.235, 0.032), Vector3(0.15, 0.024, 0.030), turn)
	bar("iron", at.call(0.14, 0.002), at.call(0.47, 0.002), 0.009, 0.008, 8)
	bar("iron", at.call(0.30, 0.030), at.call(0.36, 0.022), 0.009, 0.009, 8)
	box("iron", at.call(0.435, 0.026), Vector3(0.016, 0.050, 0.010), turn)
	for i in 4:                       # the bent magazine
		box("iron", at.call(0.072 + 0.006 * i * i, -0.052 - 0.042 * i), Vector3(0.062, 0.046, 0.026), turn + Vector3(0, 0, 0.14 * i))
	bar("hide", Vector3(-0.17, -0.32, 0.03), Vector3(0.18, 0.24, 0.03), 0.011, 0.011, 6)


# --- an office that kept lists ------------------------------------------------------------

## A cabinet of sheet iron, a drawer pulled out, folders hanging from it.
func _file_cabinet() -> void:
	box("grey_iron", Vector3(0, 0.66, 0), Vector3(0.48, 1.32, 0.60), Vector3.ZERO, 0.9)
	for i in 4:
		var out := 0.36 if i == 2 else 0.0
		box("grey_iron", Vector3(0, 0.17 + i * 0.325, 0.305 + out), Vector3(0.45, 0.30, 0.02), Vector3.ZERO, 1.05)
		box("steel", Vector3(0, 0.22 + i * 0.325, 0.325 + out), Vector3(0.12, 0.02, 0.02))
		box("white_cloth", Vector3(0, 0.13 + i * 0.325, 0.318 + out), Vector3(0.09, 0.04, 0.004))
	for k in 9:
		box("parchment", Vector3(0, 0.80, 0.34 + k * 0.034), Vector3(0.38, 0.24 + 0.02 * sin(k * 3.0), 0.012), Vector3(0.10 * sin(k * 2.0), 0, 0), 0.82 + 0.12 * sin(k * 5.0))


## Folders and loose sheets fallen over one another.
func _scattered_papers() -> void:
	for k in 22:
		var a := k * 2.4
		var r := 0.10 + 0.075 * sqrt(k) * 2.0
		box("white_cloth" if k % 3 else "parchment", Vector3(cos(a) * r, 0.006 + 0.004 * (k % 5), sin(a) * r), Vector3(0.23, 0.005, 0.32), Vector3(0.03 * sin(k * 1.3), a * 1.7, 0.03 * cos(k)), 1.16 + 0.14 * sin(k * 3.1))
	for k in 5:
		box("white_cloth", Vector3(0.1, 0.03 + k * 0.035, -0.1), Vector3(0.25, 0.032, 0.34), Vector3(0, 0.2 * sin(k * 2.0), 0), 0.95 + 0.06 * k)


func _desk() -> void:
	box("walnut", Vector3(0, 0.75, 0), Vector3(1.5, 0.04, 0.75), Vector3.ZERO, 1.3)
	for s: float in [-0.56, 0.56]:
		box("grey_iron", Vector3(s, 0.37, 0), Vector3(0.36, 0.72, 0.68), Vector3.ZERO, 0.8)
	box("grey_iron", Vector3(0, 0.45, -0.33), Vector3(0.8, 0.55, 0.02), Vector3.ZERO, 0.75)
	box("parchment", Vector3(-0.2, 0.777, 0.06), Vector3(0.24, 0.014, 0.33), Vector3(0, 0.2, 0))
	bar("dark", Vector3(0.48, 0.83, 0.02), Vector3(0.48, 0.83, 0.20), 0.022, 0.022, 8, 2.0)
	box("dark", Vector3(0.48, 0.80, 0.11), Vector3(0.18, 0.07, 0.17), Vector3.ZERO, 2.0)


## Shoes, some of them in pairs. Nobody came back for them.
func _shoes() -> void:
	for k in 11:
		var p := Vector3(-0.5 + (k % 6) * 0.20 + 0.03 * sin(k * 5.0), 0.0, 0.16 * (k / 6) + 0.02 * cos(k * 3.0))
		var turn := 0.3 * sin(k * 2.3)
		var key := "hide" if k % 3 else "dark"
		box(key, p + Vector3(0, 0.016, 0), Vector3(0.085, 0.03, 0.26), Vector3(0, turn, 0), 0.9)
		ball(key, p + Basis(Vector3.UP, turn) * Vector3(0, 0.045, 0.07), Vector3(0.044, 0.036, 0.07), 1.2)
		box(key, p + Basis(Vector3.UP, turn) * Vector3(0, 0.06, -0.07), Vector3(0.075, 0.07, 0.11), Vector3(0, turn, 0), 1.0)


# --- an army ----------------------------------------------------------------------------

## A tank of the kind half the armies of the world had: a low turned turret
## with a long gun, five wheels a side. +z is forward.
func _tank() -> void:
	for s: float in [-1.0, 1.0]:
		for k in 5:
			var z := -2.05 + k * 1.0 + (0.16 if k > 0 else 0.0)
			bar("olive", Vector3(s * 1.08, 0.44, z), Vector3(s * 1.62, 0.44, z), 0.40, 0.40, 18, 0.9)
			bar("iron", Vector3(s * 1.60, 0.44, z), Vector3(s * 1.66, 0.44, z), 0.14, 0.12, 10)
		for e: Array in [[2.78, 0.60, 0.30], [-2.86, 0.62, 0.33]]:
			bar("olive", Vector3(s * 1.10, e[1], e[0]), Vector3(s * 1.60, e[1], e[0]), e[2], e[2], 14, 0.8)
		# the track, plate by plate
		for k in 26:
			var t := k / 26.0
			box("iron", Vector3(s * 1.35, 0.035, lerpf(-2.5, 2.4, t)), Vector3(0.58, 0.06, 0.17), Vector3.ZERO, 0.6)
			box("iron", Vector3(s * 1.35, 0.92 - 0.05 * sin(t * PI * 4.0) * sin(t * PI * 4.0), lerpf(-2.85, 2.75, t)), Vector3(0.58, 0.05, 0.19), Vector3.ZERO, 0.6)
		for k in 4:
			box("iron", Vector3(s * 1.35, 0.16 + k * 0.2, 2.62 + 0.13 * k), Vector3(0.58, 0.06, 0.19), Vector3(-0.95, 0, 0), 0.6)
			box("iron", Vector3(s * 1.35, 0.16 + k * 0.2, -2.68 - 0.12 * k), Vector3(0.58, 0.06, 0.19), Vector3(0.95, 0, 0), 0.6)
		box("olive", Vector3(s * 1.38, 1.02, -0.05), Vector3(0.66, 0.035, 6.2), Vector3.ZERO, 0.95)
		for z: float in [-1.9, -0.6, 0.9]:
			box("olive", Vector3(s * 1.42, 1.15, z), Vector3(0.46, 0.22, 0.95), Vector3.ZERO, 0.9)
	box("olive", Vector3(0, 0.78, -0.2), Vector3(2.1, 0.62, 5.5), Vector3.ZERO, 0.92)
	box("olive", Vector3(0, 0.86, 2.74), Vector3(2.1, 0.07, 1.05), Vector3(0.52, 0, 0), 1.05)
	box("olive", Vector3(0, 0.52, 2.80), Vector3(2.1, 0.07, 0.85), Vector3(-0.85, 0, 0), 0.75)
	box("olive", Vector3(0, 1.10, -2.0), Vector3(2.0, 0.05, 1.7), Vector3.ZERO, 0.85)
	for i in 6:
		box("dark", Vector3(0, 1.13, -2.7 + i * 0.2), Vector3(1.5, 0.02, 0.06))
	# the turret
	for k in 4:
		var t := k / 4.0
		var u := (k + 1) / 4.0
		bar("olive", Vector3(0, 1.10 + 0.62 * sin(t * PI * 0.5), 0.35), Vector3(0, 1.10 + 0.62 * sin(u * PI * 0.5), 0.35), 1.14 * cos(t * PI * 0.5 * 0.86), 1.14 * cos(u * PI * 0.5 * 0.86), 24, 0.88 + 0.05 * k)
	bar("olive", Vector3(-0.42, 1.66, 0.1), Vector3(-0.42, 1.84, 0.1), 0.34, 0.30, 16)
	bar("olive", Vector3(0.44, 1.64, 0.15), Vector3(0.44, 1.78, 0.15), 0.30, 0.28, 16)
	ball("olive", Vector3(0, 1.38, 1.42), Vector3(0.30, 0.24, 0.26), 0.9)
	bar("olive", Vector3(0, 1.40, 1.5), Vector3(0, 1.52, 5.4), 0.085, 0.066, 14)
	bar("olive", Vector3(0, 1.515, 5.25), Vector3(0, 1.53, 5.75), 0.105, 0.105, 14)
	bar("dark", Vector3(0, 1.532, 5.75), Vector3(0, 1.532, 5.755), 0.05, 0.05, 12)
	bar("iron", Vector3(0.44, 1.78, 0.35), Vector3(0.44, 2.02, 0.35), 0.03, 0.02, 8)
	bar("iron", Vector3(0.44, 2.04, -0.1), Vector3(0.44, 2.06, 1.35), 0.03, 0.018, 8)
	bar("iron", Vector3(-0.9, 1.5, -0.3), Vector3(-1.0, 3.3, -0.5), 0.010, 0.005, 5)
	bar("brown_iron", Vector3(-0.9, 1.16, -3.25), Vector3(0.9, 1.16, -3.25), 0.27, 0.27, 16)


## The same, burnt: no wheels' rubber, the gun hanging.
func _tank_burnt() -> void:
	_tank()
	tools["rust"] = tools.olive
	tools.erase("olive")
	for k in 7:
		lump("dark", Vector3(-1.2 + k * 0.4, 1.16, -0.8 + 0.7 * sin(k * 2.0)), Vector3(0.5, 0.07, 0.5), 0.3, k, 1.6, 10)


## A helicopter's body without its blades (they turn: EraWhirl). +z is forward.
func _helicopter() -> void:
	for k in 9:
		# the cabin: rings along z, rounded at the nose
		var z0 := 3.3 - k * 0.72
		var z1 := 3.3 - (k + 1) * 0.72
		var r0 := 1.06 * sqrt(clampf(1.0 - pow(maxf(0.0, (z0 - 1.9) / 1.45), 2.0), 0.02, 1.0))
		var r1 := 1.06 * sqrt(clampf(1.0 - pow(maxf(0.0, (z1 - 1.9) / 1.45), 2.0), 0.02, 1.0))
		if k > 6:
			r0 = lerpf(1.06, 0.55, (k - 6.0) / 2.0)
			r1 = lerpf(1.06, 0.55, (k - 5.0) / 2.0)
		bar("olive", Vector3(0, 0.2, z0), Vector3(0, 0.2 if k < 7 else 0.42, z1), r0, r1, 20, 0.9 + 0.04 * (k % 2))
	for s: float in [-1.0, 1.0]:
		box("pane", Vector3(s * 0.52, 0.55, 2.62), Vector3(0.75, 0.62, 0.9), Vector3(0.45, s * 0.50, 0))
		for k in 4:
			bar("pane", Vector3(s * 0.99, 0.52, 1.0 - k * 0.85), Vector3(s * 1.075, 0.52, 1.0 - k * 0.85), 0.19, 0.19, 14)
		# stubs with what hangs from them
		box("olive", Vector3(s * 1.55, 0.05, -0.2), Vector3(1.3, 0.08, 0.5), Vector3(0, 0, s * -0.10))
		for x: float in [1.45, 2.0]:
			bar("grey_iron", Vector3(s * x, -0.22, -0.9), Vector3(s * x, -0.22, 0.6), 0.19, 0.19, 12, 0.8)
			bar("dark", Vector3(s * x, -0.22, 0.6), Vector3(s * x, -0.22, 0.61), 0.16, 0.16, 12)
		bar("olive", Vector3(s * 0.34, 1.42, 1.5), Vector3(s * 0.34, 1.42, -1.1), 0.28, 0.30, 14, 0.85)
		bar("dark", Vector3(s * 0.34, 1.42, 1.51), Vector3(s * 0.34, 1.42, 1.5), 0.22, 0.22, 14)
		bar("iron", Vector3(s * 0.8, -0.5, -0.9), Vector3(s * 1.25, -1.15, -0.9), 0.05, 0.05, 7)
		bar("rubber", Vector3(s * 1.17, -1.2, -0.9), Vector3(s * 1.36, -1.2, -0.9), 0.34, 0.34, 16)
	box("olive", Vector3(0, 1.35, -0.3), Vector3(0.9, 0.5, 2.6), Vector3.ZERO, 0.88)
	bar("rubber", Vector3(-0.12, -1.25, 2.3), Vector3(0.12, -1.25, 2.3), 0.24, 0.24, 14)
	bar("iron", Vector3(0, -0.6, 2.2), Vector3(0, -1.2, 2.3), 0.05, 0.05, 7)
	bar("olive", Vector3(0, 0.62, -2.6), Vector3(0, 1.05, -7.6), 0.52, 0.20, 16)
	box("olive", Vector3(0, 1.65, -7.75), Vector3(0.14, 1.7, 0.75), Vector3(0.42, 0, 0))
	box("olive", Vector3(0, 0.95, -7.0), Vector3(2.0, 0.06, 0.45))
	bar("iron", Vector3(0, 1.5, -0.2), Vector3(0, 2.12, -0.2), 0.14, 0.11, 10)


## The blades of it: five, of a length, about their middle.
func _rotor() -> void:
	bar("iron", Vector3(0, -0.08, 0), Vector3(0, 0.10, 0), 0.26, 0.20, 12)
	for k in 5:
		var a := TAU * k / 5.0
		box("iron", Basis(Vector3.UP, a) * Vector3(0, 0.0, 3.9), Vector3(0.36, 0.03, 7.0), Vector3(0.0, a, 0.0), 0.8)


func _tail_rotor() -> void:
	for k in 3:
		var a := TAU * k / 3.0
		box("iron", Vector3(0, sin(a) * 0.75, cos(a) * 0.75), Vector3(0.03, 0.16, 1.4), Vector3(-a, 0, 0), 0.8)


# --- those who left ------------------------------------------------------------------------

## A tractor of the plain, its paint gone pale. +z is forward.
func _tractor() -> void:
	for s: float in [-1.0, 1.0]:
		bar("rubber", Vector3(s * 0.62, 0.74, -0.75), Vector3(s * 1.0, 0.74, -0.75), 0.74, 0.74, 22)
		bar("yellow_cloth", Vector3(s * 0.60, 0.74, -0.75), Vector3(s * 1.02, 0.74, -0.75), 0.40, 0.40, 16, 0.8)
		for k in 16:
			var a := TAU * k / 16.0
			box("rubber", Vector3(s * 0.81, 0.74 + sin(a) * 0.75, -0.75 + cos(a) * 0.75), Vector3(0.40, 0.06, 0.07), Vector3(-a, 0.4 * s, 0), 1.3)
		bar("rubber", Vector3(s * 0.56, 0.40, 1.35), Vector3(s * 0.76, 0.40, 1.35), 0.40, 0.40, 18)
		bar("yellow_cloth", Vector3(s * 0.55, 0.40, 1.35), Vector3(s * 0.77, 0.40, 1.35), 0.22, 0.22, 12, 0.8)
		box("red_coat", Vector3(s * 0.80, 1.38, -0.70), Vector3(0.38, 0.05, 1.15))
		box("red_coat", Vector3(s * 0.80, 1.18, -0.10), Vector3(0.38, 0.40, 0.05), Vector3(-0.35, 0, 0))
	bar("iron", Vector3(-0.6, 0.42, 1.35), Vector3(0.6, 0.42, 1.35), 0.05, 0.05, 8)
	box("iron", Vector3(0, 0.68, 0.1), Vector3(0.44, 0.46, 2.1), Vector3.ZERO, 0.8)
	box("red_coat", Vector3(0, 1.16, 0.85), Vector3(0.56, 0.52, 1.35))
	box("iron", Vector3(0, 1.10, 1.535), Vector3(0.46, 0.44, 0.03))
	for s: float in [-0.20, 0.20]:
		bar("pane", Vector3(s, 1.26, 1.54), Vector3(s, 1.26, 1.57), 0.085, 0.085, 12)
	bar("iron", Vector3(0.2, 1.4, 0.9), Vector3(0.2, 2.1, 0.9), 0.03, 0.03, 8)
	bar("dark", Vector3(0, 1.55, -0.02), Vector3(0, 1.58, -0.04), 0.20, 0.20, 16, 1.8)
	bar("iron", Vector3(0, 1.2, 0.2), Vector3(0, 1.56, -0.03), 0.02, 0.02, 6)
	box("hide", Vector3(0, 1.12, -0.62), Vector3(0.46, 0.09, 0.42))
	box("hide", Vector3(0, 1.30, -0.84), Vector3(0.44, 0.28, 0.07), Vector3(-0.2, 0, 0))


## A flat trailer with a household on it: mattresses, pots, a cradle, cans.
func _loaded_trailer() -> void:
	for s: float in [-1.0, 1.0]:
		bar("rubber", Vector3(s * 0.92, 0.42, -0.2), Vector3(s * 1.12, 0.42, -0.2), 0.42, 0.42, 18)
		bar("grey_iron", Vector3(s * 0.91, 0.42, -0.2), Vector3(s * 1.13, 0.42, -0.2), 0.22, 0.22, 12)
		box("blue_iron", Vector3(s * 0.98, 1.06, -0.2), Vector3(0.05, 0.42, 3.4))
	box("timber", Vector3(0, 0.82, -0.2), Vector3(1.95, 0.08, 3.4), Vector3.ZERO, 0.8)
	box("blue_iron", Vector3(0, 1.06, -1.88), Vector3(1.95, 0.42, 0.05))
	bar("iron", Vector3(0, 0.74, 1.5), Vector3(0, 0.66, 2.9), 0.05, 0.04, 8)
	var cloths := ["red_cloth", "blue_cloth", "ochre_cloth", "green_cloth", "white_cloth"]
	for k in 6:
		soft(cloths[k % 5], Vector3(-0.1 + 0.05 * sin(k * 2.0), 0.95 + k * 0.14, -0.95), Vector3(1.60, 0.18, 1.30), Vector3(0.02 * sin(k), 0.05 * sin(k * 3.0), 0), 0.95, 5)
	for k in 5:
		lump(cloths[(k * 2 + 1) % 5], Vector3(-0.6 + (k % 3) * 0.55, 1.10 + 0.34 * (k / 3), 0.35 + 0.3 * (k % 2)), Vector3(0.34, 0.28, 0.32), 0.16, k + 3, 1.0, 14)
	pot("steel", Vector3(0.55, 1.42, 0.9), [Vector2(0.20, 0), Vector2(0.24, 0.10), Vector2(0.24, 0.26)], 14)
	box("blue_sheet", Vector3(-0.72, 1.1, 1.15), Vector3(0.28, 0.42, 0.20), Vector3(0, 0.2, 0))
	bar("rope", Vector3(-1.0, 1.0, -0.9), Vector3(0, 1.98, -0.9), 0.012, 0.012, 5)
	bar("rope", Vector3(1.0, 1.0, -0.9), Vector3(0, 1.98, -0.9), 0.012, 0.012, 5)


## A car of the town with a roof full of bedding. +z is forward.
func _laden_car() -> void:
	for s: float in [-1.0, 1.0]:
		for z: float in [-1.28, 1.32]:
			bar("rubber", Vector3(s * 0.64, 0.30, z), Vector3(s * 0.82, 0.30, z), 0.30, 0.30, 18)
			bar("steel", Vector3(s * 0.80, 0.30, z), Vector3(s * 0.835, 0.30, z), 0.17, 0.15, 12)
		box("white_paint", Vector3(s * 0.80, 0.66, 0), Vector3(0.05, 0.50, 4.1), Vector3.ZERO, 1.1)
		for z: float in [-0.55, 0.42]:
			box("pane", Vector3(s * 0.70, 1.13, z), Vector3(0.02, 0.38, 0.84), Vector3(0, 0, s * 0.22))
		for z: float in [-1.05, -0.06, 0.92]:
			box("white_paint", Vector3(s * 0.71, 1.13, z), Vector3(0.05, 0.44, 0.08), Vector3(0, 0, s * 0.22), 1.1)
		bar("pane", Vector3(s * 0.56, 0.68, 2.05), Vector3(s * 0.56, 0.68, 2.10), 0.10, 0.10, 12)
	box("white_paint", Vector3(0, 0.56, 0), Vector3(1.60, 0.50, 4.1), Vector3.ZERO, 1.02)
	box("white_paint", Vector3(0, 0.88, 1.52), Vector3(1.56, 0.06, 1.15), Vector3(0.05, 0, 0), 1.15)
	box("white_paint", Vector3(0, 0.90, -1.62), Vector3(1.56, 0.06, 0.95), Vector3.ZERO, 1.12)
	box("white_paint", Vector3(0, 1.36, -0.08), Vector3(1.30, 0.06, 1.90), Vector3.ZERO, 1.15)
	box("pane", Vector3(0, 1.12, 1.02), Vector3(1.30, 0.50, 0.02), Vector3(-0.62, 0, 0))
	box("pane", Vector3(0, 1.12, -1.16), Vector3(1.28, 0.48, 0.02), Vector3(0.55, 0, 0))
	box("iron", Vector3(0, 0.60, 2.06), Vector3(1.0, 0.20, 0.03))
	box("steel", Vector3(0, 0.42, 2.11), Vector3(1.66, 0.11, 0.07))
	box("steel", Vector3(0, 0.44, -2.10), Vector3(1.66, 0.11, 0.07))
	var cloths := ["red_cloth", "ochre_cloth", "blue_cloth", "green_cloth"]
	for k in 4:
		soft(cloths[k], Vector3(0.03 * sin(k * 3.0), 1.46 + k * 0.125, -0.1), Vector3(1.28, 0.16, 1.80), Vector3(0, 0.04 * sin(k * 2.0), 0), 0.95, 5)
	for z: float in [-0.6, 0.4]:
		bar("rope", Vector3(-0.66, 1.36, z), Vector3(-0.64, 1.95, z), 0.01, 0.01, 4)
		bar("rope", Vector3(0.66, 1.36, z), Vector3(0.64, 1.95, z), 0.01, 0.01, 4)
		bar("rope", Vector3(-0.64, 1.95, z), Vector3(0.64, 1.95, z), 0.01, 0.01, 4)


## A sheet of blue plastic over a line between two sticks, its edges under stones.
func _plastic_shelter() -> void:
	for z: float in [-1.5, 1.5]:
		bar("timber", Vector3(0, 0, z), Vector3(0.04, 1.55, z), 0.03, 0.025, 6)
	bar("rope", Vector3(0, 1.5, -2.3), Vector3(0, 1.5, 1.5), 0.01, 0.01, 4)
	for s: float in [-1.0, 1.0]:
		for k in 4:
			var a := k / 4.0
			var b := (k + 1) / 4.0
			var drop := func(t: float) -> Vector2: return Vector2(s * 1.45 * t, 1.5 * (1.0 - t) - 0.20 * sin(t * PI))
			var p: Vector2 = drop.call(a)
			var q: Vector2 = drop.call(b)
			var n := Vector3(s * 0.7, 0.7, 0).normalized()
			var mid := (p + q) * 0.5
			box("blue_sheet", Vector3(mid.x, mid.y, 0.03 * sin(k * 3.0)), Vector3(p.distance_to(q) + 0.02, 0.012, 3.1), Vector3(0.02 * sin(k * 2.0), 0, atan2(q.y - p.y, q.x - p.x)), 0.9 + 0.12 * sin(k * 2.0 + s) + 0.02 * n.y)
		for k in 5:
			ball("pale_stone", Vector3(s * (1.48 + 0.05 * sin(k * 2.0)), 0.06, -1.4 + k * 0.7), Vector3(0.15, 0.11, 0.13), 0.9)
	box("felt", Vector3(0, 0.05, 0), Vector3(1.7, 0.06, 2.7), Vector3.ZERO, 0.7)
	lump("red_cloth", Vector3(-0.4, 0.18, -0.9), Vector3(0.36, 0.17, 0.3), 0.15, 4)
	lump("blue_cloth", Vector3(0.45, 0.16, -0.7), Vector3(0.4, 0.15, 0.3), 0.15, 9)


## A wooden box of food with its parachute fallen beside it, and lines between.
func _dropped_box() -> void:
	box("timber", Vector3(0, 0.42, 0), Vector3(1.15, 0.80, 1.0), Vector3(0.06, 0.1, 0.10), 1.25)
	for s: float in [-0.46, 0.46]:
		box("timber", Vector3(s, 0.43, 0), Vector3(0.10, 0.84, 1.05), Vector3(0.06, 0.1, 0.10), 0.95)
	box("steel", Vector3(0, 0.43, 0), Vector3(1.18, 0.03, 1.04), Vector3(0.06, 0.1, 0.10))
	for k in 9:
		var a := k * 0.7
		lump("white_cloth", Vector3(2.5 + cos(a) * 1.3, 0.05, 0.4 + sin(a) * 1.1), Vector3(0.75, 0.10 + 0.05 * (k % 3), 0.6), 0.5, k, 1.15, 14)
	for k in 6:
		bar("rope", Vector3(0.4, 0.85, -0.3 + k * 0.1), Vector3(1.9 + 0.1 * k, 0.12, -0.5 + k * 0.35), 0.006, 0.006, 4)


## A heap of wet blankets and what was carried a day too far.
func _left_behind() -> void:
	var cloths := ["red_cloth", "blue_cloth", "ochre_cloth", "green_cloth"]
	for k in 5:
		lump(cloths[k % 4], Vector3(0.45 * cos(k * 1.9), 0.10, 0.4 * sin(k * 1.9)), Vector3(0.36, 0.13, 0.28), 0.25, k + 20, 0.85, 14)
	pot("steel", Vector3(0.7, 0.02, 0.35), [Vector2(0.14, 0), Vector2(0.17, 0.08), Vector2(0.17, 0.18)], 12)
	box("hide", Vector3(-0.65, 0.14, 0.2), Vector3(0.52, 0.28, 0.18), Vector3(0.1, 0.5, 0.05), 1.1)
	box("steel", Vector3(-0.62, 0.29, 0.2), Vector3(0.12, 0.03, 0.02), Vector3(0, 0.5, 0))
