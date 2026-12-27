class_name RojanLamps
extends Node3D
## Lamps that are out at night: an oil lamp on a bracket by the doors of the
## villages, a caged electric lamp over the doors of the military huts and on
## posts in their yards, and
## the searchlights at the posts. Every lamp is seen to burn (its flame or
## bulb is emissive, one MultiMesh a neighbourhood); only the few nearest
## also throw light, from a small pool that follows the camera. Cosmetic, the
## same on every machine from the houses themselves; nothing is sent.

const LAMP := "res://assets/rojan/props/%s/%s_game.res"
## asset, size, light's colour, strength and reach (m), how bright the flame or bulb looks
const KINDS := {
	"oil": {"asset": "vintage_oil_lamp", "size": 0.5, "colour": Color(1.0, 0.63, 0.30), "energy": 1.7, "range": 7.0, "flame": 2.6},
	"hut": {"asset": "industrial_wall_lamp", "size": 0.9, "colour": Color(0.93, 0.95, 1.0), "energy": 2.2, "range": 10.0, "flame": 2.2},
	"post": {"asset": "industrial_wall_lamp", "size": 1.3, "colour": Color(1.0, 0.90, 0.74), "energy": 13.0, "range": 18.0, "flame": 3.0},
}
## Lamps on posts in the military yards: place -> how many
const POSTS := {"peshmerga_base": 7, "militia_outpost": 3, "militia_stronghold": 7}
const POST_HIGH := 3.5
const POST_APART := 17.0
const FLOOD := Color(0.86, 0.93, 1.0)
const CELL := 140.0
const REACH := 46.0            ## a lamp further from the camera than this throws no light
const EVERY := 0.35            ## seconds between looks for the nearest
const FADE := 2.5              ## how fast a light comes up or goes, a second
const LIT_FROM := 0.3          ## how dark it is when they are lit (RojanLight.dark)

static var _mats := {}          ## kind -> the emissive materials
static var dark := 0.0
static var _oil: Mesh

var spots: Array[Dictionary] = []      ## {at, kind}
var pool: Array[OmniLight3D] = []
var floods: Array[SpotLight3D] = []
var _held: Array[int] = []             ## which spot each light of the pool stands at
var _wait := 0.0
var _own := 0                          ## how many of the last spots are the player's


## How many lamps throw light at once. A phone's renderer counts every light
## that touches a mesh (8 an object at most), so few there.
static func most() -> int:
	return int(Settings.phone_value(2, Settings.quality_value(0, 3, 5, 7)))


func setup(rj: Rojan) -> RojanLamps:
	name = "Lamps"
	var s := rj.settlements
	for i in s.buildings.size():
		_hang(s.buildings[i], i)
	_posts(rj)
	_draw(s)
	for p in s.props:
		if is_instance_valid(p) and p.get_meta("asset", "") == "portable_searchlight":
			_flood(p)
	for i in most():
		var l := OmniLight3D.new()
		l.shadow_enabled = false
		l.omni_attenuation = 1.3
		l.light_specular = 0.3
		l.light_energy = 0.0
		l.visible = false
		add_child(l)
		pool.append(l)
		_held.append(-1)
	set_dark(dark)
	return self


## A lamp for this house, if it has one: two village houses in three.
func _hang(h: Node3D, i: int) -> void:
	var kind := str(h.get_meta("kind", ""))
	if kind == "ruin" or not h.has_meta("door"):
		return
	var door: Vector3 = h.get_meta("door")
	if kind == "block":
		spots.append({"at": h.transform * Vector3(door.x, 2.32, door.z + 0.09), "kind": "hut", "turn": h.rotation.y})
		return
	if i % 3 == 0:
		return
	var side := 1.0 if i % 2 == 0 else -1.0
	for w: Vector3 in h.get_meta("windows", []):
		if absf(w.x - (door.x + side * 0.95)) < 0.55:
			side = -side
			break
	spots.append({"at": h.transform * Vector3(door.x + side * 0.95, 1.55, door.z + 0.17), "kind": "oil", "turn": h.rotation.y})


## Posts where a yard has room for one: clear of tents, huts, stores, the
## road, the soldiers' own posts and the parked vehicles.
func _posts(rj: Rojan) -> void:
	var s := rj.settlements
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	add_child(body)
	for id: String in POSTS:
		var c: Vector2 = RojanTerrain.PLACES[id].at
		var up: Array[Vector2] = []
		for i in 90:
			if up.size() >= int(POSTS[id]):
				break
			var p := c + Vector2.from_angle(i * 2.399963) * float(RojanTerrain.PLACES[id].radius) * 0.72 * sqrt((i + 0.5) / 90.0)
			if not s.is_free(p, 0.5) or up.any(func(q: Vector2) -> bool: return q.distance_to(p) < POST_APART):
				continue
			if rj.rides and rj.rides.cars.any(func(v: Node3D) -> bool: return Vector2(v.position.x, v.position.z).distance_to(p) < 4.5):
				continue
			up.append(p)
			var g := s.terrain.ground(p)
			var turn := atan2(c.x - p.x, c.y - p.y)
			spots.append({"at": g + Vector3.UP * POST_HIGH + Basis(Vector3.UP, turn).z * 0.07, "kind": "post", "turn": turn})
			var cs := CollisionShape3D.new()
			var pole := CylinderShape3D.new()
			pole.radius = 0.09
			pole.height = 4.0
			cs.shape = pole
			cs.position = g + Vector3.UP * 2.0
			body.add_child(cs)


func _draw(s: RojanSettlements) -> void:
	var cells := {}
	var meshes := {}
	for kind: String in KINDS:
		meshes[kind] = burning(kind, s._mesh(LAMP % [KINDS[kind].asset, KINDS[kind].asset]))
	var bracket := _timber([[Vector3(0, -0.02, -0.02), Vector3(0.26, 0.035, 0.28), 0.0], [Vector3(-0.09, -0.11, -0.05), Vector3(0.03, 0.03, 0.26), 0.75], [Vector3(0.09, -0.11, -0.05), Vector3(0.03, 0.03, 0.26), 0.75]])
	var pole := _timber([[Vector3(0, -POST_HIGH * 0.5 + 0.2, -0.07), Vector3(0.12, POST_HIGH + 0.8, 0.12), 0.0], [Vector3(0, 0.45, 0.12), Vector3(0.07, 0.05, 0.5), 0.0]])
	for i in spots.size():
		var at: Vector3 = spots[i].at
		var k := "%s %d %d" % [spots[i].kind, floori(at.x / CELL), floori(at.z / CELL)]
		if not cells.has(k):
			cells[k] = []
		(cells[k] as Array).append(spots[i])
	for k: String in cells:
		var list: Array = cells[k]
		var kind: String = list[0].kind
		var mid := Vector3.ZERO
		for sp: Dictionary in list:
			mid += sp.at / float(list.size())
		_many(meshes[kind], list, mid, float(KINDS[kind].size))
		if kind == "oil":
			_many(bracket, list, mid, 1.0)
		elif kind == "post":
			_many(pole, list, mid, 1.0)


func _many(mesh: Mesh, list: Array, mid: Vector3, size: float) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = list.size()
	for i in list.size():
		var b := Basis(Vector3.UP, float(list[i].turn)).scaled(Vector3.ONE * size)
		mm.set_instance_transform(i, Transform3D(b, (list[i].at as Vector3) - mid))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.position = mid
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = Settings.phone_value(110.0, 260.0)
	add_child(mi)


## The scan's mesh with its flame or bulb able to burn. The scan itself is
## shared (the same lamp stands on tables) and stays as it is.
static func burning(kind: String, scan: Mesh) -> Mesh:
	var m := scan.duplicate() as ArrayMesh
	if m == null:
		return scan
	for i in m.get_surface_count():
		var mat := m.surface_get_material(i) as BaseMaterial3D
		if mat == null:
			continue
		if kind == "oil" and mat.resource_name.ends_with("_glass"):
			mat = mat.duplicate() as BaseMaterial3D      # clear chimney: the flame is what is seen
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			mat.albedo_color.a = minf(mat.albedo_color.a, 0.35)
			m.surface_set_material(i, mat)
		elif mat.emission_enabled or mat.resource_name.ends_with("_flame"):
			mat = mat.duplicate() as BaseMaterial3D
			mat.emission_enabled = true
			mat.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY if mat.emission_texture else BaseMaterial3D.EMISSION_OP_ADD
			mat.emission = KINDS[kind].colour
			mat.emission_energy_multiplier = 0.0
			m.surface_set_material(i, mat)
			if not _mats.has(kind):
				_mats[kind] = []
			(_mats[kind] as Array).append(mat)
	return m


## An oil lamp that burns with the rest, for one the player puts up.
static func oil_mesh() -> Mesh:
	if _oil == null:
		_oil = burning("oil", load(LAMP % [KINDS.oil.asset, KINDS.oil.asset]))
		set_dark(dark)
	return _oil


## The lamps on the player's own land, in place of those told before: `at`s
## in the world. They take their turn at the pool's lights like any other.
func mine(at: Array) -> void:
	spots.resize(spots.size() - _own)
	for i in _held.size():
		if _held[i] >= spots.size():
			_held[i] = -1
			pool[i].set_meta("near", 0.0)
	_own = at.size()
	for p: Vector3 in at:
		spots.append({"at": p, "kind": "oil", "turn": 0.0})


## Sawn timber: [middle, size, tilt] a piece. A lamp's bracket, a yard's post.
static func _timber(parts: Array) -> Mesh:
	var st := SurfaceTool.new()
	for part: Array in parts:
		var box := BoxMesh.new()
		box.size = part[1]
		st.append_from(box, 0, Transform3D(Basis(Vector3.RIGHT, -float(part[2])), part[0]))
	st.set_material(RojanSurfaces.material("wood"))
	return st.commit()


## A post's searchlight: cool light down the way it is turned.
func _flood(p: Node3D) -> void:
	var l := SpotLight3D.new()
	l.light_color = FLOOD
	l.light_energy = 7.0
	l.spot_range = 42.0
	l.spot_angle = 30.0
	l.spot_attenuation = 0.8
	l.shadow_enabled = false
	l.distance_fade_enabled = true
	l.distance_fade_begin = Settings.phone_value(60.0, 140.0)
	l.distance_fade_length = 20.0
	l.visible = false
	add_child(l)
	l.global_transform = Transform3D(p.global_basis.orthonormalized() * Basis(Vector3.UP, PI) * Basis(Vector3.RIGHT, -0.16), p.global_position + Vector3.UP * 0.35 + p.global_basis.z.normalized() * 0.3)
	floods.append(l)


## How dark it is (RojanLight.dark): lamps are lit from LIT_FROM on.
static func set_dark(k: float) -> void:
	dark = k
	for kind: String in _mats:
		for m: BaseMaterial3D in _mats[kind]:
			m.emission_energy_multiplier = float(KINDS[kind].flame) * lit()


static func lit() -> float:
	return smoothstep(LIT_FROM, 0.7, dark)


func _process(delta: float) -> void:
	var on := lit()
	for f in floods:
		f.visible = on > 0.02
		f.light_energy = 7.0 * on
	_wait -= delta
	if _wait <= 0.0:
		_wait = EVERY
		if on > 0.0:
			_choose()
	for i in pool.size():
		var l := pool[i]
		var want := 0.0
		if _held[i] >= 0 and on > 0.0:
			want = float(KINDS[spots[_held[i]].kind].energy) * on * float(l.get_meta("near", 0.0))
			want *= 1.0 + (0.05 * sin(Time.get_ticks_msec() * 0.011 + i * 2.0) if spots[_held[i]].kind == "oil" else 0.0)
		l.light_energy = move_toward(l.light_energy, want, FADE * delta * maxf(1.0, maxf(want, l.light_energy) * 0.4))
		l.visible = l.light_energy > 0.01


## The nearest spots get the lights. A light that keeps its spot stays; one
## that must move first goes out (its energy fades), then moves.
func _choose() -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var eye := cam.global_position
	var near: Array = []
	for i in spots.size():
		var d := eye.distance_to(spots[i].at)
		if d < REACH:
			near.append([d, i])
	near.sort()
	var want: Array[int] = []
	for k in mini(near.size(), pool.size()):
		want.append(near[k][1])
	for i in pool.size():
		if _held[i] in want:
			want.erase(_held[i])
			pool[i].set_meta("near", 1.0 - smoothstep(REACH * 0.7, REACH, eye.distance_to(spots[_held[i]].at)))
		else:
			pool[i].set_meta("near", 0.0)
	for i in pool.size():
		if want.is_empty():
			return
		if float(pool[i].get_meta("near", 0.0)) > 0.0 or pool[i].light_energy > 0.02:
			continue
		var sp: Dictionary = spots[want[0]]
		_held[i] = want.pop_front()
		var k: Dictionary = KINDS[sp.kind]
		pool[i].light_color = k.colour
		pool[i].omni_range = k.range
		var out := Basis(Vector3.UP, float(sp.turn)).z
		pool[i].global_position = (sp.at as Vector3) + out * 0.35 + Vector3.UP * (-0.35 if sp.kind == "post" else 0.25)
		pool[i].set_meta("near", 1.0 - smoothstep(REACH * 0.7, REACH, eye.distance_to(sp.at)))


func _exit_tree() -> void:
	_mats.clear()
	_oil = null
