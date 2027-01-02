extends "res://world/history/era_things.gd".Turner
## The eighth drawer of EraThings: a herding family's summer on a high pasture
## and a fighters' camp beside it, about 1930. Travellers of the time before
## describe black tents sewn of strips the women weave, a fence of reeds round
## them, butter swung in a skin; memoirs tell of a small copying press on which
## the fighters' paper was made (docs/HISTORY.md).


## A loom pegged to the ground, a strip for the tent half woven on it.
func _ground_loom() -> void:
	for z: float in [-1.9, 1.9]:
		bar("timber", Vector3(-0.52, 0.10, z), Vector3(0.52, 0.10, z), 0.030, 0.026, 8)
		for s: float in [-1.0, 1.0]:
			bar("timber", Vector3(s * 0.44, 0.0, z + signf(z) * 0.06), Vector3(s * 0.43, 0.24, z + signf(z) * 0.10), 0.018, 0.022, 6)
	box("goathair", Vector3(0, 0.115, -1.05), Vector3(0.74, 0.014, 1.66), Vector3.ZERO, 0.85)
	for i in 3:
		box("goathair", Vector3(-0.24 + i * 0.24, 0.124, -1.05), Vector3(0.030, 0.006, 1.66), Vector3.ZERO, 1.5)
	for i in 30:                                     # the warp, still open
		bar("goathair", Vector3(-0.36 + i * 0.0248, 0.115, -0.24), Vector3(-0.36 + i * 0.0248, 0.11 + 0.05 * (i % 2) * 0.5, 1.88), 0.0035, 0.0035, 3, 1.15)
	for s: float in [-1.0, 1.0]:                     # three sticks over it that part the threads
		bar("timber", Vector3(s * 0.55, 0, 0.35), Vector3(s * 0.05, 0.62, 0.35), 0.018, 0.015, 6)
	bar("timber", Vector3(-0.50, 0.17, 0.35), Vector3(0.50, 0.17, 0.35), 0.014, 0.014, 6)
	box("walnut", Vector3(0.10, 0.145, -0.16), Vector3(0.58, 0.016, 0.060), Vector3(0, 0.08, 0))
	ball("felt", Vector3(0.62, 0.09, -0.5), Vector3(0.10, 0.09, 0.10), 0.7)


## A copying press on two crates: a flat bed, a frame on a hinge, a roller.
func _copying_press() -> void:
	for s: float in [-1.0, 1.0]:
		box("timber", Vector3(s * 0.34, 0.30, 0), Vector3(0.56, 0.60, 0.50), Vector3(0, 0.04 * s, 0), 0.9 + 0.08 * s)
	box("walnut", Vector3(0, 0.645, 0), Vector3(0.78, 0.09, 0.52))
	box("white_cloth", Vector3(0, 0.694, 0.02), Vector3(0.40, 0.008, 0.30), Vector3.ZERO, 1.15)
	# the frame, standing open
	var b := Vector3(-1.05, 0, 0)
	for s: float in [-1.0, 1.0]:
		bar("walnut", Vector3(s * 0.25, 0.70, -0.20), Vector3(s * 0.25, 1.05, -0.40), 0.014, 0.014, 5)
	bar("walnut", Vector3(-0.25, 1.05, -0.40), Vector3(0.25, 1.05, -0.40), 0.014, 0.014, 5)
	box("parchment", Vector3(0, 0.875, -0.30), Vector3(0.48, 0.39, 0.004), b, 0.9)
	bar("dark", Vector3(0.44, 0.735, 0.02), Vector3(0.44, 0.735, 0.24), 0.032, 0.032, 10)
	bar("timber", Vector3(0.44, 0.735, 0.24), Vector3(0.44, 0.745, 0.36), 0.014, 0.018, 7)
	_papers(Vector3(-0.34, 0.69, 0.06))
	bar("steel", Vector3(0.30, 0.69, -0.16), Vector3(0.30, 0.78, -0.16), 0.042, 0.042, 10, 0.8)


func _papers(at: Vector3) -> void:
	for i in 7:
		box("parchment", at + Vector3(0.004 * sin(i * 2.3), 0.004 + i * 0.006, 0.005 * cos(i * 1.9)), Vector3(0.16, 0.005, 0.22), Vector3(0, 0.05 * sin(i * 1.7), 0), 1.05 - 0.03 * (i % 3))


## Printed sheets hung on a line between two sticks to dry.
func _sheets_drying() -> void:
	for s: float in [-1.0, 1.0]:
		bar("timber", Vector3(s * 1.3, 0, 0), Vector3(s * 1.28, 1.62, 0), 0.026, 0.018, 6)
	bar("rope", Vector3(-1.28, 1.56, 0), Vector3(1.28, 1.56, 0), 0.006, 0.006, 4)
	for i in 8:
		var x := -1.02 + i * 0.29
		box("parchment", Vector3(x, 1.42, 0.012 * sin(i * 2.0)), Vector3(0.20, 0.28, 0.004), Vector3(0.10 * sin(i * 1.7), 0.14 * cos(i * 2.3), 0), 1.0 + 0.05 * (i % 2))
		for k in 5:
			box("dark", Vector3(x, 1.50 - k * 0.036, 0.012 * sin(i * 2.0) + 0.006), Vector3(0.15 - 0.03 * (k % 2), 0.010, 0.003), Vector3(0.10 * sin(i * 1.7), 0.14 * cos(i * 2.3), 0), 1.0)


## The bell of the goat that goes in front, on its strap of leather.
func _goat_bell() -> void:
	bar("bronze", Vector3(0, 0.105, 0), Vector3(0, 0.0, 0), 0.034, 0.058, 14)
	bar("bronze", Vector3(0, 0.0, 0), Vector3(0, -0.006, 0), 0.062, 0.062, 14, 0.8)
	bar("iron", Vector3(0, 0.03, 0), Vector3(0.012, -0.022, 0), 0.006, 0.012, 6)
	for i in 9:
		var a := -0.25 + i * (PI + 0.5) / 8.0
		var c := (i + 1) * (PI + 0.5) / 8.0 - 0.25
		bar("hide", Vector3(cos(a) * 0.10, 0.19 + sin(a) * 0.10, 0), Vector3(cos(c) * 0.10, 0.19 + sin(c) * 0.10, 0), 0.010, 0.010, 5)


## A fence of reeds as it stands round the foot of a tent.
func _reed_screen() -> void:
	for i in 46:
		var t := i / 45.0
		var x := -1.35 + t * 2.7
		var z := 0.10 * sin(t * 5.0)
		bar("straw", Vector3(x, 0, z), Vector3(x + 0.02 * sin(i * 2.0), 0.90 + 0.05 * sin(i * 1.3), z), 0.011, 0.009, 4, 0.75 + 0.25 * absf(sin(i * 2.7)))
	for y: float in [0.2, 0.5, 0.78]:
		for i in 8:
			var a := i / 8.0
			var c := (i + 1) / 8.0
			bar("red_cloth" if y == 0.5 else "rope", Vector3(-1.35 + a * 2.7, y, 0.014 + 0.10 * sin(a * 5.0)), Vector3(-1.35 + c * 2.7, y, 0.014 + 0.10 * sin(c * 5.0)), 0.009, 0.009, 4)


## A ring of stones that held a tent down, and the black of its hearth. What is
## left when everybody has gone.
func _tent_ring() -> void:
	for i in 19:
		var a := i * TAU / 20.0 + 0.1
		lump("pale_stone", Vector3(cos(a) * 3.1, 0.07, sin(a) * 2.1), Vector3(0.20 + 0.07 * sin(i * 2.3), 0.13, 0.17 + 0.05 * cos(i * 1.7)), 0.12, i * 3, 0.55 + 0.10 * sin(i * 1.9), 14)
	for i in 7:
		var a := i * TAU / 7.0
		lump("pale_stone", Vector3(0.4 + cos(a) * 0.36, 0.06, 0.3 + sin(a) * 0.36), Vector3(0.13, 0.10, 0.11), 0.12, i + 30, 0.40, 14)
	lump("dark", Vector3(0.4, 0.015, 0.3), Vector3(0.28, 0.03, 0.28), 0.1, 4)


## The flag that was sent to them: red, white and green with a sun in it. How
## the sun was drawn on it then is told differently, so it is a plain disc.
func _mountain_flag() -> void:
	bar("timber", Vector3.ZERO, Vector3(0, 5.2, 0), 0.036, 0.024, 8)
	for k in 3:
		for i in 9:
			var x := 0.10 + i * 0.21
			box(["red_cloth", "white_cloth", "green_cloth"][k], Vector3(x, 4.86 - k * 0.38 - 0.012 * i, 0.07 * sin(i * 0.9)), Vector3(0.222, 0.382, 0.010), Vector3(0, -0.30 * cos(i * 0.9), -0.06), 1.5 if k != 1 else 1.1)
	for s: float in [-1.0, 1.0]:
		bar("yellow_cloth", Vector3(0.94, 4.43, 0.07 * sin(3.6) + s * 0.008), Vector3(0.94, 4.43, 0.07 * sin(3.6) + s * 0.022), 0.15, 0.15, 18, 1.3)
	for i in 5:
		var a := i * TAU / 5.0
		lump("pale_stone", Vector3(cos(a) * 0.3, 0.12, sin(a) * 0.3), Vector3(0.26, 0.24, 0.24), 0.14, i * 3, 0.5)
