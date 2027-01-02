class_name RawanduzTown
extends Node3D
## Rawanduz on the end of its spur, about 1831 to 1836 (docs/HISTORY.md).
##
## From the survey of 1888: rough limestone below and sun-dried brick above,
## flat roofs of beams and earth, streets so narrow that a loaded mule fills
## them, a loopholed gateway over the paved zigzag from the west bridge, old
## walls and round towers. From what is told of the Mir's years: the walls made
## stronger, a citadel, a mint, a workshop where Wasta Rajab cast guns.
##
## Where each of them stood is not known to us. The plan here is made up.

const GATE := Vector2(-50, 36)
const SOUTH_GATE := Vector2(53, 183)
const EAST_GATE := Vector2(84, -21.5)
const FOUNDRY := Vector2(-27, -42)
const FOUNDRY_SIZE := Vector2(34, 26)
const HOME := Vector2(17, -48)
const MOSQUE := Vector2(33, 40)
const SERAI := Vector2(-26, 62)
const COURT := Vector2(12, 147)
const COURT_SIZE := Vector2(32, 38)
## The town's wall along the rims, from the west gate north about.
const RING: Array[Vector2] = [Vector2(-50, 36), Vector2(-49, 2), Vector2(-46, -40), Vector2(-40, -88), Vector2(-24, -128), Vector2(12, -146), Vector2(44, -134), Vector2(64, -100), Vector2(76, -56), Vector2(84, -21.5),
	Vector2(80, 24), Vector2(80, 74), Vector2(84, 118), Vector2(88, 176), Vector2(53, 183), Vector2(4, 186), Vector2(-44, 178), Vector2(-52, 128), Vector2(-56, 76)]
const STREETS := [RawanduzLand.HIGH_STREET, RawanduzLand.LOW_STREET, RawanduzLand.CROSS_STREET]
const LOOK := {"stair": 0.35, "window": 0.8, "wall": Color(1.34, 1.36, 1.36), "clay": Color(1.12, 1.1, 1.08)}
const TIMBER := Color(0.72, 0.64, 0.54)

var land: RawanduzLand
var spots := {}
var fronts: Array = []                ## [middle, size, turn, door, number] of the houses on the streets
var works: Node3D                     ## the foundry at work: fire, moulds, guns
var idle: Node3D                      ## and after, swept out
var home: Node3D
var court: RawanduzCourt
var west_deck: Node3D                 ## the bridge's floor, which can burn
var _ring := PackedVector2Array(RING)
var _plots: Array = []                ## Rect2: kept free of houses


func _init(l: RawanduzLand) -> void:
	land = l
	name = "Town"


func build() -> void:
	for r: Array in [[FOUNDRY, FOUNDRY_SIZE], [HOME, Vector2(9, 9)], [MOSQUE, Vector2(18, 15)], [SERAI, Vector2(22, 18)], [COURT, COURT_SIZE]]:
		_plots.append(Rect2(r[0] - r[1] * 0.5, r[1]).grow(1.6))
	_walls()
	await LoadPacer.breathe()
	_foundry()
	await LoadPacer.breathe()
	court = RawanduzCourt.new(self)
	add_child(court)
	court.build()
	await LoadPacer.breathe()
	_bridges()
	await LoadPacer.breathe()
	home = RojanHouse.build("stone", 7.4, 6.2, 2.9, 1831, "two_room", LOOK)
	home.name = "Home"
	home.position = at(HOME, 0.05)
	home.rotation.y = -PI * 0.5
	add_child(home)
	spots.home = home.transform * (home.get_meta("door") as Vector3) + Vector3(-1.4, 0, 0)
	await _houses()


## The foundry at work, or swept out after the town was taken.
func after(taken: bool) -> void:
	DimdimCountry._show(works, not taken)
	DimdimCountry._show(idle, taken)


func at(p: Vector2, up := 0.0) -> Vector3:
	return Vector3(p.x, land.height(p.x, p.y) + up, p.y)


func inside(p: Vector2, margin := 0.0) -> bool:
	if not Geometry2D.is_point_in_polygon(p, _ring):
		return false
	if margin > 0.0:
		for i in _ring.size():
			if Geometry2D.get_closest_point_to_segment(p, _ring[i], _ring[(i + 1) % _ring.size()]).distance_to(p) < margin:
				return false
	return true


func thing(parent: Node3D, kind: String, p: Vector2, yaw := 0.0, size := 1.0, up := 0.0) -> MeshInstance3D:
	var t := EraThings.make(kind, 80.0)
	t.position = at(p, up)
	t.rotation.y = yaw
	t.scale = Vector3.ONE * size
	parent.add_child(t)
	return t


# --- the walls --------------------------------------------------------------------

func _walls() -> void:
	var m := EraMason.new(self, "TownWall")
	var gates := [GATE, EAST_GATE, SOUTH_GATE]
	for i in RING.size():
		var a := RING[i]
		var b := RING[(i + 1) % RING.size()]
		_wall(m, a, b, 4.2 if i in [0, 13, 14, 15, 16, 18] else 2.8, 3.4 if a in gates else 0.0, 3.4 if b in gates else 0.0)
		if a in gates:
			var way := (b - RING[i - 1]).normalized()
			gateway(m, a, atan2(-way.y, way.x), 6.4 if a == GATE else 5.2)
		else:
			_round_tower(m, a, 3.1, 6.0 if i in [15, 16, 13] else 4.9)
	spots.west_gate = at(GATE + Vector2(6.0, -1.5))
	spots.east_gate = at(EAST_GATE + Vector2(-6.0, 0))
	spots.south_gate = at(SOUTH_GATE + Vector2(-2.0, -7.0))
	m.done()


## A wall of rough stone over the ground from a to b, a clay top with merlons.
func _wall(m: EraMason, a: Vector2, b: Vector2, high: float, from := 0.0, to := 0.0) -> void:
	var dir := (b - a).normalized()
	a += dir * from
	b -= dir * to
	var n := maxi(1, roundi(a.distance_to(b) / 5.2))
	var yaw := atan2(dir.x, dir.y)
	for i in n:
		var p := a.lerp(b, (i + 0.5) / n)
		var long := a.distance_to(b) / n + 0.12
		var y := minf(land.height(p.x, p.y), minf(land.height(p.x + dir.x * long * 0.5, p.y + dir.y * long * 0.5), land.height(p.x - dir.x * long * 0.5, p.y - dir.y * long * 0.5)))
		var tall := high + 1.6 + 0.25 * sin(i * 2.3)
		m.box("stone", Vector3(p.x, y - 1.6 + tall * 0.5, p.y), Vector3(1.1, tall, long), yaw)
		m.box("roof", Vector3(p.x, y - 1.6 + tall + 0.08, p.y), Vector3(1.24, 0.18, long), yaw, false)
		for k in 2:
			var q := p + dir * long * (k * 0.5 - 0.25)
			m.box("stone", Vector3(q.x, y - 1.6 + tall + 0.5, q.y), Vector3(0.45, 0.75, long * 0.26), yaw, false)


## A round tower with loopholes and a beam roof.
func _round_tower(m: EraMason, p: Vector2, r: float, high: float) -> void:
	var c := at(p, -2.0)
	m.turned("stone", c, PackedVector2Array([Vector2(r + 0.35, 0.0), Vector2(r, 2.6), Vector2(r - 0.12, high + 2.0), Vector2(0.02, high + 2.06)]), 18, false, true)
	for i in 7:
		var a := TAU * i / 7.0
		m.box("stone", c + Vector3(cos(a) * (r - 0.35), high + 2.4, sin(a) * (r - 0.35)), Vector3(0.5, 0.8, 1.3), -a, false)
		m.box("dark", c + Vector3(cos(a + 0.3) * (r - 0.08), high + 0.4, sin(a + 0.3) * (r - 0.08)), Vector3(0.14, 0.62, 0.12), -a - 0.3, false)


## A gatehouse one walks through along local z, a loopholed room over it.
func gateway(m: EraMason, p: Vector2, yaw: float, high: float) -> void:
	m.frame = Transform3D(Basis(Vector3.UP, yaw), at(p))
	for s: float in [-1.0, 1.0]:
		m.box("stone", Vector3(s * 2.7, high * 0.5 - 0.8, 0), Vector3(2.0, high + 1.6, 4.4))
		m.box("wood", Vector3(s * 1.62, 1.5, 1.75), Vector3(0.12, 3.0, 1.5), s * 0.12, true, Color(0.6, 0.53, 0.46))
		for h: float in [0.5, 1.5, 2.5]:
			m.box("iron", Vector3(s * 1.62, h, 1.75), Vector3(0.15, 0.09, 1.52), s * 0.12, false)
		for x: float in [2.1, 3.2]:
			m.box("dark", Vector3(s * x, high - 0.9, -2.16), Vector3(0.13, 0.6, 0.14), 0.0, false)
	m.box("stone", Vector3(0, (high + 3.2) * 0.5, 0), Vector3(3.5, high - 3.2, 4.2))
	m.box("wood", Vector3(0, 3.18, 0), Vector3(3.5, 0.22, 4.3), 0.0, false, TIMBER)
	m.box("roof", Vector3(0, high + 0.1, 0), Vector3(7.8, 0.34, 4.9))
	for i in 9:
		m.box("wood", Vector3(-3.4 + i * 0.85, high - 0.12, 0), Vector3(0.15, 0.16, 5.3), 0.0, false, TIMBER)
	for x: float in [-0.7, 0.7]:
		m.box("dark", Vector3(x, high - 0.9, -2.06), Vector3(0.13, 0.6, 0.14), 0.0, false)
	m.frame = Transform3D.IDENTITY


# --- the gun foundry --------------------------------------------------------------

## A walled yard, a casting shed open to it, the furnace, the pit where the
## moulds stand, the borer, and stores. How a gun was cast in such a workshop:
## clay moulds baked, stood in a pit, filled from the furnace; then bored.
func _foundry() -> void:
	var c := at(FOUNDRY)
	var m := EraMason.new(self, "Foundry", c)
	var w := FOUNDRY_SIZE.x * 0.5
	var d := FOUNDRY_SIZE.y * 0.5
	for e: Array in [[Vector2(-w, -d), Vector2(w, -d)], [Vector2(-w, d), Vector2(-w, -d)], [Vector2(w, d), Vector2(-w, d)], [Vector2(w, -d), Vector2(w, -2.4)], [Vector2(w, 2.4), Vector2(w, d)]]:
		yard_wall(m, c, e[0], e[1], 2.7)
	for s: float in [-1.0, 1.0]:
		m.box("wood", Vector3(w - 0.9, 1.3, s * 2.1), Vector3(1.9, 2.6, 0.12), s * 0.2, true, Color(0.62, 0.55, 0.48))
	# the shed: posts and a high earth roof along the west side
	var y := land.height(FOUNDRY.x - 9.0, FOUNDRY.y) - c.y
	for i in 5:
		m.box("wood", Vector3(-4.6, y + 2.3, -9.6 + i * 4.8), Vector3(0.34, 4.8, 0.34), 0.0, true, TIMBER)
	m.box("wood", Vector3(-4.6, y + 4.7, 0), Vector3(0.4, 0.4, 20.4), 0.0, false, TIMBER)
	m.box("stone", Vector3(-15.6, y + 2.0, 0), Vector3(0.9, 6.0, 20.6))
	for i in 15:
		m.box("wood", Vector3(-10.1, y + 4.96, -9.8 + i * 1.4), Vector3(12.4, 0.2, 0.2), 0.0, false, TIMBER)
	m.box("roof", Vector3(-10.1, y + 5.24, 0), Vector3(12.6, 0.36, 20.8))
	# the furnace: a brick drum with a cone over it, its mouth to the pit
	var f := Vector3(-11.6, y, -5.6)
	m.ring("plaster", f, 2.1, 0.5, 2.3, 0.3, 0.9, 18, Color(0.72, 0.6, 0.52))
	m.turned("plaster", f, PackedVector2Array([Vector2(2.35, 2.2), Vector2(1.5, 3.4), Vector2(0.7, 4.3), Vector2(0.56, 7.4), Vector2(0.44, 7.4)]), 18, false, false, Color(0.6, 0.5, 0.44))
	m.box("stone", f + Vector3(2.6, 0.14, 0.9), Vector3(2.6, 0.28, 0.7), 0.3, false)            # the runner
	# the casting pit, walled with planks
	var p := Vector3(-8.2, y, 0.6)
	for e: Array in [[Vector3(0, 0.12, -1.7), Vector3(4.2, 0.5, 0.24)], [Vector3(0, 0.12, 1.7), Vector3(4.2, 0.5, 0.24)], [Vector3(-2.1, 0.12, 0), Vector3(0.24, 0.5, 3.6)], [Vector3(2.1, 0.12, 0), Vector3(0.24, 0.5, 3.6)]]:
		m.box("wood", p + e[0], e[1], 0.0, true, Color(0.6, 0.52, 0.45))
	m.box("dark", p + Vector3(0, 0.03, 0), Vector3(4.0, 0.05, 3.3), 0.0, false)
	# the borer: a frame, a long bit, a wheel that two men or a mule turn
	var b := Vector3(-8.6, y, 7.0)
	for x: float in [-2.0, 0.4, 2.8]:
		for s: float in [-0.6, 0.6]:
			m.box("wood", b + Vector3(x, 0.55, s), Vector3(0.2, 1.1, 0.2), 0.0, true, TIMBER)
		m.box("wood", b + Vector3(x, 1.12, 0), Vector3(0.24, 0.2, 1.6), 0.0, false, TIMBER)
	m.box("iron", b + Vector3(-1.6, 1.34, 0), Vector3(3.4, 0.09, 0.09), 0.0, false)
	for i in 8:
		var a := TAU * i / 8.0
		m.box("wood", b + Vector3(-3.4, 1.34, 0) + Vector3(0, sin(a), cos(a)) * 0.6, Vector3(0.1, 0.12, 1.25), 0.0, false, TIMBER, Vector2(-a, 0))
	# a small room for papers and metal in the north-east corner
	m.box("stone", Vector3(12.2, 1.5, -9.2), Vector3(8.4, 4.4, 6.4))
	m.box("roof", Vector3(12.2, 3.86, -9.2), Vector3(9.0, 0.34, 7.0), 0.0, false)
	m.box("dark", Vector3(11.0, 1.0, -5.96), Vector3(1.0, 2.0, 0.12), 0.0, false)
	m.box("dark", Vector3(13.6, 1.7, -5.96), Vector3(0.6, 0.8, 0.12), 0.0, false)
	m.done()
	works = Node3D.new()
	works.name = "Works"
	add_child(works)
	for q: Array in [["casting_mould", -9.2, 0.6, 0.0, 1.0], ["casting_mould", -7.4, 0.4, 0.5, 1.0], ["bronze_ingots", -12.6, -1.2, 0.3, 1.0], ["bronze_ingots", -13.4, -0.2, 1.2, 1.0], ["ladle", -9.0, -3.2, 0.4, 1.3],
		["charcoal", 3.0, -10.4, 0.2, 1.0], ["charcoal", 5.4, -10.8, 1.3, 1.2], ["firewood", -13.8, -9.0, 0.0, 1.0], ["firewood", -13.8, -8.0, 0.05, 1.0], ["bellows", -10.6, -8.8, 2.6, 1.0], ["anvil", -1.0, -8.4, 0.4, 1.0],
		["field_gun", 4.6, 7.4, 1.9, 1.0], ["field_gun", 8.6, 8.2, 2.1, 1.0], ["gun_barrel", -8.6, 7.0, PI * 0.5, 1.0], ["gun_barrel", 0.6, 9.4, 0.2, 1.0], ["gun_barrel", 1.7, 9.6, 0.1, 1.0], ["shot_pile", 12.0, 8.6, 0.0, 1.0], ["shot_pile", 13.4, 8.4, 0.4, 1.0], ["basin", -5.6, -7.0, 0.0, 1.2], ["timber_pile", 13.6, 3.4, 1.5, 1.0], ["log_seat", 1.0, -5.4, 0.7, 1.0]]:
		thing(works, q[0], FOUNDRY + Vector2(q[1], q[2]), q[3], q[4], 1.24 if q[0] == "gun_barrel" and q[1] == -8.6 else 0.0)
	idle = Node3D.new()
	idle.name = "Idle"
	add_child(idle)
	for q: Array in [["broom", 1.4, -8.0, 0.3, 1.0], ["stone_heap_low", -8.0, 0.8, 0.3, 1.2], ["log_seat", 1.0, -5.4, 0.7, 1.0], ["basket", -5.0, -7.0, 0.0, 1.0]]:
		thing(idle, q[0], FOUNDRY + Vector2(q[1], q[2]), q[3], q[4])
	spots.foundry = at(FOUNDRY + Vector2(12.0, 0))
	spots.furnace = at(FOUNDRY + Vector2(-8.0, -5.0))
	spots.pit = at(FOUNDRY + Vector2(-4.4, 2.8))
	spots.borer = at(FOUNDRY + Vector2(-6.0, 9.4))
	spots.charcoal = at(FOUNDRY + Vector2(4.0, -8.6))
	spots.anvil = at(FOUNDRY + Vector2(-0.2, -7.2))
	spots.guns = at(FOUNDRY + Vector2(6.6, 5.0))
	spots.yard = at(FOUNDRY + Vector2(5.0, 0.4))


## A clay-topped wall round a yard, in the mason's own frame at `c`.
func yard_wall(m: EraMason, c: Vector3, a: Vector2, b: Vector2, high: float) -> void:
	var n := maxi(1, roundi(a.distance_to(b) / 5.0))
	var yaw := atan2((b - a).x, (b - a).y)
	for i in n:
		var p := a.lerp(b, (i + 0.5) / n)
		var y := land.height(c.x + p.x, c.z + p.y) - c.y
		m.box("stone", Vector3(p.x, y + high * 0.5 - 0.6, p.y), Vector3(0.6, high + 1.2, a.distance_to(b) / n + 0.08), yaw)
		m.box("roof", Vector3(p.x, y + high + 0.06, p.y), Vector3(0.8, 0.14, a.distance_to(b) / n + 0.08), yaw, false)


# --- the bridges ------------------------------------------------------------------

## Low walls of loose stone along the drop, where the ways come to the bridges:
## [points], each on the gorge's side of its road.
const PARAPETS := [
	[Vector2(-111.6, 7.9), Vector2(-112.6, 13.0), Vector2(-117.4, 21.0), Vector2(-121.4, 28.0), Vector2(-133.0, 50.0), Vector2(-146.0, 74.0)],
	[Vector2(-111.6, 4.1), Vector2(-114.0, -3.0), Vector2(-120.0, -10.0), Vector2(-133.0, -28.0)],
	[Vector2(-88.4, 4.1), Vector2(-86.6, 1.0), Vector2(-85.4, -12.0), Vector2(-83.2, -44.0), Vector2(-76.0, -51.0)],
	[Vector2(-88.4, 7.9), Vector2(-86.0, 9.0), Vector2(-82.0, 9.0)],
]


func _parapets() -> void:
	var m := EraMason.new(self, "Parapets")
	var solid := StaticBody3D.new()
	solid.name = "Drop"
	add_child(solid)
	for line: Array in PARAPETS:
		for i in line.size() - 1:
			var a: Vector2 = line[i]
			var b: Vector2 = line[i + 1]
			var n := maxi(1, roundi(a.distance_to(b) / 2.4))
			var yaw := atan2((b - a).x, (b - a).y)
			for k in n:
				var p := a.lerp(b, (k + 0.5) / n)
				var y := land.height(p.x, p.y)
				var high := 0.62 + 0.16 * sin(k * 2.3 + i)
				var half := (b - a) / n * 0.5
				var fall := atan2(land.height(p.x + half.x, p.y + half.y) - land.height(p.x - half.x, p.y - half.y), half.length() * 2.0)
				m.box("stone", Vector3(p.x, y + high * 0.5 - 0.4, p.y), Vector3(0.55, high + 0.8, half.length() * 2.0 / cos(fall) + 0.06), yaw + 0.04 * sin(k * 5.0), false, Color.WHITE, Vector2(-fall, 0))
				# nobody is struck or walks over it: the drop is thirty metres
				var cs := CollisionShape3D.new()
				var box := BoxShape3D.new()
				box.size = Vector3(0.5, 4.0, a.distance_to(b) / n + 0.3)
				cs.shape = box
				cs.position = Vector3(p.x, y + 1.0, p.y)
				cs.rotation.y = yaw
				solid.add_child(cs)
	m.done()


## Tree trunks from rock to rock, brushwood on them, trodden earth on that. The
## survey of 1888 found them without a railing; the game gives them one.
func _bridges() -> void:
	_parapets()
	west_deck = _bridge("WestBridge", Vector2(-111.5, 6), Vector2(-88.5, 6), RawanduzLand.BRIDGE_Y, 3.0)
	_bridge("EastBridge", Vector2(100, -24), Vector2(125, -24), RawanduzLand.EAST_Y, 2.6)
	spots.west_bridge = Vector3(-88.0, RawanduzLand.BRIDGE_Y, 6)
	spots.bridge_far = Vector3(-113.0, RawanduzLand.BRIDGE_Y, 6)
	spots.east_bridge = Vector3(99.0, RawanduzLand.EAST_Y, -24)


func _bridge(called: String, a: Vector2, b: Vector2, y: float, wide: float) -> Node3D:
	var m := EraMason.new(self, called)
	var mid := (a + b) * 0.5
	var long := a.distance_to(b)
	for s: float in [-1.0, 1.0]:             # stone footings on the rock
		m.box("stone", Vector3(mid.x + s * (long * 0.5 - 1.6), y - 2.4, mid.y), Vector3(3.6, 4.4, wide + 1.2))
	for i in 5:
		var z := mid.y + (i / 4.0 - 0.5) * (wide - 0.4)
		m.box("wood", Vector3(mid.x, y - 0.34, z), Vector3(long - 1.0, 0.36, 0.36), 0.0, false, Color(0.62, 0.55, 0.47))
	var n := int(long / 0.42)
	for i in n:
		var x := a.x + (b.x - a.x) * (i + 0.5) / n
		m.box("wood", Vector3(x, y - 0.13, mid.y + 0.06 * sin(i * 3.0)), Vector3(0.17, 0.1, wide + 0.35 + 0.2 * sin(i * 5.0)), 0.05 * sin(i * 7.0), false, Color(0.55, 0.47, 0.38))
	m.box("floor", Vector3(mid.x, y - 0.12, mid.y), Vector3(long, 0.22, wide), 0.0, true, Color(0.72, 0.66, 0.58))
	# a rail of poles and wattle on either side, high enough that nobody goes over it
	for s: float in [-1.0, 1.0]:
		var z := mid.y + s * (wide * 0.5 + 0.12)
		for i in 10:
			m.box("wood", Vector3(a.x + (b.x - a.x) * (i + 0.5) / 10.0, y + 0.40, z), Vector3(0.09, 1.1, 0.09), 0.0, false, Color(0.5, 0.43, 0.35))
		m.box("wood", Vector3(mid.x, y + 0.90, z), Vector3(long, 0.08, 0.08), 0.0, false, Color(0.55, 0.47, 0.38))
		m.box("wood", Vector3(mid.x, y + 0.48, z), Vector3(long, 0.07, 0.07), 0.0, false, Color(0.55, 0.47, 0.38))
	var made := m.done()
	for s: float in [-1.0, 1.0]:
		var body := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(long, 2.4, 0.3)
		cs.shape = box
		body.position = Vector3(mid.x, y + 1.2, mid.y + s * (wide * 0.5 + 0.2))
		body.add_child(cs)
		made.add_child(body)
	return made


# --- the houses -------------------------------------------------------------------

func _on_plot(r: Rect2) -> bool:
	for q: Rect2 in _plots:
		if q.intersects(r):
			return true
	return false


## [distance, the nearest point, the way of the street there]
func _street(p: Vector2) -> Array:
	var best: Array = [INF, p, Vector2.DOWN]
	for s: Array in STREETS:
		for i in s.size() - 1:
			var q := Geometry2D.get_closest_point_to_segment(p, s[i], s[i + 1])
			var far := q.distance_to(p)
			if far < best[0]:
				best = [far, q, ((s[i + 1] as Vector2) - s[i]).normalized()]
	return best


## Houses shoulder to shoulder along the streets, doors on the street; behind
## them roof after roof to the wall, with lanes left between.
func _houses() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1831
	var near: Array = []                   # [middle, wide, deep, high, yaw]
	for s: Array in STREETS:
		for i in s.size() - 1:
			var a: Vector2 = s[i]
			var b: Vector2 = s[i + 1]
			var dir := (b - a).normalized()
			for side: float in [-1.0, 1.0]:
				var out := Vector2(-dir.y, dir.x) * side
				var on := 1.0
				while on < a.distance_to(b) - 2.0:
					var wide := rng.randf_range(5.4, 7.4)
					var deep := rng.randf_range(4.6, 5.8)
					var p := a + dir * (on + wide * 0.5) + out * (2.7 + deep * 0.5 + rng.randf_range(0.0, 0.5))
					on += wide + (0.35 if rng.randf() < 0.75 else 2.2)
					if _fits(p, wide, deep, near, 2.3):
						near.append([p, wide, deep, rng.randf_range(4.8, 5.4) if rng.randf() < 0.24 else rng.randf_range(2.6, 3.0), atan2(-out.x, -out.y)])
	var part: float = Settings.phone_value(36.0, 60.0)      # smaller on a phone: what is behind the player is not drawn
	var parts := {}
	for i in near.size():
		var h: Array = near[i]
		var key := Vector2i(floori(h[0].x / part), floori(h[0].y / part))
		if not parts.has(key):
			parts[key] = []
		(parts[key] as Array).append(i)
	for key: Vector2i in parts:
		var m := EraMason.new(self, "Row%d_%d" % [key.x, key.y])
		m.seen = Settings.phone_value(260.0, 900.0)
		for i: int in parts[key]:
			var h: Array = near[i]
			var door := EraHut.build(m, at(h[0]), Vector3(h[1], h[3], h[2]), h[4], "stone" if i % 4 == 0 else "plaster", 300 + i)
			fronts.append([h[0], Vector2(h[1], h[2]), h[4], Vector2(door.x, door.z), 300 + i])
		m.done()
		await LoadPacer.breathe()
	# behind them
	var back: Array = near.duplicate()
	var m := EraMason.new(self, "Roofs")
	for z in range(-140, 180, 8):
		if posmod(z + 140, 80) == 0 and z > -140:
			m.done()
			m = EraMason.new(self, "Roofs%d" % z)
		for x in range(-54, 88, 8):
			var p := Vector2(x + 4.0 * float(posmod(z / 8, 2)), z) + Vector2(rng.randf_range(-0.8, 0.8), rng.randf_range(-0.8, 0.8))
			var st := _street(p)
			var wide := rng.randf_range(5.6, 7.2)
			var deep := rng.randf_range(5.0, 6.4)
			var gardens := p.y > 96.0 and rng.randf() < 0.55
			if gardens or not _fits(p, wide, deep, back, 6.0) or not inside(p, 5.6):
				continue
			var yaw := atan2((st[2] as Vector2).x, (st[2] as Vector2).y) + PI * 0.5
			back.append([p, wide, deep, 0.0, yaw])
			_plain(m, at(p), Vector3(wide, rng.randf_range(2.6, 3.1) + (2.2 if rng.randf() < 0.2 else 0.0), deep), yaw, rng)
	m.done()


func _fits(p: Vector2, wide: float, deep: float, others: Array, street: float) -> bool:
	if not inside(p, maxf(wide, deep) * 0.5 + 1.2) or _on_plot(Rect2(p - Vector2(wide, deep) * 0.5, Vector2(wide, deep))):
		return false
	if float(_street(p)[0]) < street + deep * 0.5:
		return false
	for g: Vector2 in [GATE, SOUTH_GATE, EAST_GATE]:
		if p.distance_to(g) < 10.0:
			return false
	for o: Array in others:
		if (o[0] as Vector2).distance_to(p) < (minf(wide, deep) + minf(o[1], o[2])) * 0.5 + 0.3 + absf(wide - deep) * 0.25:
			return false
	return true


## A house nobody comes near: walls, roof, a door and two windows.
func _plain(m: EraMason, p: Vector3, size: Vector3, yaw: float, rng: RandomNumberGenerator) -> void:
	m.frame = Transform3D(Basis(Vector3.UP, yaw), p)
	var tint := Color.WHITE * rng.randf_range(0.82, 1.06)
	tint.a = 1.0
	m.box("stone", Vector3(0, -0.2, 0), Vector3(size.x, 2.0, size.z), 0.0, false, tint)
	m.box("plaster", Vector3(0, size.y * 0.5 + 0.35, 0), Vector3(size.x - 0.06, size.y - 0.7, size.z - 0.06), 0.0, true, tint)
	m.box("roof", Vector3(0, size.y + 0.12, 0), Vector3(size.x + 0.5, 0.26, size.z + 0.5), 0.0, false, tint)
	for s: float in [-1.0, 1.0]:
		m.box("dark", Vector3(-size.x * 0.2, 0.85, s * size.z * 0.5), Vector3(0.8, 1.7, 0.1), 0.0, false)
		m.box("dark", Vector3(size.x * 0.22, size.y - 0.9, s * size.z * 0.5), Vector3(0.45, 0.6, 0.1), 0.0, false)
	for i in 4:
		m.box("wood", Vector3((i / 3.0 - 0.5) * (size.x - 0.8), size.y - 0.1, 0), Vector3(0.14, 0.14, size.z + 0.9), 0.0, false, TIMBER)
	m.frame = Transform3D.IDENTITY
