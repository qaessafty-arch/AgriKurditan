class_name VaultLayout
extends RefCounted
## The crown vault's floor plan and its shell (M2.5): floors, walls,
## ceilings and their colliders, plus the fixed set dressing. The vault is
## built away from the island (at `origin`, above the kill height) and
## reached through the door in the crown vault mound.
##
## Local coordinates: +X east, -Z deeper (north), floor at y = 0.
##
##   throne room   x -12..12  z -70..-44   boss arena, throne at the north
##        | gate G2 (opens when the knights fall)
##   antechamber   x  -6..6   z -44..-34   two cinder knights
##        |
##   vent corridor x  -2..2   z -34..-14   four fire vents; a cracked stone
##        |                                 in the east wall hides a room
##        |   secret room x 2..8, z -27..-21 (the king's hoard)
##        | gate G1 (the lever puzzle)
##   hall of levers x -7..7   z -14..0     arrival; inscription and levers

const WALL := 0.6

## name -> [x0, z0, x1, z1, height, floor material]
const ROOMS := {
	"hall": [-7.0, -14.0, 7.0, 0.0, 6.0, &"cobble"],
	"corridor": [-2.0, -34.0, 2.0, -14.0, 4.5, &"cobble"],
	"secret": [2.0, -27.0, 8.0, -21.0, 3.5, &"slate"],
	"ante": [-6.0, -44.0, 6.0, -34.0, 6.0, &"cobble"],
	"throne": [-12.0, -70.0, 12.0, -44.0, 10.0, &"limestone"],
}
## Openings: room -> side -> [[from, to], ...] along that wall.
## Sides: "s" (z1), "n" (z0), "e" (x1), "w" (x0).
const GAPS := {
	"hall": {"n": [[-2.0, 2.0]]},
	"corridor": {"s": [[-2.0, 2.0]], "n": [[-2.0, 2.0]], "e": [[-25.0, -23.0]]},
	"secret": {"w": [[-25.0, -23.0]]},
	"ante": {"s": [[-2.0, 2.0]], "n": [[-2.0, 2.0]]},
	"throne": {"s": [[-2.0, 2.0]]},
}

const ARRIVE := Vector3(0, 0, -2.5)            # where the player appears
const EXIT_DOOR := Vector3(0, 0, -0.4)         # the way back out (south wall)
const INSCRIPTION := Vector3(-4.5, 0, -13.4)
## lever id -> [position, facing (into the room), prompt]
const LEVERS := {
	"setting": [Vector3(-6.4, 0, -4.0), Vector3(1, 0, 0), "Pull the lever of the setting sun"],
	"rising": [Vector3(6.4, 0, -7.0), Vector3(-1, 0, 0), "Pull the lever of the rising sun"],
	"high": [Vector3(-6.4, 0, -10.0), Vector3(1, 0, 0), "Pull the lever of the high sun"],
}
const LEVER_ORDER := ["rising", "high", "setting"]
const GATE_1 := Vector3(0, 0, -14.0)
const GATE_2 := Vector3(0, 0, -44.0)
const GATE_WIDTH := 4.0
## Fire vents across the corridor: z centres, strip depth 1.6
const VENTS := [-18.0, -22.0, -26.5, -30.5]
const VENT_DEPTH := 1.6
const SECRET_WALL := Vector3(2.0, 0, -24.0)    # the cracked stone (2 m wide)
const HOARD := Vector3(6.2, 0, -24.0)
const ANTE_KNIGHTS := [Vector3(-3.0, 0, -39.5), Vector3(3.0, 0, -39.5)]
const ARENA_CENTER := Vector3(0, 0, -57.5)
const ARENA_TRIGGER_Z := -47.0                 # crossing this wakes the king
const THRONE := Vector3(0, 0, -67.0)
const BRAZIERS := [Vector3(-8.0, 0, -50.0), Vector3(8.0, 0, -50.0), Vector3(-8.0, 0, -65.0), Vector3(8.0, 0, -65.0)]
const RING_START := 11.5
const RING_END := 5.5
## Wall torches: [position, facing into the room]
const TORCHES := [
	[Vector3(-6.6, 2.6, -1.5), Vector3(1, 0, 0)], [Vector3(6.6, 2.6, -12.0), Vector3(-1, 0, 0)],
	[Vector3(-1.6, 2.4, -20.0), Vector3(1, 0, 0)], [Vector3(1.6, 2.4, -32.0), Vector3(-1, 0, 0)],
	[Vector3(-5.6, 2.8, -36.0), Vector3(1, 0, 0)], [Vector3(5.6, 2.8, -42.0), Vector3(-1, 0, 0)],
	[Vector3(-11.6, 3.2, -46.0), Vector3(1, 0, 0)], [Vector3(11.6, 3.2, -46.0), Vector3(-1, 0, 0)],
]

var origin := Vector3.ZERO
var body: StaticBody3D
var kit: MeshKit                      # the room being built
var kits := {}                        # room -> MeshKit (one mesh per room:
                                      # the mobile renderer lights each mesh
                                      # with at most 8 lights)
var torch_points: Array[Vector3] = []


func _init(p_origin: Vector3) -> void:
	origin = p_origin


## World position of a local point.
func at(local: Vector3) -> Vector3:
	return origin + local


## The whole vault's bounds (world), a little padded: inside means inside.
func bounds() -> AABB:
	return AABB(origin + Vector3(-13.0, -1.0, -71.0), Vector3(26.0, 12.0, 72.0))


func in_room(world_pos: Vector3, room: String) -> bool:
	var r: Array = ROOMS[room]
	var p := world_pos - origin
	return p.x >= r[0] and p.x <= r[2] and p.z >= r[1] and p.z <= r[3] and p.y > -1.0 and p.y < float(r[4])


## Builds the shell under `parent`: one mesh per room (one surface per
## material) and one static body with box colliders. Returns the meshes.
func build(parent: Node3D) -> Array[MeshInstance3D]:
	body = StaticBody3D.new()
	body.name = "VaultBody"
	body.collision_layer = 1
	parent.add_child(body)
	for id: String in ROOMS:
		_use(id)
		_room(id)
	_dressing()
	var mats := WorldMaterials.get_all(&"academy").duplicate()
	mats[&"ember"] = DimensionBuilder._glow(Color(1.0, 0.42, 0.12), 2.2)
	mats[&"banner"] = DimensionBuilder._plain(Color(0.42, 0.08, 0.06), 0.9)
	mats[&"gold"] = DimensionBuilder._plain(Color(0.78, 0.6, 0.25), 0.35)
	var out: Array[MeshInstance3D] = []
	for id: String in kits:
		var mi := MeshInstance3D.new()
		mi.name = "Vault_" + id
		mi.mesh = (kits[id] as MeshKit).commit(mats)
		parent.add_child(mi)
		mi.global_position = origin
		out.append(mi)
	return out


func _use(room: String) -> void:
	if not kits.has(room):
		var k := MeshKit.new()
		WorldMaterials.configure_kit(k)
		kits[room] = k
	kit = kits[room]


## The room a local point belongs to (for dressing and lights).
static func room_of(local: Vector3) -> String:
	if local.z > -14.0:
		return "hall"
	if local.x > 2.0 and local.z > -27.0 and local.z < -21.0:
		return "secret"
	if local.z > -34.0:
		return "corridor"
	if local.z > -44.0:
		return "ante"
	return "throne"


func _room(id: String) -> void:
	var r: Array = ROOMS[id]
	var x0: float = r[0]
	var z0: float = r[1]
	var x1: float = r[2]
	var z1: float = r[3]
	var h: float = r[4]
	var w := WALL
	# floor and ceiling slabs (they overlap the neighbours' a little: fine)
	_solid(r[5], Vector3(x0 - w, -0.5, z0 - w), Vector3(x1 - x0 + w * 2.0, 0.5, z1 - z0 + w * 2.0))
	_solid(&"rock", Vector3(x0 - w, h, z0 - w), Vector3(x1 - x0 + w * 2.0, 0.5, z1 - z0 + w * 2.0))
	var gaps: Dictionary = GAPS.get(id, {})
	var mat: StringName = &"brick"
	# south and north walls run along X, east and west along Z
	_wall_x(mat, z1, z1 + w, x0 - w, x1 + w, h, gaps.get("s", []))
	_wall_x(mat, z0 - w, z0, x0 - w, x1 + w, h, gaps.get("n", []))
	_wall_z(mat, x1, x1 + w, z0, z1, h, gaps.get("e", []))
	_wall_z(mat, x0 - w, x0, z0, z1, h, gaps.get("w", []))


## A wall along X between z_a..z_b, from x_a to x_b, minus the gaps
## (gaps get a lintel above 3.6 m so rooms stay closed overhead).
func _wall_x(mat: StringName, z_a: float, z_b: float, x_a: float, x_b: float, h: float, gaps: Array) -> void:
	for seg in _segments(x_a, x_b, gaps):
		_solid(mat, Vector3(seg[0], 0, z_a), Vector3(seg[1] - seg[0], h, z_b - z_a))
	for g: Array in gaps:
		if h > 3.6:
			_solid(mat, Vector3(g[0], 3.6, z_a), Vector3(g[1] - g[0], h - 3.6, z_b - z_a))


func _wall_z(mat: StringName, x_a: float, x_b: float, z_a: float, z_b: float, h: float, gaps: Array) -> void:
	for seg in _segments(z_a, z_b, gaps):
		_solid(mat, Vector3(x_a, 0, seg[0]), Vector3(x_b - x_a, h, seg[1] - seg[0]))
	for g: Array in gaps:
		if h > 3.2:
			_solid(mat, Vector3(x_a, 3.2, g[0]), Vector3(x_b - x_a, h - 3.2, g[1] - g[0]))


## [a, b] minus the gap intervals, as a list of [from, to].
static func _segments(a: float, b: float, gaps: Array) -> Array:
	var out: Array = []
	var cur := a
	var sorted := gaps.duplicate()
	sorted.sort_custom(func(p: Array, q: Array) -> bool: return p[0] < q[0])
	for g: Array in sorted:
		if g[0] > cur:
			out.append([cur, g[0]])
		cur = maxf(cur, g[1])
	if cur < b:
		out.append([cur, b])
	return out


## A box in the mesh and in the collider (local min corner + size).
func _solid(mat: StringName, o: Vector3, size: Vector3) -> void:
	kit.box(mat, o, size)
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = size
	cs.shape = sh
	cs.position = origin + o + size * 0.5
	body.add_child(cs)


func _dressing() -> void:
	_use("hall")
	# hall: inscription plaque by the gate
	kit.block(&"dark", INSCRIPTION + Vector3(0, 1.0, 0), Vector3(2.4, 1.4, 0.12))
	kit.block(&"gold", INSCRIPTION + Vector3(0, 2.38, 0.02), Vector3(2.5, 0.06, 0.14))
	# exit door, set in the south wall
	kit.block(&"door", EXIT_DOOR + Vector3(0, 0, 0.35), Vector3(2.2, 3.0, 0.1))
	kit.block(&"ember", EXIT_DOOR + Vector3(0, 3.05, 0.35), Vector3(2.4, 0.1, 0.1))
	# gate frames
	for g: Vector3 in [GATE_1, GATE_2]:
		_use(room_of(g + Vector3(0, 0, 0.5)))
		for sx: float in [-1.0, 1.0]:
			_solid(&"rock", g + Vector3(sx * (GATE_WIDTH * 0.5 + 0.2) - 0.25, 0, -0.45), Vector3(0.5, 3.8, 0.9))
	# vent grates (the glowing strips are separate nodes: they animate)
	_use("corridor")
	for z: float in VENTS:
		kit.block(&"iron", Vector3(0, 0.0, z), Vector3(3.9, 0.03, VENT_DEPTH))
	# the cracked stone's frame stays; the stone is a separate node
	# throne room: pillars, banners, dais and throne
	_use("throne")
	for px: float in [-9.0, 9.0]:
		for pz: float in [-48.5, -55.0, -61.5, -68.0]:
			kit.cylinder(&"rock", Vector3(px, 0, pz), 0.75, 0.6, 10.0, 12)
			var cs := CollisionShape3D.new()
			var sh := CylinderShape3D.new()
			sh.radius = 0.7
			sh.height = 10.0
			cs.shape = sh
			cs.position = origin + Vector3(px, 5.0, pz)
			body.add_child(cs)
			if pz > -66.0:
				kit.block(&"banner", Vector3(px + (0.78 if px < 0 else -0.78), 3.2, pz), Vector3(0.04, 3.6, 1.2))
	_solid(&"slate", THRONE + Vector3(-3.0, 0, -2.0), Vector3(6.0, 0.4, 4.0))
	kit.block(&"dark", THRONE + Vector3(0, 0.4, -0.6), Vector3(1.6, 1.0, 1.2))
	kit.block(&"dark", THRONE + Vector3(0, 1.4, -1.1), Vector3(1.6, 2.4, 0.25))
	kit.block(&"gold", THRONE + Vector3(0, 3.8, -1.1), Vector3(1.8, 0.12, 0.3))
	# hoard room: a stone shelf
	_use("secret")
	kit.block(&"rock", HOARD + Vector3(1.2, 0, 0), Vector3(0.8, 0.9, 4.0))
	# wall torches: iron bracket and a flame block; the light is a node
	for t: Array in TORCHES:
		var p: Vector3 = t[0]
		var f: Vector3 = t[1]
		_use(room_of(p))
		kit.block(&"iron", p - f * 0.15 + Vector3(0, -0.5, 0), Vector3(0.12, 0.5, 0.12))
		kit.block(&"ember", p - f * 0.15, Vector3(0.18, 0.28, 0.18))
		torch_points.append(origin + p + f * 0.4)
