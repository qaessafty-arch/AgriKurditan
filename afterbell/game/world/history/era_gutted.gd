class_name EraGutted
extends RefCounted
## What shells and car bombs leave of a house of cement blocks (EraBlock's
## kind): walls of uneven height with the edges of their blocks showing, a slab
## that hangs by its iron, rubble in the rooms, and here and there a hole
## through which one can go from house to house. Built into an EraMason. The
## front looks to +z.

const TINT := Color(0.80, 0.79, 0.77)
const PIECE := 1.25

var m: EraMason
var rng := RandomNumberGenerator.new()


## `holes`: [side, metres from the middle along it]: side 0 front, 1 back, 2
## east, 3 west. Each is open from the ground up, 1.7 m wide. `empty`: no heap
## of rubble inside, where people walk.
static func build(p_m: EraMason, at: Vector3, size: Vector3, yaw: float, number: int, holes: Array = [], empty := false) -> void:
	var g := EraGutted.new()
	g.m = p_m
	g.rng.seed = number * 7919 + 13
	g._build(at, size, yaw, holes, empty)


func _build(at: Vector3, size: Vector3, yaw: float, holes: Array, empty: bool) -> void:
	var was := m.frame
	m.frame = was * Transform3D(Basis(Vector3.UP, yaw), at)
	var coat: Color = EraBlock.COATS[rng.randi() % EraBlock.COATS.size()] * TINT
	var key := "block" if rng.randf() < 0.4 else "coat"
	for side in 4:
		_wall(side, size, key, coat, holes)
	# the floor of it, a little over the street
	m.box("cement_floor", Vector3(0, -0.44, 0), Vector3(size.x - 0.2, 1.0, size.z - 0.2), 0.0, true, TINT)
	_slab(size, empty)
	_rubble(size, empty)
	m.frame = was


func _wall(side: int, size: Vector3, key: String, coat: Color, holes: Array) -> void:
	var along := size.x if side < 2 else size.z
	var n := maxi(4, int(along / PIECE))
	var wide := along / n
	var low := rng.randf_range(0.15, 0.85) * along - along * 0.5        # where it was hit
	for k in n:
		var t := (k + 0.5) * wide - along * 0.5
		var open := false
		for h: Array in holes:
			open = open or (h[0] == side and absf(t - float(h[1])) < 0.85 + wide * 0.25)
		if open:
			continue
		var high := size.y * clampf(0.22 + absf(t - low) / along * 1.9 + rng.randf_range(-0.12, 0.10), 0.16, 1.0)
		if absf(t) > along * 0.5 - wide:
			high = maxf(high, size.y * rng.randf_range(0.6, 1.0))                # corners stand longest
		var q := Vector3(t, high * 0.5 - 0.3, (0.5 if side == 0 else -0.5) * (size.z - 0.24)) if side < 2 else Vector3((0.5 if side == 2 else -0.5) * (size.x - 0.24), high * 0.5 - 0.3, t)
		var s := Vector3(wide + 0.02, high + 0.6, 0.24) if side < 2 else Vector3(0.24, high + 0.6, wide + 0.02)
		var soot := coat.lerp(Color(0.33, 0.31, 0.30), rng.randf() * 0.45 * (1.0 - high / size.y))
		m.box(key, q, s, 0.0, true, soot)
		if side < 2 and high > 1.0 and high < size.y * 0.97:       # the broken edge: blocks without their coat
			m.box("block", q + Vector3(0.18 * wide * signf(t - low), high * 0.5 + 0.38, 0), Vector3(wide * 0.52, 0.22, 0.225), 0.0, false, TINT)
		if side < 2 and high > 2.3 and k % 2 == 1:     # a window without its glass
			m.box("dark", q + Vector3(0, 1.75 - high * 0.5, 0), Vector3(0.9, 1.1, 0.26), 0.0, false)


## What is left of the roof, one end on a wall, the other on the floor or in
## the air, with the iron coming out of it.
func _slab(size: Vector3, empty: bool) -> void:
	var s := 1.0 if rng.randf() < 0.5 else -1.0
	var wide := size.x * rng.randf_range(0.32, 0.48)
	if empty:       # only a rim of it, over the back wall
		m.box("cement", Vector3(s * size.x * 0.24, size.y + 0.02, -size.z * 0.5 + 0.9), Vector3(wide, 0.18, 1.9), 0.0, false, TINT, Vector2(0.10, 0.0))
	else:
		m.box("cement", Vector3(s * (size.x * 0.5 - wide * 0.5), size.y * 0.52, -size.z * 0.1), Vector3(wide * 1.25, 0.18, size.z * 0.72), 0.0, true, TINT, Vector2(0.0, s * 0.72))
	for i in 6:
		var p := Vector3(s * size.x * (0.02 + 0.05 * i), size.y * (0.98 if empty else 0.16 + 0.1 * i), -size.z * 0.5 + (1.9 if empty else 1.0 + i * 0.7))
		m.box("rust", p, Vector3(0.022, 0.022, rng.randf_range(0.5, 1.1)), rng.randf_range(-0.5, 0.5), false, Color.WHITE, Vector2(rng.randf_range(-0.2, 0.9), 0.0))


func _rubble(size: Vector3, empty: bool) -> void:
	var heaps := 2 if empty else 5
	for h in heaps:
		var c := Vector3(rng.randf_range(-0.34, 0.34) * size.x, 0.0, rng.randf_range(-0.30, 0.34) * size.z)
		if empty:       # in the corners
			c = Vector3((0.40 if h == 0 else -0.38) * size.x, 0.0, -0.34 * size.z)
		elif h == 4:
			c = Vector3(rng.randf_range(-0.3, 0.3) * size.x, -0.1, size.z * 0.5 + 0.7)
		heap(m, c, rng.randf_range(0.7, 1.25), rng)


## A heap of broken blocks and slabs, `r` metres half across.
static func heap(mason: EraMason, c: Vector3, r: float, by: RandomNumberGenerator) -> void:
	for i in int(7 + r * 5.0):
		var a := by.randf() * TAU
		var d := r * sqrt(by.randf())
		var up := (1.0 - d / r) * r * 0.55
		var s := Vector3(by.randf_range(0.2, 0.62), by.randf_range(0.12, 0.26), by.randf_range(0.2, 0.44)) * (1.2 if i < 4 else 0.85)
		mason.box("block" if i % 3 else "coat", c + Vector3(cos(a) * d, up + s.y * 0.3, sin(a) * d), s, by.randf() * TAU, false, TINT * by.randf_range(0.82, 1.05), Vector2(by.randf_range(-0.5, 0.5), by.randf_range(-0.5, 0.5)))
	var b := BoxShape3D.new()
	b.size = Vector3(r * 1.3, r * 0.5, r * 1.3)
	mason._solid(b, mason.frame * Transform3D(Basis(Vector3.UP, by.randf()), c + Vector3(0, r * 0.2, 0)))
