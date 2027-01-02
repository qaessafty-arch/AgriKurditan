class_name DimdimFort
extends Node3D
## The Fortress of Dimdim as the chroniclers of the siege describe it, in five
## parts on one narrow rock (docs/HISTORY.md, Acar and Gumus 2018 on Iskandar
## Munshi's account; Evliya Celebi for the gate, the houses and the mosque):
##
##   main castle    the high eastern part: the rain pool, the mosque, the lord's
##                  house, stores, stable, houses, the tall tower at its gate
##   lower castle   the western part, behind a strong inner wall
##   Suluk          the domed cistern over the spring under the western end,
##                  with its hidden stair and guard tower
##   Buzluk         the store of snow and ice, its melt pool beneath
##   outer tower    the large tower on its own outside the eastern gate
##
## No plan of the ruin was used: where a wall stands, how high it is and how
## the houses lie are made up to fit the words, and say so in the codex.

const MAIN := DimdimLand.TOP
const LOWER := DimdimLand.LOW
## The walls' corners, sunwise from the north-west of each part (x, z).
const MAIN_RING: Array[Vector2] = [Vector2(2, -27), Vector2(56, -35), Vector2(108, -34), Vector2(152, -21), Vector2(152, 21), Vector2(110, 33), Vector2(66, 35), Vector2(38, 35), Vector2(2, 28)]
const LOWER_RING: Array[Vector2] = [Vector2(-66, -26), Vector2(-124, -23), Vector2(-124, 23), Vector2(-66, 26)]
const SOUTH_GATE := Vector2(52, 35)
const EAST_GATE := Vector2(152, 0)
const OUTER_TOWER := Vector2(196, -13)
const SULUK := Vector2(-154, -2)
const SULUK_TOWER := Vector2(-168, 12)
const BUZLUK := Vector2(-100, -14)
const POOL := Vector2(28, 4)
const MOSQUE := Vector2(86, -20)
const LORDS_HOUSE := Vector2(128, -8)
const STORES := Vector2(112, 23)
const STABLE := Vector2(-74, 15)
const HOME := Vector2(24, -21)           ## the water carrier's family lives here
## Houses: x, z, wide, deep, door toward (degrees, 0 = south), plan.
const HOUSES := [
	[24, -21, 7.0, 6.0, 0, "two_room"], [62, -26.5, 7.4, 5.4, 0, "hall"], [14, 19, 6.6, 5.0, 180, "hall"],
	[66, 8, 6.4, 5.4, 90, "two_room"], [100, 5, 7.0, 5.2, 180, "hall"], [-98, 20, 6.6, 5.0, 180, "hall"]]
## The rest of the crowd of roofs: x, z, wide, deep, high, turned (degrees). Not entered.
const HUTS := [
	[43, -26, 6.4, 5.0, 2.8, 0], [30, 23.5, 6.0, 4.8, 2.8, 180], [77, 28, 7.0, 5.0, 2.8, 180], [93, 24, 6.2, 5.0, 2.8, 180], [108, -27, 6.6, 5.0, 2.8, 0], [66, -5, 6.0, 5.0, 2.8, 90],
	[137, 14, 6.4, 5.0, 2.8, 180], [-78, -19, 6.4, 5.0, 2.8, 0], [-114, 18, 6.2, 4.8, 2.8, 180],
	[31, -23, 6.6, 5.4, 2.8, 0], [36.8, -20, 5.4, 5.0, 2.7, 0], [50, -29, 6.2, 5.0, 3.0, 0], [56, -24, 5.0, 4.6, 2.7, 0], [69.5, -30, 6.2, 5.0, 5.2, 0], [75, -31.5, 5.6, 4.6, 2.9, 0],
	[52, -14, 6.2, 5.0, 2.8, 90], [57, -8, 5.4, 5.0, 2.8, 90], [57, 14, 6.0, 5.0, 2.9, 90], [59, 1, 5.2, 4.8, 2.7, 90],
	[70, 21, 5.4, 4.8, 4.9, 180], [82, 14, 6.4, 5.0, 2.8, 180], [90, 16, 5.6, 4.8, 2.7, 180], [76, 4, 5.8, 5.2, 2.8, 90], [84, 4.5, 5.4, 4.8, 2.9, 180], [92, 4, 5.6, 5.0, 2.7, 180],
	[100, -29, 6.0, 4.8, 2.8, 0], [116, -26, 6.2, 5.0, 4.8, 0], [124, -24, 5.6, 4.6, 2.8, 0], [101, 13, 5.6, 5.0, 2.8, 180], [122, 27, 6.0, 4.6, 2.8, 180], [131, 23, 5.8, 4.8, 2.8, 180], [139, 22.5, 5.2, 4.6, 2.9, 180],
	[8, -19, 5.6, 5.0, 2.7, 0], [22, 24, 5.6, 4.6, 2.8, 180], [-85, -19, 5.8, 4.8, 2.7, 0], [-90, 20, 5.6, 4.8, 2.8, 180], [-106, 19, 5.4, 4.6, 2.7, 180], [-112, -15, 5.6, 4.8, 2.8, 0], [-72, -18, 5.2, 4.6, 2.8, 0]]
const CLAY := {"stair": 0.35, "window": 0.8, "wall": Color(1.34, 1.36, 1.36), "clay": Color(1.12, 1.1, 1.08)}

var land: DimdimLand
var houses: Array[Node3D] = []
var spots := {}                         ## name -> Vector3, where things of the story are
var outer_tower: Node3D                 ## falls first
var rubble: Node3D
var pool_water: MeshInstance3D
var suluk_water: MeshInstance3D
var melt_water: MeshInstance3D
var doors: Array = []                  ## of the HUTS


func _init(l: DimdimLand) -> void:
	land = l
	name = "Dimdim"


func build() -> void:
	_main_castle()
	await LoadPacer.breathe()
	_lower_castle()
	_suluk()
	_buzluk()
	await LoadPacer.breathe()
	_pool()
	_mosque()
	_lords_house()
	_stores()
	_stable()
	await LoadPacer.breathe()
	for i in HOUSES.size():
		_house(i)
		if i % 4 == 3:
			await LoadPacer.breathe()
	doors.resize(HUTS.size())
	var quarters := [-1000.0, 0.0, 54.0, 80.0, 97.0, 1000.0]      # each is drawn by itself, and only when it is looked at
	for q in quarters.size() - 1:
		var m := EraMason.new(self, "Huts%d" % q)
		for i in HUTS.size():
			var h: Array = HUTS[i]
			if h[0] >= quarters[q] and h[0] < quarters[q + 1]:
				doors[i] = EraHut.build(m, at(Vector2(h[0], h[1])), Vector3(h[2], h[4], h[3]), deg_to_rad(float(h[5])), "plaster" if i % 3 == 1 else "stone", i)
		m.done()
		await LoadPacer.breathe()
	_outer_tower()


func at(p: Vector2, up := 0.0) -> Vector3:
	return Vector3(p.x, land.height(p.x, p.y) + up, p.y)


# --- the walls ----------------------------------------------------------------

func _main_castle() -> void:
	var m := EraMason.new(self, "MainCastle")
	var y := MAIN - 1.6
	var n := MAIN_RING.size()
	for i in n:
		var a := MAIN_RING[i]
		var b := MAIN_RING[(i + 1) % n]
		m.tower(Vector3(a.x, y - 0.8, a.y), 0.52 if i != 3 and i != 4 else 0.62, 0.86 if i != 3 and i != 4 else 1.15)
		m.turned("stone", Vector3(a.x, y - 9.0, a.y), PackedVector2Array([Vector2(5.4, 0.0), Vector2(4.4, 9.0)]), 20)
		if i == n - 1:
			continue             # the strong inner wall is its own
		if a == Vector2(66, 35):
			_gate(m, a, b, SOUTH_GATE, y)
			continue
		if a == Vector2(152, -21):
			_gate(m, a, b, EAST_GATE, y)
			continue
		m.curtain(Vector3(a.x, y, a.y), Vector3(b.x, y, b.y))
	# the inner wall between the castles, higher and doubled, with its own gate
	var a := MAIN_RING[-1]
	var b := MAIN_RING[0]
	_gate(m, a, b, Vector2(2, 2), y - 1.2, 1.18)
	# stairs up to the walls' walk
	m.stairs("stone", Vector3(86.6, MAIN, 28.4), Vector3(98, MAIN + 6.9, 33.0), 1.8)
	m.stairs("stone", Vector3(146.4, MAIN, 6), Vector3(150.6, MAIN + 6.7, 16.6), 1.8)
	# the tall tower over the eastern gate
	m.tower(Vector3(146, MAIN - 1.5, -13.5), 0.60, 1.62)
	spots.south_gate = Vector3(52, MAIN, 29)
	spots.east_gate = Vector3(147, MAIN, 0)
	# planks over the broken top of the wall, for those who fight from it
	m.box("wood", Vector3(102.4, MAIN + 6.86, 33.6), Vector3(8.4, 0.12, 3.4), 0.0, true, Color(0.62, 0.55, 0.48))
	spots.wall_top = Vector3(101, MAIN + 6.92, 34.0)
	spots.inner_gate = Vector3(5, MAIN, 2)
	m.done()


## A wall from a to b with a gateway at g.
func _gate(m: EraMason, a: Vector2, b: Vector2, g: Vector2, y: float, tall := 1.0) -> void:
	var dir := (b - a).normalized()
	var piece: Mesh = load(EraMason.FORT % "wall_thin_gate_01")
	var wide := 7.41
	var l := g - dir * wide * 0.5
	var r := g + dir * wide * 0.5
	var ground := land.height(g.x, g.y)
	if a.distance_to(l) > 2.0:
		m.curtain(Vector3(a.x, y, a.y), Vector3(l.x, y, l.y))
	if b.distance_to(r) > 2.0:
		m.curtain(Vector3(r.x, y, r.y), Vector3(b.x, y, b.y))
	var yaw := atan2(dir.x, dir.y)
	var basis := Basis(Vector3.UP, yaw).scaled_local(Vector3(1.35, tall, 1.0))
	m.piece(piece, Transform3D(basis, Vector3(l.x, ground - 0.2, l.y) - basis * Vector3(1.25, 0, 0)))
	# two leaves of planks, iron-bound, standing open
	var inward := Vector2(-dir.y, dir.x)
	if inward.dot(Vector2(76, 0) - g if a.x > -50.0 else Vector2(-95, 0) - g) < 0.0:
		inward = -inward
	for s: float in [-1.0, 1.0]:
		var p := g + dir * s * 1.75 + inward * 2.6
		m.box("wood", Vector3(p.x, ground + 1.6, p.y), Vector3(0.14, 3.2, 1.55), atan2(inward.x, inward.y), true, Color(0.62, 0.55, 0.48))
		for h: float in [0.6, 1.6, 2.6]:
			m.box("iron", Vector3(p.x, ground + h, p.y), Vector3(0.17, 0.10, 1.56), atan2(inward.x, inward.y), false)


func _lower_castle() -> void:
	var m := EraMason.new(self, "LowerCastle")
	var y := LOWER - 1.8
	for i in 4:
		m.tower(Vector3(LOWER_RING[i].x, land.height(LOWER_RING[i].x, LOWER_RING[i].y) - 2.0, LOWER_RING[i].y), 0.46, 0.78)
	for i in 3:
		var a := LOWER_RING[i]
		var b := LOWER_RING[i + 1]
		if i == 1:
			_gate(m, a, b, Vector2(-124, -1), y)
		else:
			m.curtain(Vector3(a.x, y, a.y), Vector3(b.x, y, b.y))
	# walls climbing between the two castles
	for s: float in [-1.0, 1.0]:
		var from := Vector2(-66, 26 * s)
		var to := Vector2(2, 27.5 * s)
		for k in 5:
			var p := from.lerp(to, k / 5.0)
			var q := from.lerp(to, (k + 1) / 5.0)
			var h := land.height((p.x + q.x) * 0.5, p.y * 0.92) - 2.4
			if s < 0.0:
				m.curtain(Vector3(q.x, h, q.y), Vector3(p.x, h, p.y))
			else:
				m.curtain(Vector3(p.x, h, p.y), Vector3(q.x, h, q.y))
	spots.west_gate = at(Vector2(-120, -1))
	m.done()


# --- the water of the fortress ---------------------------------------------------

static func water_sheet(r: Vector2, round_ := false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	if round_:
		var c := CylinderMesh.new()
		c.top_radius = r.x
		c.bottom_radius = r.x
		c.height = 0.02
		c.radial_segments = 28
		mi.mesh = c
	else:
		var p := PlaneMesh.new()
		p.size = r * 2.0
		mi.mesh = p
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.10, 0.15, 0.15, 0.86)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 0.06
	m.metallic_specular = 0.6
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 220.0
	return mi


## The hidden stair down from the west gate, and the cistern under its dome.
func _suluk() -> void:
	var m := EraMason.new(self, "Suluk")
	var c := at(SULUK)
	var top := at(Vector2(-129, -1))
	# steps cut down between two low walls
	var foot := Vector3(-146.6, c.y + 0.1, -2)
	m.stairs("stone", foot, Vector3(top.x, top.y + 0.05, -1.5), 2.2)
	for s: float in [-1.0, 1.0]:
		for k in 6:
			var p := foot.lerp(Vector3(top.x, top.y, -1.5), (k + 0.5) / 6.0)
			m.box("stone", p + Vector3(0, 0.7, s * 1.5), Vector3(3.2, 2.8, 0.6), 0.0, true, Color(0.9, 0.9, 0.9))
	# the drum, its door toward the stair, and the dome
	var r := 5.6
	m.ring("stone", c, r, 0.95, 3.0, 0.0, 1.6, 22)
	var dome := PackedVector2Array()
	var under := PackedVector2Array()
	for i in 10:
		var a := PI * 0.5 * i / 9.0
		dome.append(Vector2(cos(a) * (r + 0.55) + 0.02, 3.0 + sin(a) * 3.3))
		under.append(Vector2(cos(a) * (r - 0.35) + 0.02, 2.9 + sin(a) * 2.9))
	m.turned("stone", c, dome, 26, false, true)
	m.turned("plaster", c, under, 26, true, false, Color(0.75, 0.72, 0.68))
	m.box("stone", c + Vector3(r + 0.1, 2.45, 0), Vector3(1.5, 0.5, 2.4))
	# the pool: a kerb, and the water a little below it
	m.ring("stone", c + Vector3(-0.9, -0.85, 0), 2.9, 0.5, 1.2, INF, 0.0, 18, Color(0.8, 0.82, 0.84))
	m.box("floor", c + Vector3(0, -0.10, 0), Vector3(2.0 * r, 0.36, 2.0 * r), 0.0, false, Color(0.7, 0.7, 0.72))
	suluk_water = water_sheet(Vector2(2.7, 2.7), true)
	suluk_water.position = c + Vector3(-0.9, 0.10, 0)
	m.root.add_child(suluk_water)
	# where the spring comes out of the rock
	m.box("stone", c + Vector3(-4.7, 0.9, 0), Vector3(0.7, 1.8, 1.6), 0.0, true, Color(0.75, 0.76, 0.78))
	m.box("dark", c + Vector3(-4.34, 0.8, 0), Vector3(0.05, 0.5, 0.4), 0.0, false)
	for p: Vector3 in [Vector3(3.6, 0, 2.6), Vector3(3.9, 0, 1.7), Vector3(3.4, 0, -2.8)]:
		var j := EraThings.make("water_jar")
		j.position = c + p
		m.root.add_child(j)
	# its guard tower
	var t := at(SULUK_TOWER)
	m.tower(t - Vector3(0, 1.4, 0), 0.40, 0.72)
	spots.suluk = c + Vector3(3.0, 0.05, 0)
	spots.suluk_door = Vector3(c.x + r + 1.4, c.y, c.z)
	spots.suluk_stair = top
	spots.suluk_kerb = c + Vector3(2.2, 0.05, 0)
	m.done()


## The snow store: a sunk round room under a low dome, the pool below it
## where the melt runs together.
func _buzluk() -> void:
	var m := EraMason.new(self, "Buzluk")
	var c := at(BUZLUK)
	var r := 4.6
	m.ring("stone", c, r, 1.1, 2.4, PI * 0.5, 1.6, 20)
	var dome := PackedVector2Array()
	var under := PackedVector2Array()
	for i in 9:
		var a := PI * 0.5 * i / 8.0
		dome.append(Vector2(cos(a) * (r + 0.7) + 0.02, 2.4 + sin(a) * 2.0))
		under.append(Vector2(cos(a) * (r - 0.4) + 0.02, 2.3 + sin(a) * 1.7))
	m.turned("roof", c, dome, 24, false, true)
	m.turned("stone", c, under, 24, true, false, Color(0.7, 0.7, 0.72))
	m.box("stone", c + Vector3(0, 2.3, r + 0.2), Vector3(2.4, 0.45, 1.6))
	var snow := EraThings.make("snow_pit", 80.0)
	snow.position = c + Vector3(0, -0.1, -1.1)
	m.root.add_child(snow)
	# a gutter out to the pool
	m.box("stone", c + Vector3(0.0, 0.03, r + 3.4), Vector3(0.5, 0.12, 5.0), 0.0, false, Color(0.8, 0.8, 0.82))
	var p := c + Vector3(0, 0, r + 8.2)
	p.y = land.height(p.x, p.z)
	for e: Array in [[Vector3(0, 0, -2.2), Vector3(5.6, 0.9, 0.5)], [Vector3(0, 0, 2.2), Vector3(5.6, 0.9, 0.5)], [Vector3(-2.6, 0, 0), Vector3(0.5, 0.9, 4.0)], [Vector3(2.6, 0, 0), Vector3(0.5, 0.9, 4.0)]]:
		m.box("stone", p + e[0] + Vector3(0, 0.05, 0), e[1])
	melt_water = water_sheet(Vector2(2.4, 2.0))
	melt_water.position = p + Vector3(0, 0.34, 0)
	m.root.add_child(melt_water)
	spots.buzluk = c + Vector3(0, 0.05, 1.8)
	spots.buzluk_door = c + Vector3(0, 0, r + 1.6)
	spots.melt_pool = p + Vector3(3.6, 0, 0)
	m.done()


## The great open pool that holds the rain and the snow, about two hundred
## people's water for a day.
func _pool() -> void:
	var m := EraMason.new(self, "Pool")
	var c := Vector3(POOL.x, MAIN, POOL.y)
	c.y = land.height(c.x, c.z)
	var w := 8.0
	var d := 5.0
	for e: Array in [[Vector3(0, 0, -d), Vector3(w * 2.0 + 1.4, 1.3, 0.7)], [Vector3(0, 0, d), Vector3(w * 2.0 + 1.4, 1.3, 0.7)], [Vector3(-w, 0, 0), Vector3(0.7, 1.3, d * 2.0)], [Vector3(w, 0, 0), Vector3(0.7, 1.3, d * 2.0)]]:
		m.box("stone", c + e[0] + Vector3(0, 0.05, 0), e[1])
	m.box("stone", c + Vector3(w + 0.9, 0.18, 0), Vector3(0.9, 0.36, 3.0))
	pool_water = water_sheet(Vector2(w - 0.3, d - 0.3))
	pool_water.position = c + Vector3(0, 0.5, 0)
	m.root.add_child(pool_water)
	spots.pool = c + Vector3(w + 1.9, 0, 0)
	m.done()


# --- the buildings --------------------------------------------------------------

func _mosque() -> void:
	var c := at(MOSQUE)
	var m := EraMason.new(self, "Mosque", c)
	const W := 12.0
	const D := 9.0
	const H := 4.2
	# walls, with a wide doorway in the south and small windows left between
	m.box("stone", Vector3(0, H * 0.5 - 0.5, -D * 0.5), Vector3(W, H + 1.0, 0.8))
	for s: float in [-1.0, 1.0]:
		m.box("stone", Vector3(s * W * 0.5, H * 0.5 - 0.5, 0), Vector3(0.8, H + 1.0, D))
		m.box("stone", Vector3(s * (W * 0.25 + 0.55), H * 0.5 - 0.5, D * 0.5), Vector3(W * 0.5 - 1.1, H + 1.0, 0.8))
	m.box("stone", Vector3(0, H - 0.6, D * 0.5), Vector3(2.4, 1.2, 0.8))
	m.box("wood", Vector3(0, H - 1.3, D * 0.5), Vector3(2.6, 0.24, 0.9), 0.0, false)
	# a flat earth roof on beams and four posts
	m.box("roof", Vector3(0, H + 0.2, 0), Vector3(W + 0.8, 0.4, D + 0.8))
	for i in 11:
		m.box("wood", Vector3(-W * 0.5 + 0.6 + i * (W - 1.2) / 10.0, H - 0.1, 0), Vector3(0.18, 0.2, D + 1.4), 0.0, false, Color(0.7, 0.62, 0.52))
	for x: float in [-2.6, 2.6]:
		for z: float in [-1.6, 1.8]:
			m.box("wood", Vector3(x, H * 0.5, z), Vector3(0.28, H, 0.28), 0.0, true, Color(0.75, 0.66, 0.55))
			m.box("wood", Vector3(x, H - 0.35, z), Vector3(1.0, 0.24, 0.30), 0.0, false, Color(0.75, 0.66, 0.55))
	# the niche that shows the way to pray; Mecca lies to the south-west of here
	m.turned("plaster", Vector3(-W * 0.5 + 0.42, 0.0, 1.2), PackedVector2Array([Vector2(0.75, 0.0), Vector2(0.75, 1.9), Vector2(0.45, 2.4), Vector2(0.05, 2.6)]), 12, true, false, Color(1, 1, 1), -PI * 0.5, PI * 0.5)
	m.box("plaster", Vector3(0, 0.02, 0), Vector3(W - 0.8, 0.06, D - 0.8), 0.0, false, Color(0.85, 0.82, 0.78))
	# a short square minaret, as a hill castle would have
	m.box("stone", Vector3(W * 0.5 - 0.6, 3.6, D * 0.5 - 0.6), Vector3(2.0, 9.2, 2.0))
	m.box("stone", Vector3(W * 0.5 - 0.6, 8.35, D * 0.5 - 0.6), Vector3(2.4, 0.3, 2.4))
	for a: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		m.box("wood", Vector3(W * 0.5 - 0.6 + a.x * 0.8, 9.2, D * 0.5 - 0.6 + a.y * 0.8), Vector3(0.18, 1.6, 0.18), 0.0, false)
	m.box("roof", Vector3(W * 0.5 - 0.6, 10.1, D * 0.5 - 0.6), Vector3(2.5, 0.25, 2.5), 0.0, false)
	for i in 6:
		m.box("felt" if i % 2 == 0 else "red_cloth", Vector3(-4.0 + i * 1.6, 0.07, -0.4), Vector3(1.3, 0.03, 6.0), 0.0, false)
	spots.mosque = c + Vector3(0, 0, D * 0.5 + 1.8)
	m.done()


## The lord's house: two storeys round a deep open porch.
func _lords_house() -> void:
	var c := at(LORDS_HOUSE)
	var m := EraMason.new(self, "LordsHouse", c)
	m.frame = Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3.ZERO)        # it looks west, over the castle
	for s: float in [-1.0, 1.0]:
		m.box("stone", Vector3(s * 5.2, 1.3, 0), Vector3(5.2, 4.2, 8.4))
		m.box("plaster", Vector3(s * 5.2, 4.9, 0), Vector3(5.0, 3.0, 8.2))
		m.box("roof", Vector3(s * 5.2, 6.6, 0), Vector3(5.8, 0.4, 9.0))
		for k in 7:
			m.box("wood", Vector3(s * 5.2, 6.3, -3.8 + k * 1.27), Vector3(6.4, 0.18, 0.18), 0.0, false, Color(0.72, 0.64, 0.54))
		for y: float in [1.8, 5.0]:
			for x: float in [-1.2, 1.2]:
				m.box("dark", Vector3(s * 5.2 + x, y, 4.12), Vector3(0.62, 1.05, 0.22), 0.0, false)
				m.box("wood", Vector3(s * 5.2 + x, y + 0.62, 4.24), Vector3(1.0, 0.16, 0.16), 0.0, false)
				m.box("wood", Vector3(s * 5.2 + x, y, 4.24), Vector3(0.05, 1.05, 0.05), 0.0, false)
	# the porch between: open to the front, two tall posts, a carpeted floor
	m.box("stone", Vector3(0, 2.6, -3.6), Vector3(5.4, 7.2, 1.0))
	m.box("roof", Vector3(0, 6.7, 0), Vector3(5.4, 0.4, 9.0))
	m.box("stone", Vector3(0, 0.12, 0.6), Vector3(5.2, 0.5, 8.0))
	m.box("stone", Vector3(0, -0.05, 5.0), Vector3(5.2, 0.4, 1.0))
	for x: float in [-1.5, 1.5]:
		m.box("wood", Vector3(x, 3.4, 4.2), Vector3(0.32, 6.4, 0.32), 0.0, true, Color(0.75, 0.66, 0.55))
		m.box("wood", Vector3(x, 6.2, 4.2), Vector3(1.4, 0.3, 0.36), 0.0, false, Color(0.75, 0.66, 0.55))
	m.box("red_cloth", Vector3(0, 0.39, -0.6), Vector3(3.6, 0.03, 4.6), 0.0, false)
	m.box("ochre_cloth", Vector3(0, 0.40, -0.6), Vector3(3.0, 0.03, 4.0), 0.0, false)
	m.box("blue_cloth", Vector3(0, 0.41, -0.6), Vector3(2.6, 0.03, 3.6), 0.0, false)
	spots.lords_house = c + Vector3(-7.4, 0, 0)
	spots.lords_roof = c + Vector3(-3.2, 6.95, 0.6)      # where he is seen, from all over the castle
	m.done()


## The storehouse: grain, jars, straw, wood.
func _stores() -> void:
	var c := at(STORES)
	var h := RojanHouse.build("stone", 9.0, 6.0, 3.0, 811, "hall", CLAY)
	h.position = c
	h.rotation.y = PI
	h.name = "Stores"
	add_child(h)
	var m := EraMason.new(self, "StoresYard", c)
	for i in 7:
		_thing(m.root, "grain_sack", Vector3(-3.6 + i * 0.52, 0, -4.4 - 0.5 * (i % 2)), i * 0.7)
	for i in 4:
		_thing(m.root, "big_jar", Vector3(3.2 + (i % 2) * 0.85, 0, -4.2 - 0.85 * (i / 2)), i * 1.1)
	_thing(m.root, "firewood", Vector3(5.6, 0, 0.4), 0.0)
	_thing(m.root, "firewood", Vector3(5.6, 0, 1.6), 0.05)
	_thing(m.root, "hay", Vector3(-6.0, 0, 0.6), 0.4)
	for i in 5:
		_thing(m.root, "straw_bundle", Vector3(-5.2 + i * 0.4, 0, -1.6), i * 0.9)
	_thing(m.root, "arms_rack", Vector3(-1.2, 0, -3.35), PI)
	_thing(m.root, "ladle", Vector3(2.72, 0.62, -4.2), PI * 0.5)
	spots.stores = c + Vector3(0, 0, -6.2)
	m.done()


## A long open shed for the horses, and their trough.
func _stable() -> void:
	var c := at(STABLE)
	var m := EraMason.new(self, "Stable", c)
	m.box("stone", Vector3(0, 1.2, 4.6), Vector3(13.0, 4.0, 0.7))
	for s: float in [-1.0, 1.0]:
		m.box("stone", Vector3(s * 6.4, 1.2, 2.2), Vector3(0.7, 4.0, 5.2))
	for i in 5:
		m.box("wood", Vector3(-6.0 + i * 3.0, 1.35, -0.2), Vector3(0.24, 3.2, 0.24), 0.0, true, Color(0.72, 0.64, 0.54))
	m.box("wood", Vector3(0, 2.85, -0.2), Vector3(13.0, 0.24, 0.26), 0.0, false, Color(0.72, 0.64, 0.54))
	m.box("roof", Vector3(0, 3.15, 2.2), Vector3(13.6, 0.35, 5.8), 0.0, true, Color.WHITE)
	m.box("wood", Vector3(0, 0.45, 3.7), Vector3(11.0, 0.5, 0.7), 0.0, true, Color(0.7, 0.62, 0.52))
	m.box("straw", Vector3(0, 0.72, 3.7), Vector3(10.6, 0.12, 0.5), 0.0, false)
	_thing(m.root, "hay", Vector3(8.4, 0, 1.2), 0.0)
	spots.stable = c + Vector3(0, 0, -2.6)
	m.done()


func _house(i: int) -> void:
	var s: Array = HOUSES[i]
	var p := at(Vector2(s[0], s[1]))
	var h := RojanHouse.build("plaster" if i % 3 == 1 else "stone", s[2], s[3], 2.8 + 0.1 * (i % 3), 1609 + i * 17, s[5], CLAY)
	h.name = "House%d" % i
	h.position = p + Vector3(0, 0.05, 0)
	h.rotation.y = deg_to_rad(float(s[4]))
	add_child(h)
	houses.append(h)
	if i == 0:
		spots.home = h.transform * (h.get_meta("door") as Vector3) + Vector3(0, 0, 1.4)


func _thing(parent: Node3D, kind: String, p: Vector3, yaw := 0.0, size := 1.0) -> MeshInstance3D:
	var t := EraThings.make(kind)
	t.position = p
	t.rotation.y = yaw
	t.scale = Vector3.ONE * size
	parent.add_child(t)
	return t


## The large tower by itself on the eastern neck, the first thing an army meets.
func _outer_tower() -> void:
	var c := at(OUTER_TOWER)
	var m := EraMason.new(self, "OuterTower")
	m.tower(c - Vector3(0, 2.2, 0), 0.82, 1.12)
	outer_tower = m.done()
	# what is left of it after the guns
	var r := EraMason.new(self, "Rubble")
	var rng := RandomNumberGenerator.new()
	rng.seed = 1610
	r.tower(c - Vector3(0, 5.6, 0), 0.82, 0.55)
	for i in 46:
		var a := rng.randf() * TAU
		var d := rng.randf_range(4.0, 13.0)
		var p := c + Vector3(cos(a) * d + 2.0, 0, sin(a) * d)
		p.y = land.height(p.x, p.z) + 0.1
		var z := rng.randf_range(0.35, 1.3) * (1.4 - d / 16.0)
		r.box("stone", p, Vector3(z * 1.3, z * 0.8, z), rng.randf() * TAU, z > 0.7, Color(0.9, 0.9, 0.9), Vector2(rng.randf_range(-0.4, 0.4), rng.randf_range(-0.4, 0.4)))
	rubble = r.done()
	fallen(false)
	spots.outer_tower = c + Vector3(-8.0, 0, 6.0)


func fallen(yes: bool) -> void:
	for pair: Array in [[outer_tower, not yes], [rubble, yes]]:
		var n: Node3D = pair[0]
		n.visible = pair[1]
		for b: Node in n.find_children("*", "StaticBody3D", true, false):
			(b as StaticBody3D).process_mode = Node.PROCESS_MODE_INHERIT if pair[1] else Node.PROCESS_MODE_DISABLED
			(b as StaticBody3D).collision_layer = 1 if pair[1] else 0
