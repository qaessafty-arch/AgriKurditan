class_name EraBlock
extends RefCounted
## The houses of a town in the hills about 1990, seen from outside: blocks of
## cement, plastered and painted once, a flat roof with a low wall round it and
## a slab that stands out over the front, windows behind iron bars, a door of
## painted sheet iron, a tank for water and a mast for the picture on the roof.
## Some have been left unplastered, some have a second floor with a balcony.
## What a house has is drawn from its number. Built into an EraMason; the front
## looks to +z.

const COATS := [Color(1.0, 0.98, 0.92), Color(0.93, 0.90, 0.80), Color(0.86, 0.90, 0.88), Color(0.96, 0.88, 0.76), Color(0.84, 0.86, 0.90), Color(0.90, 0.84, 0.78)]
const IRON := ["blue_iron", "green_iron", "brown_iron", "grey_iron"]
const SLAB := 0.20

var m: EraMason
var rng := RandomNumberGenerator.new()


## Returns where the middle of its door is, in the mason's space. `plain`
## leaves out what a town's back row does not need.
static func build(p_m: EraMason, at: Vector3, size: Vector3, yaw: float, number := 0, plain := false) -> Vector3:
	var b := EraBlock.new()
	b.m = p_m
	b.rng.seed = number * 6151 + 29
	return b._build(at, size, yaw, plain)


func _build(at: Vector3, size: Vector3, yaw: float, plain: bool) -> Vector3:
	var was := m.frame
	m.frame = was * Transform3D(Basis(Vector3.UP, yaw), at)
	var bare := rng.randf() < 0.22
	var key := "block" if bare else "coat"
	var coat: Color = Color(0.92, 0.92, 0.92) if bare else COATS[rng.randi() % COATS.size()]
	var iron: String = IRON[rng.randi() % IRON.size()]
	var floors := 2 if size.y > 4.4 else 1
	var high := size.y / floors
	var front := size.z * 0.5
	m.box(key, Vector3(0, size.y * 0.5 - 0.5, 0), Vector3(size.x, size.y + 1.0, size.z), 0.0, true, coat)
	# a foot of bare cement, where the rain splashes
	m.box("cement", Vector3(0, 0.02, 0), Vector3(size.x + 0.10, 0.70, size.z + 0.10), 0.0, false)
	var door_x := rng.randf_range(-0.28, 0.28) * size.x
	for f in floors:
		var y := f * high
		m.box("cement", Vector3(0, y + high + SLAB * 0.5 - 0.02, 0.30), Vector3(size.x + 0.5, SLAB, size.z + 0.95), 0.0, false)
		_front(y, size, door_x, f, iron)
		if not plain:
			for s: float in [-1.0, 1.0]:
				if rng.randf() < 0.6:
					_window(Vector3(s * (size.x * 0.5 + 0.01), y + 1.55, rng.randf_range(-0.2, 0.2) * size.z), PI * 0.5 * s, 1.0, iron)
	if floors == 2:
		# a balcony over the door, with a rail
		m.box("cement", Vector3(0, high + 0.10, front + 0.62), Vector3(size.x * 0.72, 0.16, 1.24), 0.0, false)
		m.box(iron, Vector3(0, high + 1.05, front + 1.20), Vector3(size.x * 0.72, 0.05, 0.05), 0.0, false)
		for i in int(size.x * 0.72 / 0.3) + 1:
			m.box(iron, Vector3(-size.x * 0.36 + i * 0.3, high + 0.62, front + 1.20), Vector3(0.022, 0.86, 0.022), 0.0, false)
	_roof(size, plain)
	var door := m.frame * Vector3(door_x, 0, front)
	m.frame = was
	return door


func _front(y: float, size: Vector3, door_x: float, f: int, iron: String) -> void:
	var z := size.z * 0.5
	if f == 0 or size.y > 4.4:
		_door(Vector3(door_x, y, z), iron)
	for s: float in [-1.0, 1.0]:
		var x := s * size.x * 0.32
		if absf(x - door_x) > 1.3:
			_window(Vector3(x, y + 1.55, z + 0.01), 0.0, rng.randf_range(0.9, 1.2), iron)


## Two leaves of sheet iron with a lozenge pressed into each, glass above.
func _door(at: Vector3, iron: String) -> void:
	m.box("cement", at + Vector3(0, 1.22, 0.03), Vector3(1.34, 2.5, 0.12), 0.0, false)
	m.box("dark", at + Vector3(0, 2.18, 0.10), Vector3(1.04, 0.34, 0.02), 0.0, false)
	for s: float in [-1.0, 1.0]:
		m.box(iron, at + Vector3(s * 0.265, 1.02, 0.11), Vector3(0.51, 1.98, 0.05), 0.0, false)
		m.box(iron, at + Vector3(s * 0.265, 1.36, 0.145), Vector3(0.26, 0.26, 0.02), 0.0, false, Color(1.15, 1.15, 1.15), Vector2(0, PI * 0.25))
		m.box(iron, at + Vector3(s * 0.265, 0.56, 0.145), Vector3(0.34, 0.5, 0.02), 0.0, false, Color(1.1, 1.1, 1.1))
	m.box("iron", at + Vector3(0.05, 1.05, 0.16), Vector3(0.03, 0.16, 0.05), 0.0, false)
	m.box("cement", at + Vector3(0, 0.02, 0.5), Vector3(1.5, 0.22, 0.9), 0.0, false)


## Glass in a frame, and a grating of round bars before it.
func _window(at: Vector3, yaw: float, wide: float, iron: String) -> void:
	var xf := Basis(Vector3.UP, yaw)
	m.box("cement", at + xf * Vector3(0, -0.66, 0.05), Vector3(wide + 0.3, 0.09, 0.22), yaw, false)
	m.box("pale_wood", at, Vector3(wide + 0.14, 1.30, 0.06), yaw, false)
	m.box("pane", at + xf * Vector3(0, 0, 0.025), Vector3(wide, 1.16, 0.03), yaw, false)
	m.box("pale_wood", at + xf * Vector3(0, 0, 0.045), Vector3(0.05, 1.16, 0.02), yaw, false)
	var n := maxi(4, int(wide / 0.17))
	for i in n:
		m.box(iron, at + xf * Vector3(-wide * 0.5 + (i + 0.5) * wide / n, 0, 0.11), Vector3(0.018, 1.20, 0.018), yaw, false)
	for h: float in [-0.42, 0.0, 0.42]:
		m.box(iron, at + xf * Vector3(0, h, 0.115), Vector3(wide + 0.05, 0.022, 0.014), yaw, false)


func _roof(size: Vector3, plain: bool) -> void:
	var y := size.y + SLAB
	for s: float in [-1.0, 1.0]:
		m.box("cement", Vector3(s * (size.x * 0.5 - 0.06), y + 0.24, 0), Vector3(0.14, 0.56, size.z), 0.0, false)
		m.box("cement", Vector3(0, y + 0.24, s * (size.z * 0.5 - 0.06)), Vector3(size.x - 0.2, 0.56, 0.14), 0.0, false)
	if plain and rng.randf() < 0.5:
		return
	var q := Vector3(rng.randf_range(-0.3, 0.3) * size.x, y, -size.z * 0.24)
	# a tank on four legs
	for a in 4:
		m.box("iron", q + Vector3(-0.42 if a < 2 else 0.42, 0.45, -0.42 if a % 2 else 0.42), Vector3(0.05, 0.9, 0.05), 0.0, false)
	m.box("grey_iron", q + Vector3(0, 1.38, 0), Vector3(1.02, 0.96, 1.02), 0.0, false, Color(1.25, 1.25, 1.25))
	if rng.randf() < 0.6:
		# a mast for the picture from far off
		var p := Vector3(-q.x * 1.2, y, size.z * 0.18)
		m.box("iron", p + Vector3(0, 1.6, 0), Vector3(0.035, 3.2, 0.035), 0.0, false)
		m.box("iron", p + Vector3(0, 3.0, 0), Vector3(0.02, 0.02, 1.5), 0.5, false)
		for i in 6:
			m.box("iron", p + Vector3(0, 3.0, 0) + Basis(Vector3.UP, 0.5) * Vector3(0, 0, -0.68 + i * 0.27), Vector3(0.62 - i * 0.06, 0.014, 0.014), 0.5, false)


## The wall of a yard from `a` to `b`, with a gate of iron `gate` metres along
## it (or none).
static func yard_wall(m: EraMason, a: Vector3, b: Vector3, gate := -1.0, number := 0, high := 2.0) -> void:
	var way := (b - a) * Vector3(1, 0, 1)
	var long := way.length()
	var yaw := atan2(-way.z, way.x)
	var spans: Array[Vector2] = [Vector2(0, long)]
	if gate >= 0.0:
		spans = [Vector2(0, gate - 1.3), Vector2(gate + 1.3, long)]
	var tint: Color = COATS[number % COATS.size()] * 0.94
	for s in spans:
		var n := maxi(1, roundi((s.y - s.x) / 5.0))
		for i in n:
			var t := (s.x + (i + 0.5) * (s.y - s.x) / n) / long
			var p := a.lerp(b, t)
			m.box("block" if number % 3 == 0 else "coat", p + Vector3.UP * (high * 0.5 - 0.3), Vector3((s.y - s.x) / n + 0.02, high + 0.6, 0.2), yaw, true, tint)
			m.box("cement", p + Vector3.UP * (high + 0.04), Vector3((s.y - s.x) / n + 0.02, 0.09, 0.30), yaw, false)
	if gate < 0.0:
		return
	var g := a.lerp(b, gate / long)
	var iron: String = IRON[number % IRON.size()]
	var xf := Basis(Vector3.UP, yaw)
	for s: float in [-1.0, 1.0]:
		m.box("cement", g + xf * Vector3(s * 1.24, 1.15, 0), Vector3(0.26, 2.5, 0.34), yaw)
		m.box(iron, g + xf * Vector3(s * 0.56, 1.08, 0), Vector3(1.10, 2.0, 0.05), yaw)
		for h: float in [0.55, 1.55]:
			m.box(iron, g + xf * Vector3(s * 0.56, h, 0.035), Vector3(0.8, 0.6, 0.02), yaw, false, Color(1.14, 1.14, 1.14))
