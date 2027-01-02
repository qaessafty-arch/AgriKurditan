class_name AraratTents
extends Node3D
## Where people live between the two mountains: seven black tents on the
## pasture with a loom, a fold and the herd's things about them; the fighters'
## camp behind the first lava with a cave in it, a copying press and a line of
## printed sheets; and the rings of stones that are left.

const P := AraratLand.PASTURE
const C := AraratLand.CAMP
const CAVE := AraratLand.CAVE
const HOME := Vector2(-4, -2)
## Each: where it stands, how it is turned. The first is the family's.
const TENTS := [[HOME, 0.1], [Vector2(-18, -8), 0.35], [Vector2(10, -10), -0.25], [Vector2(22, 0), -0.6], [Vector2(-22, 8), 0.7], [Vector2(14, 14), -2.6], [Vector2(-12, 20), 2.8]]

var land: AraratLand
var spots := {}
var fronts: Array = []                 ## [middle, size, yaw, door, number]
var pitched: Node3D
var ring: Node3D                       ## what is left of them
var bare: Node3D                       ## the family's place while the tent is not up yet
var camp: Node3D


func _init(l: AraratLand) -> void:
	land = l
	name = "Tents"


func build() -> void:
	for n: String in ["Pitched", "Ring", "Bare", "Camp"]:
		var g := Node3D.new()
		g.name = n
		add_child(g)
	pitched = $Pitched
	ring = $Ring
	bare = $Bare
	camp = $Camp
	_pasture()
	await LoadPacer.breathe()
	_fold()
	_camp()


func at(p: Vector2, up := 0.0) -> Vector3:
	return Vector3(p.x, land.height(p.x, p.y) + up, p.y)


func thing(parent: Node3D, kind: String, p: Vector2, yaw := 0.0, size := 1.0, seen := 110.0) -> MeshInstance3D:
	var t := EraThings.make(kind, seen)
	t.position = at(p)
	t.rotation.y = yaw
	t.scale = Vector3.ONE * size
	parent.add_child(t)
	return t


func _tent(parent: Node3D, p: Vector2, yaw: float, size := 1.25) -> void:
	thing(parent, "black_tent", p, yaw, size, Settings.phone_value(260.0, 900.0))
	var b := Basis(Vector3.UP, yaw)
	for w: Array in [[Vector3(0, 0, -1.9), Vector3(5.6, 1.6, 0.3)], [Vector3(-2.9, 0, -0.2), Vector3(0.3, 1.8, 3.2)], [Vector3(2.9, 0, -0.2), Vector3(0.3, 1.8, 3.2)]]:
		var q := b * ((w[0] as Vector3) * size)
		var body := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var s := BoxShape3D.new()
		s.size = (w[1] as Vector3) * size
		cs.shape = s
		cs.position.y = s.size.y * 0.5
		body.position = at(p + Vector2(q.x, q.z))
		body.rotation.y = yaw
		body.add_child(cs)
		parent.add_child(body)
	var side := b * Vector3(4.7, 0, 0.9)
	thing(parent, "reed_screen", p + Vector2(side.x, side.z), yaw + 0.25, 1.0, 70.0)


func _pasture() -> void:
	for i in TENTS.size():
		var p: Vector2 = P + TENTS[i][0]
		var yaw: float = TENTS[i][1]
		if i == 0:
			var home := Node3D.new()
			home.name = "Home"
			pitched.add_child(home)
			_tent(home, p, yaw, 1.35)
		else:
			_tent(pitched, p, yaw)
		thing(ring, "tent_ring", p, yaw, 1.1, 160.0)
		var door := Basis(Vector3.UP, yaw) * Vector3(0, 0, 4.4)
		fronts.append([p, Vector2(8.0, 5.0), yaw, p + Vector2(door.x, door.z), i])
	# the family's place on the day they arrive
	for q: Array in [["bundle", Vector2(-1.4, 1.0), 0.4], ["quilts", Vector2(1.8, 0.4), 0.1], ["timber_pile", Vector2(-3.6, -0.4), 1.2], ["copper_pot", Vector2(0.6, 1.6), 0.0], ["water_skin", Vector2(2.6, 1.8), 0.8], ["cradle", Vector2(-2.4, 2.2), 0.5]]:
		thing(bare, q[0], P + HOME + q[1], q[2])
	var h := P + HOME
	for q: Array in [["ground_loom", Vector2(7.6, 5.4), 1.3], ["churn", Vector2(-4.6, 5.6), 0.4], ["cooking", Vector2(1.6, 6.0), 0.2], ["sitting_rug", Vector2(-0.8, 8.2), 0.1], ["wool", Vector2(9.6, 2.6), 0.8], ["spindle", Vector2(6.0, 7.0), 0.3]]:
		thing(pitched, q[0], h + q[1], q[2])
	spots.home = at(h + Vector2(0.2, 2.0))
	spots.home_in = at(h + Vector2(0.4, -0.4))
	spots.home_fire = at(h + Vector2(1.6, 6.0))
	spots.loom = at(h + Vector2(8.6, 6.6))
	spots.churn = at(h + Vector2(-4.4, 6.8))
	spots.pasture = at(P + Vector2(2.0, 6.0))
	spots.pasture_edge = at(P + Vector2(-16.0, -22.0))
	spots.pool = at(AraratLand.POOL + Vector2(-8.6, 3.4))
	spots.pool_side = at(AraratLand.POOL + Vector2(-4.0, 9.4))
	spots.low = at(AraratLand.LOW)
	spots.low_side = at(AraratLand.LOW + Vector2(6.0, -4.0))


## The herd's ring for the night, of stones from the lava.
func _fold() -> void:
	var m := EraMason.new(self, "Fold")
	m.seen = Settings.phone_value(150.0, 420.0)
	var line: Array = []
	for i in 17:
		var a := 2.4 + i * TAU / 19.0
		line.append(P + Vector2(34, 26) + Vector2(cos(a) * 11.0, sin(a) * 8.5))
	HandrenWar.loose_wall_of(m, land, line, 0.9, AraratWar.BLACK)
	m.done()
	spots.fold = at(P + Vector2(34, 26))
	spots.fold_gate = at(P + Vector2(24.0, 18.0))


# --- the fighters' camp -----------------------------------------------------------------------

func _camp() -> void:
	for q: Array in [[Vector2(8, -4), -0.5], [Vector2(-4, -12), 0.1], [Vector2(12, 8), -1.2]]:
		_tent(camp, C + q[0], q[1], 1.1)
	for q: Array in [["copying_press", Vector2(-9.0, 2.0), 0.5], ["sheets_drying", Vector2(-12.6, 5.0), 1.1], ["rifles_leaning", Vector2(3.6, 1.4), 0.2], ["cartridge_box", Vector2(4.8, 2.4), 0.6], ["cooking", Vector2(0.0, 3.0), 0.0], ["field_phone", Vector2(-6.4, -1.6), 0.4], ["saddle_bag", Vector2(6.4, 4.6), 0.9], ["firewood", Vector2(2.4, 6.4), 0.5], ["sitting_rug", Vector2(-2.0, 4.6), 0.3]]:
		thing(camp, q[0], C + q[1], q[2])
	var flag := thing(camp, "mountain_flag", AraratLand.FLAG, 0.4, 1.3, 900.0)
	flag.name = "Flag"
	spots.camp = at(C + Vector2(0.0, 7.0))
	spots.camp_fire = at(C + Vector2(0.0, 3.0))
	spots.press = at(C + Vector2(-8.2, 3.6))
	spots.lines = at(C + Vector2(-11.4, 6.6))
	spots.flag = at(AraratLand.FLAG)
	_cave()


func _cave() -> void:
	var c := at(CAVE)
	var root := Node3D.new()
	root.name = "Cave"
	add_child(root)
	for r: Array in [["boulder_01", -5.8, -1.6, 7.4, 0.4, 0.0], ["boulder_01", 6.0, -1.8, 7.8, 2.1, 0.0], ["boulder_01", 0.2, -6.0, 9.8, 3.3, 0.0], ["boulder_01", 0.0, -2.8, 12.4, 1.2, 1.9], ["rock_09", 8.6, 2.8, 3.4, 0.9, 0.0], ["rock_07", -8.4, 2.6, 3.0, 2.2, 0.0]]:
		var mesh: Mesh = load(EraMason.ROCK % [r[0], r[0]])
		var a := mesh.get_aabb()
		var s: float = float(r[3]) / maxf(a.size.x, a.size.z)
		var mi := MeshInstance3D.new()
		mi.mesh = EraGreen.shaded(mesh, AraratCountry.LAVA)
		var flat := Vector3(1.0, 1.0 if r[5] == 0.0 else 0.42, 1.0)
		mi.basis = Basis(Vector3.UP, r[4]).scaled(flat * s)
		# each on its own ground: the hill falls away beside the mouth
		var foot := c.y if r[5] > 0.0 else minf(c.y, at(CAVE + Vector2(r[1], r[2])).y)
		mi.position = Vector3(c.x, foot, c.z) + Vector3(r[1], float(r[5]) - (a.position.y + (a.size.y * 0.12 if r[5] == 0.0 else 0.0)) * s * flat.y, r[2])
		root.add_child(mi)
		mi.create_trimesh_collision()
	for q: Array in [["quilts", -2.6, -2.0, 0.4], ["grain_sack", 2.4, -2.4, 0.3], ["oil_lamp", 1.4, 0.2, 0.0], ["bundle", -3.2, 0.8, 0.8]]:
		thing(root, q[0], CAVE + Vector2(q[1], q[2]), q[3], 1.0, 45.0)
	spots.cave = at(CAVE + Vector2(-0.4, 4.8))
	spots.cave_in = at(CAVE + Vector2(-0.6, -0.4))


func put(state: Dictionary) -> void:
	var up: bool = state.get("tents", true)
	DimdimCountry._show(pitched, up)
	DimdimCountry._show(pitched.get_node("Home") as Node3D, up and not state.get("arriving", false))
	DimdimCountry._show(bare, state.get("arriving", false))
	DimdimCountry._show(ring, not up)
	DimdimCountry._show(camp, state.get("fighters", false))
