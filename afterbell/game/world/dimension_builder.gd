class_name DimensionBuilder
extends RefCounted
## Generates one chapter's level from its dimension style.
##
## Layout (north is -Z): a spawn platform, three combat arenas and a boss
## arena, joined by paths. Arenas drift left and right so the route never
## reads as one straight corridor. "islands" styles float over a void and
## some paths have a 5 m gap that needs Blink; "ground" styles sit on one
## floor surrounded by walls of set pieces. Collision is invisible boxes
## and cylinders; the visible geometry is batched per material with MeshKit
## so each arena costs a handful of draw calls.
##
## Everything is seeded by the chapter number, so a chapter is the same
## every time it is played.

const PATH_W := 6.0
const SPAWN_R := 7.0
const ARENA_R := 12.0
const BOSS_R := 16.0
const CONNECT_LEN := 16.0
const GAP := 5.0
const ARENA_X := [0.0, 6.0, -6.0, 0.0]
const WALL_H := 3.2

var dim: StringName
var style: Dictionary
var chapter := 2
var root: Node3D
var body: StaticBody3D
var mats := {}
var rng := RandomNumberGenerator.new()
var accent := Color.WHITE

# outputs
var spawn := Vector3.ZERO
var spawn_facing := Vector3.FORWARD
## [{center, radius, boss, gates: [Barrier], entry_dir}]
var arenas: Array[Dictionary] = []
var lore_spots: Array[Vector3] = []
var shard_spots: Array[Vector3] = []
var exit_pos := Vector3.ZERO
var bounds := AABB()
## Points along the route (for respawn): safe ground on each path.
var waypoints: Array[Vector3] = []

var _openings := {}      # arena index -> Array of angles (radians, atan2(x, z))
var _trees := {}         # "kit mesh|shadows" -> Array[Transform3D], drawn as MultiMeshes
## Where each piece of ground cover stands (for tests: MultiMesh
## transforms can't be read back from a headless renderer).
var scatter_points: Array[Vector3] = []


func _init(p_dim: StringName, p_chapter: int) -> void:
	dim = p_dim
	chapter = p_chapter
	style = DimensionStyles.get_style(dim)
	accent = Color(style.accent)
	rng.seed = 4100 + p_chapter * 97


func islands() -> bool:
	return style.layout == "islands"


func build(parent: Node3D) -> Node3D:
	root = Node3D.new()
	root.name = "Dimension_" + String(dim)
	parent.add_child(root)
	body = StaticBody3D.new()
	body.name = "Collision"
	body.collision_layer = 1
	body.collision_mask = 0
	root.add_child(body)
	_make_materials()
	_plan()
	if not islands():
		_build_ground()
	_build_platforms()
	_build_walls()
	for i in arenas.size():
		_build_arena_dressing(i)
	_build_path_dressing()
	_build_vista()
	_build_scatter()
	_flush_trees()
	_build_lights()
	return root


# --------------------------------------------------------------------------
# materials

func _tex(set_name: String, tint: Color, rough := 1.0, metallic := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	var base := "res://assets/materials/%s/%s_%s.jpg"
	m.albedo_texture = load(base % [set_name, set_name, "color"])
	m.normal_enabled = true
	m.normal_texture = load(base % [set_name, set_name, "normalgl"])
	var rp := base % [set_name, set_name, "roughness"]
	if ResourceLoader.exists(rp):
		m.roughness_texture = load(rp)
		m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
	m.roughness = rough
	m.metallic = metallic
	m.albedo_color = tint
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return m


static func _plain(c: Color, rough: float, metallic := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metallic
	return m


static func _glow(c: Color, energy: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = energy
	m.roughness = 0.4
	return m


## Faceted crystal glass with a rim light and a slow, out-of-step flicker
## (shaders/crystal.gdshader). Shared by the chapters and the regions.
static func crystal_material(c: Color, energy := 1.8, alpha := 0.82) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/crystal.gdshader")
	m.set_shader_parameter("color", Color(c, alpha))
	m.set_shader_parameter("energy", energy)
	return m


func _make_materials() -> void:
	var wet: bool = style.get("wet", false)
	var mirror: bool = style.get("mirror", false)
	var f: Array = style.floor
	var w: Array = style.wall
	mats[&"floor"] = _tex(f[0], Color(f[1]), 0.25 if wet else (0.15 if mirror else 1.0), 0.35 if wet or mirror else 0.0)
	mats[&"wall"] = _tex(w[0], Color(w[1]))
	mats[&"rock"] = _tex("rock", Color(w[1]).lerp(Color(0.5, 0.5, 0.5), 0.4))
	mats[&"trim"] = _glow(accent, 1.6)
	mats[&"glow"] = _glow(accent, 4.0)
	mats[&"metal"] = _plain(Color(0.12, 0.12, 0.13), 0.35, 0.85)
	mats[&"brass"] = _plain(Color(0.62, 0.48, 0.24), 0.3, 0.9)
	mats[&"dark"] = _plain(Color(0.03, 0.03, 0.035), 0.9)
	mats[&"window"] = _glow(Color(1.0, 0.74, 0.42), 1.4)
	mats[&"paper"] = _plain(Color(0.92, 0.88, 0.8), 0.9)
	mats[&"ink"] = _plain(Color(0.42, 0.06, 0.06), 0.6)
	mats[&"mirror"] = _plain(Color(0.82, 0.86, 0.92), 0.02, 1.0)
	mats[&"cloud"] = _plain(Color(0.86, 0.88, 0.92), 1.0)
	(mats[&"cloud"] as StandardMaterial3D).shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
	mats[&"crystal"] = crystal_material(accent)
	var g := StandardMaterial3D.new()
	g.albedo_color = Color(0.7, 0.8, 0.9, 0.22)
	g.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	g.roughness = 0.02
	g.metallic = 0.5
	mats[&"glass"] = g
	mats[&"leaf"] = _plain(Color(0.13, 0.24, 0.12), 0.9)
	mats[&"autumn"] = _plain(Color(0.78, 0.5, 0.18), 0.9)
	mats[&"gold"] = _plain(Color(0.86, 0.66, 0.26), 0.25, 1.0)
	mats[&"lacquer"] = _plain(Color(0.74, 0.14, 0.07), 0.45)
	mats[&"roof"] = _tex("slate", Color(0.32, 0.34, 0.38), 0.8)
	mats[&"snow"] = _plain(Color(0.92, 0.95, 1.0), 0.8)
	mats[&"birch"] = _plain(Color(0.9, 0.88, 0.82), 0.85)
	# bright marble: the stone's relief and roughness, not its grey colour
	var marble := _tex("limestone", Color(0.93, 0.91, 0.87), 0.6)
	marble.albedo_texture = null
	mats[&"marble"] = marble
	mats[&"tile"] = _tex("slate", accent.lightened(0.25), 0.45, 0.05)
	mats[&"hill"] = _tex("grass", Color(f[1]).darkened(0.25))
	var red := _plain(Color(0.45, 0.08, 0.06), 0.8)
	mats[&"banner"] = red
	red.cull_mode = BaseMaterial3D.CULL_DISABLED


func _kit() -> MeshKit:
	var k := MeshKit.new()
	k.set_scale(&"floor", 2.6)
	k.set_scale(&"wall", 2.2)
	k.set_scale(&"rock", 2.4)
	k.set_scale(&"marble", 1.8)
	k.set_scale(&"tile", 1.2)
	k.set_scale(&"roof", 1.6)
	return k


func _commit(kit: MeshKit, node_name: String, shadows := true) -> MeshInstance3D:
	if not kit.has_geometry():
		return null
	var mi := MeshInstance3D.new()
	mi.name = node_name
	mi.mesh = kit.commit(mats)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)
	return mi


func _box_collider(center: Vector3, size: Vector3, yaw := 0.0) -> void:
	var cs := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = size
	cs.shape = s
	cs.position = center
	cs.rotation.y = yaw
	body.add_child(cs)


func _cyl_collider(center: Vector3, radius: float, height: float) -> void:
	var cs := CollisionShape3D.new()
	var s := CylinderShape3D.new()
	s.radius = radius
	s.height = height
	cs.shape = s
	cs.position = center
	body.add_child(cs)


# --------------------------------------------------------------------------
# plan

func _plan() -> void:
	arenas.clear()
	var prev_center := Vector3.ZERO
	var prev_r := SPAWN_R
	spawn = Vector3(0, 0.1, 2.0)
	spawn_facing = Vector3.FORWARD
	for i in 4:
		var boss := i == 3
		var r := BOSS_R if boss else ARENA_R
		var x: float = ARENA_X[i]
		# centre such that the gap between rims is CONNECT_LEN
		var dz := prev_r + CONNECT_LEN + r
		var dx := x - prev_center.x
		var dzz := sqrt(maxf(1.0, dz * dz - dx * dx))
		var c := Vector3(x, 0, prev_center.z - dzz)
		var dir := (c - prev_center).normalized()
		arenas.append({"center": c, "radius": r, "boss": boss, "gates": [], "entry_dir": dir,
			"from": prev_center + dir * prev_r, "to": c - dir * r, "index": i})
		prev_center = c
		prev_r = r
	exit_pos = arenas[3].center + Vector3(0, 0, -BOSS_R + 3.5)
	var lo := Vector3(-40, -30, arenas[3].center.z - 40)
	bounds = AABB(lo, Vector3(80, 80, -lo.z + 30))
	# openings: each arena has an entry (towards the previous centre) and,
	# except the boss arena, an exit (towards the next)
	_openings = {-1: [_angle(arenas[0].entry_dir)]}
	for i in 4:
		var list := [_angle(-arenas[i].entry_dir)]
		if i < 3:
			list.append(_angle(arenas[i + 1].entry_dir))
		_openings[i] = list
	# respawn waypoints: start of every path
	waypoints.append(spawn)
	for a in arenas:
		waypoints.append((a.from as Vector3) + (a.entry_dir as Vector3) * 1.5 + Vector3.UP * 0.1)
	# lore on paths 1 and 3, shards at arena edges and one on a side ledge
	lore_spots.append(_path_point(0, 0.55) + _side(0) * 2.2)
	lore_spots.append(_path_point(2, 0.45) - _side(2) * 2.2)
	for i in 3:
		var a: Dictionary = arenas[i]
		var ang := _angle(a.entry_dir) + PI * (0.5 if i % 2 == 0 else -0.5)
		shard_spots.append((a.center as Vector3) + Vector3(sin(ang), 0, cos(ang)) * (ARENA_R - 2.2) + Vector3.UP * 1.1)


static func _angle(dir: Vector3) -> float:
	return atan2(dir.x, dir.z)


func _path_point(i: int, t: float) -> Vector3:
	var a: Dictionary = arenas[i]
	return (a.from as Vector3).lerp(a.to, t)


func _side(i: int) -> Vector3:
	return (arenas[i].entry_dir as Vector3).cross(Vector3.UP).normalized()


func arena_center(i: int) -> Vector3:
	return arenas[i].center


## Which segment (path) has a Blink gap.
func path_has_gap(i: int) -> bool:
	return islands() and (i == 1 or i == 2)


# --------------------------------------------------------------------------
# floors

func _build_ground() -> void:
	var kit := _kit()
	var b := bounds
	var size := Vector3(b.size.x + 120, 1.0, b.size.z + 120)
	var o := Vector3(b.position.x - 60, -1.0, b.position.z - 60)
	kit.box(&"floor", o, size, ["bottom"])
	_commit(kit, "Ground", false)
	_box_collider(o + size * 0.5, size)


func _build_platforms() -> void:
	var kit := _kit()
	var plat := [[Vector3.ZERO, SPAWN_R]]
	for a in arenas:
		plat.append([a.center, a.radius])
	for p in plat:
		var c: Vector3 = p[0]
		var r: float = p[1]
		if islands():
			kit.cylinder(&"floor", c + Vector3(0, -1.2, 0), r, r, 1.2, 40)
			kit.cylinder(&"rock", c + Vector3(0, -1.2 - r * 0.9, 0), r * 0.25, r * 0.98, r * 0.9, 12, false)
			_cyl_collider(c + Vector3(0, -0.6, 0), r, 1.2)
		else:
			kit.cylinder(&"wall", c + Vector3(0, -0.2, 0), r, r, 0.24, 40)
		# accent inlay ring
		_ring(kit, &"trim", c + Vector3(0, 0.045 if not islands() else 0.005, 0), r - 0.9, 0.12, 48)
		_ring(kit, &"trim", c + Vector3(0, 0.045 if not islands() else 0.005, 0), r * 0.42, 0.08, 32)
	for i in arenas.size():
		_build_path(kit, i)
	_commit(kit, "Floors", false)


## Flat ring on the floor (inlay).
static func _ring(kit: MeshKit, key: StringName, c: Vector3, r: float, w: float, seg: int) -> void:
	for s in seg:
		var a0 := TAU * s / seg
		var a1 := TAU * (s + 1) / seg
		var i0 := c + Vector3(cos(a0) * r, 0, sin(a0) * r)
		var i1 := c + Vector3(cos(a1) * r, 0, sin(a1) * r)
		var o0 := c + Vector3(cos(a0) * (r + w), 0, sin(a0) * (r + w))
		var o1 := c + Vector3(cos(a1) * (r + w), 0, sin(a1) * (r + w))
		kit.quad(key, i0, i1, o1, o0)


func _build_path(kit: MeshKit, i: int) -> void:
	var a: Dictionary = arenas[i]
	var from: Vector3 = a.from
	var to: Vector3 = a.to
	var dir: Vector3 = a.entry_dir
	var yaw := _angle(dir)
	# overlap into the platforms so there is never a seam to trip on
	from -= dir * 1.0
	to += dir * 1.0
	var length := from.distance_to(to)
	var pieces: Array = [[0.0, length]]
	if path_has_gap(i):
		var mid := length * 0.5
		pieces = [[0.0, mid - GAP * 0.5], [mid + GAP * 0.5, length]]
	for pc in pieces:
		var s0: float = pc[0]
		var s1: float = pc[1]
		var c := from + dir * ((s0 + s1) * 0.5)
		var l := s1 - s0
		kit.xform = Transform3D(Basis(Vector3.UP, yaw), c)
		if islands():
			kit.box(&"floor", Vector3(-PATH_W * 0.5, -0.8, -l * 0.5), Vector3(PATH_W, 0.8, l))
			kit.box(&"rock", Vector3(-PATH_W * 0.4, -1.8, -l * 0.5 + 0.3), Vector3(PATH_W * 0.8, 1.0, l - 0.6), ["top"])
			_box_collider(c + Vector3(0, -0.4, 0), Vector3(PATH_W, 0.8, l), yaw)
		else:
			kit.box(&"wall", Vector3(-PATH_W * 0.5, -0.2, -l * 0.5), Vector3(PATH_W, 0.24, l))
		# edge trims
		kit.box(&"trim", Vector3(-PATH_W * 0.5, 0.0, -l * 0.5), Vector3(0.14, 0.06, l))
		kit.box(&"trim", Vector3(PATH_W * 0.5 - 0.14, 0.0, -l * 0.5), Vector3(0.14, 0.06, l))
		kit.xform = Transform3D.IDENTITY
	if path_has_gap(i):
		# floating stones in the gap hint where to Blink
		var mid_p := from + dir * (length * 0.5)
		for k in 3:
			var p := mid_p + Vector3(rng.randf_range(-2, 2), -1.5 - k * 1.2, rng.randf_range(-1.5, 1.5))
			kit.xform = Transform3D(Basis.from_euler(Vector3(rng.randf(), rng.randf() * TAU, rng.randf())), p)
			kit.block(&"rock", Vector3.ZERO, Vector3.ONE * rng.randf_range(0.5, 1.1))
		kit.xform = Transform3D.IDENTITY


# --------------------------------------------------------------------------
# invisible walls: keep the player (and enemies) on the route

func _blocked(idx: int, ang: float, r: float) -> bool:
	var half := asin(clampf((PATH_W * 0.5 + 0.7) / r, 0.0, 1.0))
	for o: float in _openings.get(idx, []):
		if absf(angle_difference(ang, o)) < half:
			return true
	return false


func _build_walls() -> void:
	var rings := [[-1, Vector3.ZERO, SPAWN_R]]
	for i in arenas.size():
		rings.append([i, arenas[i].center, arenas[i].radius])
	for rr in rings:
		var idx: int = rr[0]
		var c: Vector3 = rr[1]
		var r: float = rr[2] + 0.3
		var n := int(TAU * r / 1.6)
		for s in n:
			var ang := TAU * (s + 0.5) / n
			if _blocked(idx, ang, r):
				continue
			var p := c + Vector3(sin(ang), WALL_H * 0.5, cos(ang)) * Vector3(r, 1, r)
			_box_collider(p, Vector3(TAU * r / n + 0.15, WALL_H, 0.4), ang)
	for i in arenas.size():
		var a: Dictionary = arenas[i]
		var dir: Vector3 = a.entry_dir
		var side := _side(i)
		var len := (a.from as Vector3).distance_to(a.to)
		var mid: Vector3 = ((a.from as Vector3) + (a.to as Vector3)) * 0.5
		for sgn in [-1.0, 1.0]:
			_box_collider(mid + side * sgn * (PATH_W * 0.5 + 0.2) + Vector3.UP * WALL_H * 0.5, Vector3(0.4, WALL_H, len + 1.6), _angle(dir))


# --------------------------------------------------------------------------
# set pieces around arenas and along paths

func _perimeter_spots(idx: int, c: Vector3, r: float, count: int, r_min: float, r_max: float) -> Array[Vector3]:
	var out: Array[Vector3] = []
	for k in count:
		var ang := TAU * (k + rng.randf_range(-0.3, 0.3)) / count
		var rad := rng.randf_range(r_min, r_max)
		if _blocked(idx, ang, r) or _blocked(idx, ang, rad):
			continue
		out.append(c + Vector3(sin(ang), 0, cos(ang)) * rad)
	return out


func _build_arena_dressing(i: int) -> void:
	var a: Dictionary = arenas[i]
	var c: Vector3 = a.center
	var r: float = a.radius
	var kit := _kit()
	var spots := _perimeter_spots(i, c, r, 14 if not a.boss else 20, r + 1.3, r + 3.6)
	for p in spots:
		_prop(kit, p, c)
	# a pair of statues/markers flanking the exit, and the boss dais
	if a.boss:
		_dais(kit, exit_pos)
	_commit(kit, "Arena%d" % i)
	# spawn platform dressing (once)
	if i == 0:
		var k2 := _kit()
		for p in _perimeter_spots(-1, Vector3.ZERO, SPAWN_R, 8, SPAWN_R + 1.2, SPAWN_R + 2.6):
			_prop(k2, p, Vector3.ZERO)
		_commit(k2, "SpawnDressing")


func _build_path_dressing() -> void:
	var kit := _kit()
	for i in arenas.size():
		var a: Dictionary = arenas[i]
		var len := (a.from as Vector3).distance_to(a.to)
		var side := _side(i)
		var n := int(len / 5.0)
		for k in n:
			var t := (k + 0.5) / n
			var p := (a.from as Vector3).lerp(a.to, t)
			for sgn in [-1.0, 1.0]:
				if rng.randf() < 0.75:
					_prop(kit, p + side * sgn * (PATH_W * 0.5 + rng.randf_range(1.2, 2.6)), p, 0.8)
	_commit(kit, "PathDressing")


func _dais(kit: MeshKit, p: Vector3) -> void:
	kit.cylinder(&"wall", p + Vector3(0, 0.02, 0), 3.6, 3.3, 0.3, 24)
	_ring(kit, &"glow", p + Vector3(0, 0.33, 0), 3.0, 0.1, 32)


## One perimeter set piece in the style's kind. `toward` is used to orient
## flat pieces (shelves, mirrors) so they face the arena.
func _prop(kit: MeshKit, p: Vector3, toward: Vector3, s := 1.0) -> void:
	var yaw := atan2(toward.x - p.x, toward.z - p.z)
	var base := Vector3(p.x, 0, p.z)
	match String(style.props):
		"crystals":
			for k in rng.randi_range(2, 4):
				var h := rng.randf_range(1.5, 4.5) * s
				kit.xform = Transform3D(Basis.from_euler(Vector3(rng.randf_range(-0.4, 0.4), rng.randf() * TAU, rng.randf_range(-0.4, 0.4))), base + Vector3(rng.randf_range(-0.8, 0.8), -0.3, rng.randf_range(-0.8, 0.8)))
				kit.shard(&"crystal", Vector3.ZERO, h * 0.17, h)
			kit.xform = Transform3D.IDENTITY
			kit.cylinder(&"rock", base + Vector3(0, -0.4, 0), 1.0 * s, 0.6 * s, 0.7, 7)
		"trees":
			if rng.randf() < 0.55:
				_tree(base, rng.randf_range(0.9, 1.4) * s)
			else:
				# ruined column
				var h := rng.randf_range(1.2, 4.0) * s
				kit.cylinder(&"wall", base, 0.55, 0.5, h, 10)
				kit.cylinder(&"wall", base, 0.75, 0.7, 0.35, 10)
				if rng.randf() < 0.5:
					kit.xform = Transform3D(Basis.from_euler(Vector3(PI * 0.5, rng.randf() * TAU, 0)), base + Vector3(rng.randf_range(-1.5, 1.5), 0.5, rng.randf_range(-1.5, 1.5)))
					kit.cylinder(&"wall", Vector3.ZERO, 0.5, 0.5, rng.randf_range(1.5, 2.5), 10)
					kit.xform = Transform3D.IDENTITY
		"slabs":
			var h := rng.randf_range(2.0, 7.0) * s
			var w := rng.randf_range(1.2, 2.6)
			kit.xform = Transform3D(Basis(Vector3.UP, yaw), base)
			kit.block(&"wall", Vector3.ZERO, Vector3(w, h, w * 0.7))
			kit.block(&"trim", Vector3(0, h * rng.randf_range(0.3, 0.8), w * 0.35 + 0.01), Vector3(w * 0.9, 0.08, 0.04))
			if rng.randf() < 0.4:
				kit.block(&"dark", Vector3(0, h, 0), Vector3(w * 1.2, 0.3, w))
			kit.xform = Transform3D.IDENTITY
		"pipes":
			var h := rng.randf_range(3.0, 7.0) * s
			var r := rng.randf_range(0.3, 0.7)
			kit.cylinder(&"metal", base, r, r, h, 10)
			kit.cylinder(&"brass", base + Vector3(0, h * 0.4, 0), r + 0.08, r + 0.08, 0.25, 10)
			if rng.randf() < 0.5:
				kit.xform = Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, PI * 0.5), base + Vector3(0, h - r, 0))
				kit.cylinder(&"metal", Vector3.ZERO, r * 0.8, r * 0.8, 3.0, 8)
				kit.xform = Transform3D.IDENTITY
			if rng.randf() < 0.4:
				kit.block(&"wall", base + Vector3(0.9, 0, 0.6), Vector3(1.4, 1.2, 1.2))
				kit.block(&"glow", base + Vector3(0.9, 1.2, 0.6), Vector3(0.3, 0.12, 0.3))
		"buildings":
			var h := rng.randf_range(5.0, 13.0) * s
			var w := rng.randf_range(3.0, 5.0)
			kit.xform = Transform3D(Basis(Vector3.UP, yaw), base)
			kit.block(&"wall", Vector3(0, 0, -w * 0.4), Vector3(w, h, w))
			var floors := int(h / 2.6)
			for f in floors:
				for k in 2:
					var key: StringName = &"window" if rng.randf() < 0.45 else &"dark"
					kit.block(key, Vector3((k - 0.5) * w * 0.45, 1.1 + f * 2.6, w * 0.1 + 0.02), Vector3(0.8, 1.2, 0.05))
			kit.block(&"dark", Vector3(0, h, -w * 0.4), Vector3(w + 0.3, 0.4, w + 0.3))
			kit.xform = Transform3D.IDENTITY
		"spikes":
			for k in rng.randi_range(2, 4):
				var h := rng.randf_range(2.0, 5.0) * s
				kit.xform = Transform3D(Basis.from_euler(Vector3(rng.randf_range(-0.5, 0.5), rng.randf() * TAU, rng.randf_range(-0.5, 0.5))), base + Vector3(rng.randf_range(-1, 1), -0.3, rng.randf_range(-1, 1)))
				kit.cylinder(&"wall", Vector3.ZERO, h * 0.18, 0.0, h, 5, false)
			kit.xform = Transform3D.IDENTITY
			if rng.randf() < 0.45:
				# war banner on a broken spear
				kit.cylinder(&"metal", base + Vector3(0.8, 0, 0), 0.05, 0.05, 3.6, 5)
				kit.xform = Transform3D(Basis(Vector3.UP, yaw), base + Vector3(0.8, 3.4, 0))
				kit.quad(&"banner", Vector3(0, 0, 0), Vector3(1.2, -0.2, 0), Vector3(1.1, -1.6, 0), Vector3(0, -1.5, 0))
				kit.xform = Transform3D.IDENTITY
		"shelves":
			var h := rng.randf_range(3.0, 6.0) * s
			var w := rng.randf_range(2.0, 3.2)
			kit.xform = Transform3D(Basis(Vector3.UP, yaw), base)
			kit.block(&"wall", Vector3(0, 0, -0.35), Vector3(w, h, 0.7))
			var rows := int(h / 0.7)
			for rrow in rows:
				var x := -w * 0.45
				while x < w * 0.43:
					var bw := rng.randf_range(0.06, 0.16)
					var bh := rng.randf_range(0.38, 0.55)
					var key: StringName = [&"paper", &"ink", &"dark", &"paper"][rng.randi() % 4]
					kit.box(key, Vector3(x, 0.15 + rrow * 0.7, 0.0), Vector3(bw, bh, 0.06))
					x += bw + 0.015
			kit.xform = Transform3D.IDENTITY
		"mirrors":
			var h := rng.randf_range(3.0, 5.5) * s
			kit.xform = Transform3D(Basis(Vector3.UP, yaw), base)
			kit.block(&"wall", Vector3.ZERO, Vector3(1.9, 0.4, 0.5))
			kit.block(&"brass", Vector3(0, 0.4, 0), Vector3(1.6, h, 0.16))
			kit.block(&"mirror", Vector3(0, 0.55, 0.09), Vector3(1.35, h - 0.3, 0.02))
			kit.pyramid(&"brass", Vector3(0, h + 0.4, 0), 0.25, 0.6)
			kit.xform = Transform3D.IDENTITY
		"rods":
			var h := rng.randf_range(3.0, 6.0) * s
			kit.cylinder(&"rock", base + Vector3(0, -0.3, 0), 0.9, 0.6, 0.8, 7)
			kit.cylinder(&"metal", base, 0.08, 0.06, h, 6)
			kit.cylinder(&"glow", base + Vector3(0, h, 0), 0.14, 0.0, 0.5, 6)
			for k in 3:
				kit.cylinder(&"brass", base + Vector3(0, h * (0.3 + k * 0.2), 0), 0.22, 0.22, 0.05, 8)
		"monoliths":
			var h := rng.randf_range(3.5, 8.0) * s
			kit.xform = Transform3D(Basis(Vector3.UP, yaw + rng.randf_range(-0.2, 0.2)) * Basis(Vector3.FORWARD, rng.randf_range(-0.08, 0.08)), base)
			kit.block(&"wall", Vector3.ZERO, Vector3(1.4, h, 0.7))
			kit.block(&"glow", Vector3(0, 0.3, 0.36), Vector3(0.05, h * 0.85, 0.02))
			kit.xform = Transform3D.IDENTITY
		"exhibits":
			# a pedestal with a glass case and a little piece of another world
			kit.xform = Transform3D(Basis(Vector3.UP, yaw), base)
			kit.block(&"wall", Vector3.ZERO, Vector3(1.4, 1.0, 1.4))
			kit.block(&"brass", Vector3(0, 1.0, 0), Vector3(1.5, 0.06, 1.5))
			kit.block(&"glass", Vector3(0, 1.06, 0), Vector3(1.2, 1.5, 1.2))
			match rng.randi() % 5:
				0:
					kit.cylinder(&"crystal", Vector3(0, 1.06, 0), 0.2, 0.0, 1.0, 6, false)
				1:
					kit.cylinder(&"metal", Vector3(0, 1.06, 0), 0.18, 0.18, 0.9, 8)
				2:
					kit.block(&"ink", Vector3(0, 1.06, 0), Vector3(0.5, 0.12, 0.35))
					kit.block(&"paper", Vector3(0, 1.18, 0), Vector3(0.48, 0.04, 0.33))
				3:
					kit.block(&"mirror", Vector3(0, 1.06, 0), Vector3(0.6, 0.9, 0.04))
				_:
					kit.cylinder(&"glow", Vector3(0, 1.06, 0), 0.25, 0.0, 0.7, 4)
			kit.xform = Transform3D.IDENTITY
			if rng.randf() < 0.5:
				kit.cylinder(&"metal", base + Vector3(1.3, 0, 0), 0.04, 0.04, 1.0, 5)
				kit.cylinder(&"metal", base + Vector3(-1.3, 0, 0), 0.04, 0.04, 1.0, 5)
		"ziggurat":
			# a stepped mudbrick shrine with a lapis top, sometimes a cedar
			var w := rng.randf_range(2.2, 3.4) * s
			var th := rng.randf_range(0.7, 1.1) * s
			kit.xform = Transform3D(Basis(Vector3.UP, yaw), base)
			var y := 0.0
			for t in 3:
				var tw := w * (1.0 - t * 0.28)
				kit.block(&"wall", Vector3(0, y, 0), Vector3(tw, th, tw))
				y += th
			kit.block(&"tile", Vector3(0, y, 0), Vector3(w * 0.32, th * 0.8, w * 0.32))
			kit.block(&"tile", Vector3(0, th * 0.5, w * 0.5 + 0.01), Vector3(w * 0.7, th * 0.18, 0.04))
			kit.block(&"wall", Vector3(0, 0, w * 0.5), Vector3(w * 0.22, th, w * 0.4))
			kit.xform = Transform3D.IDENTITY
			if rng.randf() < 0.35:
				_tree(base + Vector3(rng.randf_range(-1.6, 1.6), 0, rng.randf_range(-1.6, 1.6)), rng.randf_range(0.9, 1.3) * s)
		"columns":
			# a marble column, whole or broken, on a stepped base
			var h := rng.randf_range(3.5, 6.0) * s
			var broken := rng.randf() < 0.35
			if broken:
				h *= rng.randf_range(0.35, 0.6)
			kit.block(&"marble", base, Vector3(1.5, 0.25, 1.5))
			kit.block(&"marble", base + Vector3(0, 0.25, 0), Vector3(1.2, 0.2, 1.2))
			kit.cylinder(&"marble", base + Vector3(0, 0.45, 0), 0.48, 0.42, h, 16)
			if not broken:
				kit.cylinder(&"marble", base + Vector3(0, 0.45 + h, 0), 0.42, 0.62, 0.3, 16)
				kit.block(&"marble", base + Vector3(0, 0.75 + h, 0), Vector3(1.4, 0.22, 1.4))
				if rng.randf() < 0.4:
					# a fallen lintel resting across the top
					kit.xform = Transform3D(Basis(Vector3.UP, yaw + PI * 0.5), base + Vector3(0, 0.97 + h, 0))
					kit.block(&"marble", Vector3(1.1, 0, 0), Vector3(3.0, 0.6, 0.9))
					kit.block(&"trim", Vector3(1.1, 0.3, 0.46), Vector3(2.8, 0.05, 0.02))
					kit.xform = Transform3D.IDENTITY
			else:
				kit.xform = Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, PI * 0.5), base + Vector3(rng.randf_range(-1.2, 1.2), 0.42, rng.randf_range(-1.2, 1.2)))
				kit.cylinder(&"marble", Vector3.ZERO, 0.42, 0.42, rng.randf_range(1.0, 2.0), 16)
				kit.xform = Transform3D.IDENTITY
		"obelisks":
			if rng.randf() < 0.6:
				var h := rng.randf_range(4.0, 8.0) * s
				kit.block(&"wall", base, Vector3(1.4, 0.5, 1.4))
				kit.xform = Transform3D(Basis(Vector3.UP, PI * 0.25), base + Vector3(0, 0.5, 0))
				kit.cylinder(&"wall", Vector3.ZERO, 0.62, 0.42, h, 4)
				kit.cylinder(&"gold", Vector3(0, h, 0), 0.42, 0.0, 0.55, 4, false)
				kit.xform = Transform3D.IDENTITY
				kit.block(&"trim", base + Vector3(0, 0.5 + h * 0.55, 0.38), Vector3(0.1, h * 0.35, 0.03))
			else:
				# a small pyramid half buried in sand
				var hw := rng.randf_range(1.4, 2.4) * s
				kit.xform = Transform3D(Basis(Vector3.UP, yaw), base + Vector3(0, -0.3, 0))
				kit.pyramid(&"wall", Vector3.ZERO, hw, hw * 1.25)
				kit.pyramid(&"gold", Vector3(0, hw * 1.0, 0), hw * 0.2, hw * 0.25)
				kit.xform = Transform3D.IDENTITY
		"runestones":
			var pick := rng.randf()
			if pick < 0.5:
				var h := rng.randf_range(2.0, 3.6) * s
				kit.xform = Transform3D(Basis(Vector3.UP, yaw + rng.randf_range(-0.3, 0.3)) * Basis(Vector3.FORWARD, rng.randf_range(-0.1, 0.1)), base)
				kit.cylinder(&"wall", Vector3(0, -0.2, 0), 0.75, 0.45, h, 6)
				kit.block(&"glow", Vector3(0, h * 0.15, 0.5), Vector3(0.06, h * 0.6, 0.04))
				kit.block(&"snow", Vector3(0, h - 0.25, 0), Vector3(0.75, 0.18, 0.6))
				kit.xform = Transform3D.IDENTITY
			elif pick < 0.8:
				# a snowy pine
				var h := rng.randf_range(4.0, 7.0) * s
				kit.cylinder(&"dark", base, 0.18, 0.14, h * 0.3, 6)
				for t in 3:
					var r := (1.5 - t * 0.38) * s
					kit.cylinder(&"leaf", base + Vector3(0, h * (0.22 + t * 0.22), 0), r, 0.0, h * 0.38, 8, false)
					kit.cylinder(&"snow", base + Vector3(0, h * (0.22 + t * 0.22) + h * 0.2, 0), r * 0.48, 0.0, h * 0.18, 8, false)
			else:
				kit.cylinder(&"rock", base + Vector3(0, -0.3, 0), 1.3 * s, 0.7 * s, 1.1 * s, 7)
				kit.cylinder(&"snow", base + Vector3(0, 0.75 * s, 0), 0.72 * s, 0.2 * s, 0.25 * s, 7)
		"iwans":
			if rng.randf() < 0.55:
				# a tiled iwan arch facing the arena
				var w := rng.randf_range(2.6, 3.6) * s
				var h := rng.randf_range(3.6, 5.0) * s
				kit.xform = Transform3D(Basis(Vector3.UP, yaw), base)
				kit.block(&"wall", Vector3(0, 0, -0.6), Vector3(w, h, 0.6))
				kit.block(&"wall", Vector3(-w * 0.39, 0, 0), Vector3(w * 0.22, h, 0.6))
				kit.block(&"wall", Vector3(w * 0.39, 0, 0), Vector3(w * 0.22, h, 0.6))
				kit.block(&"wall", Vector3(0, h * 0.78, 0), Vector3(w, h * 0.22, 0.6))
				kit.block(&"mirror", Vector3(0, 0.2, -0.29), Vector3(w * 0.52, h * 0.55, 0.02))
				kit.block(&"tile", Vector3(0, h * 0.8, 0.31), Vector3(w * 0.9, h * 0.16, 0.03))
				kit.block(&"tile", Vector3(-w * 0.39, 0.0, 0.31), Vector3(w * 0.18, h * 0.12, 0.03))
				kit.block(&"tile", Vector3(w * 0.39, 0.0, 0.31), Vector3(w * 0.18, h * 0.12, 0.03))
				kit.block(&"gold", Vector3(0, h, 0), Vector3(w + 0.1, 0.12, 0.7))
				kit.xform = Transform3D.IDENTITY
			else:
				# a cypress
				var h := rng.randf_range(4.5, 7.5) * s
				kit.cylinder(&"dark", base, 0.15, 0.12, 0.6, 6)
				kit.cylinder(&"leaf", base + Vector3(0, 0.4, 0), 0.55 * s, 0.7 * s, h * 0.45, 9)
				kit.cylinder(&"leaf", base + Vector3(0, 0.4 + h * 0.45, 0), 0.7 * s, 0.0, h * 0.55, 9, false)
		"stones":
			if rng.randf() < 0.5:
				_tree(base, rng.randf_range(1.0, 1.5) * s)
			else:
				for k in rng.randi_range(1, 2):
					var h := rng.randf_range(2.2, 4.2) * s
					var off := Vector3(rng.randf_range(-0.9, 0.9), 0, rng.randf_range(-0.9, 0.9))
					kit.xform = Transform3D(Basis(Vector3.UP, yaw + rng.randf_range(-0.4, 0.4)) * Basis(Vector3.FORWARD, rng.randf_range(-0.12, 0.12)), base + off)
					kit.cylinder(&"wall", Vector3(0, -0.2, 0), 0.62, 0.38, h, 5)
					if rng.randf() < 0.5:
						kit.block(&"trim", Vector3(0, h * 0.2, 0.45), Vector3(0.05, h * 0.5, 0.04))
					kit.xform = Transform3D.IDENTITY
				if rng.randf() < 0.3:
					# a lintel across two stones, like a trilithon
					kit.xform = Transform3D(Basis(Vector3.UP, yaw + PI * 0.5), base)
					kit.block(&"wall", Vector3(-1.0, 0, 0), Vector3(0.8, 3.2 * s, 0.7))
					kit.block(&"wall", Vector3(1.0, 0, 0), Vector3(0.8, 3.2 * s, 0.7))
					kit.block(&"wall", Vector3(0, 3.2 * s, 0), Vector3(3.0, 0.6, 0.8))
					kit.xform = Transform3D.IDENTITY
		"torii":
			if rng.randf() < 0.45:
				var w := rng.randf_range(2.8, 3.6) * s
				var h := rng.randf_range(3.4, 4.4) * s
				kit.xform = Transform3D(Basis(Vector3.UP, yaw + PI * 0.5), base)
				for sx in [-1.0, 1.0]:
					kit.cylinder(&"lacquer", Vector3(sx * w * 0.42, 0, 0), 0.17, 0.15, h, 10)
					kit.cylinder(&"dark", Vector3(sx * w * 0.42, 0, 0), 0.22, 0.22, 0.35, 10)
				kit.block(&"lacquer", Vector3(0, h * 0.74, 0), Vector3(w, 0.18, 0.2))
				kit.block(&"lacquer", Vector3(0, h, 0), Vector3(w * 1.25, 0.24, 0.34))
				kit.block(&"dark", Vector3(0, h + 0.24, 0), Vector3(w * 1.35, 0.14, 0.42))
				kit.block(&"dark", Vector3(0, h * 0.74 + 0.18, 0), Vector3(0.16, h * 0.26 - 0.18, 0.16))
				kit.xform = Transform3D.IDENTITY
			else:
				# a stone lantern, its fire box lit
				var k2 := s * rng.randf_range(0.9, 1.2)
				kit.block(&"rock", base, Vector3(0.9, 0.2, 0.9) * k2)
				kit.cylinder(&"rock", base + Vector3(0, 0.2 * k2, 0), 0.16 * k2, 0.14 * k2, 0.9 * k2, 8)
				kit.block(&"rock", base + Vector3(0, 1.1 * k2, 0), Vector3(0.75, 0.15, 0.75) * k2)
				kit.block(&"window", base + Vector3(0, 1.25 * k2, 0), Vector3(0.46, 0.42, 0.46) * k2)
				kit.xform = Transform3D(Basis(Vector3.UP, PI * 0.25), base + Vector3(0, 1.67 * k2, 0))
				kit.pyramid(&"rock", Vector3.ZERO, 0.62 * k2, 0.42 * k2)
				kit.xform = Transform3D.IDENTITY
		"pagodas":
			if rng.randf() < 0.45:
				var w := rng.randf_range(1.8, 2.4) * s
				var tiers := rng.randi_range(2, 4)
				kit.xform = Transform3D(Basis(Vector3.UP, yaw), base)
				kit.block(&"rock", Vector3.ZERO, Vector3(w * 1.3, 0.35, w * 1.3))
				var y := 0.35
				for t in tiers:
					var tw := w * (1.0 - t * 0.16)
					var th := 1.1 * s
					for cx in [-1.0, 1.0]:
						for cz in [-1.0, 1.0]:
							kit.cylinder(&"lacquer", Vector3(cx * tw * 0.4, y, cz * tw * 0.4), 0.1, 0.1, th, 6)
					kit.block(&"paper", Vector3(0, y, 0), Vector3(tw * 0.7, th, tw * 0.7))
					y += th
					kit.cylinder(&"roof", Vector3(0, y, 0), tw * 0.95, tw * 0.35, 0.45 * s, 4)
					y += 0.45 * s
				kit.cylinder(&"gold", Vector3(0, y, 0), 0.08, 0.02, 1.0, 6)
				kit.xform = Transform3D.IDENTITY
			else:
				# a tall scholar's rock
				var h := rng.randf_range(2.0, 4.5) * s
				kit.xform = Transform3D(Basis.from_euler(Vector3(rng.randf_range(-0.15, 0.15), rng.randf() * TAU, rng.randf_range(-0.15, 0.15))), base)
				kit.cylinder(&"rock", Vector3(0, -0.2, 0), 0.7, 0.9, h * 0.5, 7)
				kit.cylinder(&"rock", Vector3(0.2, h * 0.45, 0), 0.9, 0.4, h * 0.55, 7)
				kit.xform = Transform3D.IDENTITY
		"stepped":
			if rng.randf() < 0.4:
				_tree(base, rng.randf_range(1.1, 1.6) * s)
			else:
				# a small stepped temple with a stair facing the arena
				var w := rng.randf_range(2.6, 3.6) * s
				var th := 0.55 * s
				kit.xform = Transform3D(Basis(Vector3.UP, yaw), base)
				var y := 0.0
				for t in 4:
					var tw := w * (1.0 - t * 0.2)
					kit.block(&"wall", Vector3(0, y, 0), Vector3(tw, th, tw))
					y += th
				kit.block(&"wall", Vector3(0, y, 0), Vector3(w * 0.32, 0.9 * s, w * 0.32))
				kit.block(&"dark", Vector3(0, y, w * 0.16 + 0.01), Vector3(w * 0.12, 0.6 * s, 0.02))
				kit.block(&"trim", Vector3(0, y + 0.9 * s, 0), Vector3(w * 0.36, 0.08, w * 0.36))
				for t in 4:
					kit.block(&"rock", Vector3(0, t * th, w * (0.5 - t * 0.1)), Vector3(w * 0.22, th, w * 0.12))
				kit.xform = Transform3D.IDENTITY
		"birches":
			if rng.randf() < 0.65:
				for k in rng.randi_range(1, 3):
					var h := rng.randf_range(5.0, 8.0) * s
					var p2 := base + Vector3(rng.randf_range(-1.2, 1.2), 0, rng.randf_range(-1.2, 1.2))
					kit.xform = Transform3D(Basis(Vector3.FORWARD, rng.randf_range(-0.08, 0.08)), p2)
					kit.cylinder(&"birch", Vector3.ZERO, 0.17, 0.09, h, 7)
					for b in 4:
						kit.cylinder(&"dark", Vector3(0, rng.randf_range(0.5, h * 0.7), 0), 0.165, 0.165, 0.07, 7, false)
					kit.cylinder(&"autumn", Vector3(0, h * 0.55, 0), 0.9, 0.0, h * 0.55, 7, false)
					kit.xform = Transform3D.IDENTITY
			else:
				# a log house with a carved gable
				var w := rng.randf_range(2.6, 3.4) * s
				kit.xform = Transform3D(Basis(Vector3.UP, yaw), base + Vector3(0, 0, -w * 0.3))
				kit.block(&"wall", Vector3.ZERO, Vector3(w, 2.0 * s, w * 0.9))
				kit.block(&"window", Vector3(0, 0.8 * s, w * 0.45 + 0.01), Vector3(0.5, 0.55, 0.03))
				kit.block(&"trim", Vector3(0, 0.75 * s, w * 0.45 + 0.02), Vector3(0.7, 0.06, 0.03))
				kit.gable_roof(&"roof", Vector3(-w * 0.5, 2.0 * s, -w * 0.45), w, w * 0.9, 1.2 * s, 0.3, &"wall")
				kit.xform = Transform3D.IDENTITY
		_:
			kit.block(&"wall", base, Vector3(1, 2, 1))


## A kit tree or flowering bush. Trees are gathered and drawn as one
## MultiMesh per kind (with the wind shader) rather than one scene each:
## a jungle vista of thirty trees used to cost sixty draw calls.
func _tree(p: Vector3, s: float, shadows := true) -> void:
	var names := ["CommonTree_1", "CommonTree_2", "CommonTree_3", "CommonTree_4", "CommonTree_5", "TwistedTree_1", "Bush_Common_Flowers"]
	var key := "%s|%s" % [names[rng.randi() % names.size()], shadows]
	if not _trees.has(key):
		_trees[key] = [] as Array[Transform3D]
	(_trees[key] as Array[Transform3D]).append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * s), p))


func _flush_trees() -> void:
	if _trees.is_empty():
		return
	var holder := Node3D.new()
	holder.name = "Trees"
	root.add_child(holder)
	for key: String in _trees:
		var parts := key.split("|")
		Foliage.scatter(holder, parts[0], _trees[key], Color.WHITE, 400.0, 0.0, parts[1] == "true")


## Ground cover (DimensionStyles.SCATTER): stones, grass, ferns and flowers
## in a band round each arena and the spawn, and along both sides of the
## paths on ground levels. Its own random stream, so the set pieces stay
## where they were.
func _build_scatter() -> void:
	var kinds := DimensionStyles.scatter_of(dim)
	if kinds.is_empty():
		return
	var r2 := RandomNumberGenerator.new()
	r2.seed = 7700 + chapter * 31
	var rings := [[-1, Vector3.ZERO, SPAWN_R, 0.5]]
	for i in arenas.size():
		rings.append([i, arenas[i].center, arenas[i].radius, 1.0])
	var holder := Node3D.new()
	holder.name = "GroundCover"
	root.add_child(holder)
	for entry: Array in kinds:
		var kind: String = entry[0]
		var tint := Color(entry[2])
		var xs: Array[Transform3D] = []
		for rr: Array in rings:
			var idx: int = rr[0]
			var c: Vector3 = rr[1]
			var r: float = rr[2]
			var n := int(float(entry[1]) * float(rr[3]))
			for k in n:
				var ang := r2.randf() * TAU
				# islands: the rim of the floor; ground: the band outside it
				var rad := r2.randf_range(r - 2.6, r - 0.5) if islands() else r2.randf_range(r + 0.3, r + 5.0)
				if _blocked(idx, ang, maxf(rad, 1.0)):
					continue
				xs.append(_cover_xform(r2, c + Vector3(sin(ang), 0, cos(ang)) * rad, entry))
		if not islands():
			for i in arenas.size():
				var a: Dictionary = arenas[i]
				var side := _side(i)
				var m := int(float(entry[1]) * 0.6)
				for k in m:
					var p := (a.from as Vector3).lerp(a.to, r2.randf())
					var off := PATH_W * 0.5 + r2.randf_range(0.3, 3.5)
					xs.append(_cover_xform(r2, p + side * off * (1.0 if r2.randf() < 0.5 else -1.0), entry))
		var grass := not (kind.begins_with("Rock") or kind.begins_with("Pebble") or kind.begins_with("Bush"))
		Foliage.scatter(holder, kind, xs, tint, 400.0, 0.0, not grass)
		for t in xs:
			scatter_points.append(t.origin)


static func _cover_xform(r2: RandomNumberGenerator, p: Vector3, entry: Array) -> Transform3D:
	var s := r2.randf_range(float(entry[3]), float(entry[4]))
	var b := Basis(Vector3.UP, r2.randf() * TAU)
	if String(entry[0]).begins_with("Rock"):
		b = Basis.from_euler(Vector3(r2.randf_range(-0.3, 0.3), r2.randf() * TAU, r2.randf_range(-0.3, 0.3)))
		p.y -= 0.15 * s   # bedded in, not perched
	return Transform3D(b.scaled(Vector3.ONE * s), Vector3(p.x, 0.0 if p.y > -0.5 else p.y, p.z))


# --------------------------------------------------------------------------
# distant skyline (no collision, no shadows)

func _build_vista() -> void:
	var kit := _kit()
	var mid := Vector3(0, 0, arenas[3].center.z * 0.5)
	var span := absf(arenas[3].center.z) * 0.5 + 60.0
	var kind := String(style.vista)
	var count := 34
	for k in count:
		var ang := TAU * k / count + rng.randf_range(-0.05, 0.05)
		var rad := rng.randf_range(55.0, 95.0)
		var p := mid + Vector3(sin(ang) * rad, 0, cos(ang) * (span + rad * 0.3))
		var base_y := -20.0 if islands() else -0.5
		match kind:
			"spires":
				var h := rng.randf_range(20, 55)
				kit.xform = Transform3D(Basis(Vector3.FORWARD, rng.randf_range(-0.2, 0.2)), p + Vector3(0, base_y, 0))
				kit.cylinder(&"crystal", Vector3.ZERO, rng.randf_range(2, 5), 0.0, h, 6, false)
			"canopy":
				_tree(p + Vector3(0, -0.5, 0), rng.randf_range(3.5, 6.0), false)
			"brutal":
				var h := rng.randf_range(18, 50)
				var w := rng.randf_range(8, 16)
				kit.block(&"wall", p + Vector3(0, base_y, 0), Vector3(w, h, w))
				kit.block(&"trim", p + Vector3(0, base_y + h * 0.7, w * 0.5 + 0.05), Vector3(w * 0.8, 0.3, 0.1))
			"cavern":
				var h := 60.0
				kit.cylinder(&"rock", p + Vector3(0, -1, 0), rng.randf_range(5, 10), rng.randf_range(3, 8), h, 8)
				if rng.randf() < 0.3:
					kit.block(&"glow", p + Vector3(0, rng.randf_range(4, 14), 0), Vector3(0.6, 0.6, 0.6))
			"skyline":
				var h := rng.randf_range(18, 60)
				var w := rng.randf_range(8, 14)
				kit.block(&"wall", p + Vector3(0, base_y, 0), Vector3(w, h, w))
				for f in int(h / 4.0):
					if rng.randf() < 0.35:
						kit.block(&"window", p + Vector3(rng.randf_range(-w * 0.4, w * 0.4), base_y + 2 + f * 4.0, 0), Vector3(1.2, 1.6, w + 0.1))
			"mesas":
				var h := rng.randf_range(10, 35)
				kit.cylinder(&"rock", p + Vector3(0, -0.5, 0), rng.randf_range(10, 20), rng.randf_range(7, 14), h, 9)
			"stacks":
				var h := rng.randf_range(25, 60)
				kit.xform = Transform3D(Basis(Vector3.UP, ang + PI), p + Vector3(0, base_y, 0))
				kit.block(&"wall", Vector3.ZERO, Vector3(12, h, 3))
				for row in int(h / 3.0):
					kit.block(&"paper" if rng.randf() < 0.7 else &"ink", Vector3(rng.randf_range(-4, 4), 1 + row * 3.0, 1.55), Vector3(rng.randf_range(2, 5), 2.2, 0.1))
			"palace":
				var h := rng.randf_range(20, 45)
				kit.cylinder(&"wall", p + Vector3(0, base_y, 0), 4.0, 3.5, h, 10)
				kit.cylinder(&"mirror", p + Vector3(0, base_y + h, 0), 4.4, 0.0, h * 0.4, 10)
			"clouds":
				for c in 3:
					kit.cylinder(&"cloud", p + Vector3(rng.randf_range(-8, 8), rng.randf_range(-28, -10), rng.randf_range(-8, 8)), rng.randf_range(6, 12), rng.randf_range(3, 6), rng.randf_range(3, 6), 10)
			"rings":
				if k % 3 == 0:
					kit.xform = Transform3D(Basis(Vector3.UP, ang) * Basis(Vector3.RIGHT, rng.randf_range(-0.6, 0.6)), p + Vector3(0, rng.randf_range(5, 30), 0))
					var pts_o := MeshKit.circle(rng.randf_range(10, 18), 28)
					var pts_i := PackedVector2Array()
					for q in pts_o:
						pts_i.append(q * 0.82)
					kit.ring(&"wall", pts_i, pts_o, 0.0, 2.0)
				else:
					kit.block(&"wall", p + Vector3(0, base_y, 0), Vector3(4, rng.randf_range(20, 50), 4))
			"fusion":
				match k % 4:
					0: kit.cylinder(&"crystal", p + Vector3(0, base_y, 0), 3, 0.0, rng.randf_range(20, 45), 6, false)
					1: kit.block(&"wall", p + Vector3(0, base_y, 0), Vector3(10, rng.randf_range(20, 50), 10))
					2: kit.cylinder(&"metal", p + Vector3(0, base_y, 0), 3, 3, rng.randf_range(25, 50), 10)
					_: kit.cylinder(&"mirror", p + Vector3(0, base_y, 0), 5, 0.0, 30, 8)
			"ziggurats":
				if k % 3 == 0:
					var w := rng.randf_range(16, 26)
					var y := base_y
					for t in 5:
						var tw := w * (1.0 - t * 0.17)
						var th := rng.randf_range(4, 6)
						kit.block(&"wall", p + Vector3(0, y, 0), Vector3(tw, th, tw))
						y += th
					kit.block(&"tile", p + Vector3(0, y, 0), Vector3(w * 0.2, 4, w * 0.2))
				else:
					kit.block(&"wall", p + Vector3(0, base_y, 0), Vector3(rng.randf_range(6, 12), rng.randf_range(4, 9), rng.randf_range(6, 12)))
			"acropolis":
				var h := rng.randf_range(8, 22)
				kit.cylinder(&"rock", p + Vector3(0, base_y, 0), rng.randf_range(10, 16), rng.randf_range(7, 11), h - base_y, 9)
				if k % 3 == 0:
					kit.xform = Transform3D(Basis(Vector3.UP, ang), p + Vector3(0, h, 0))
					kit.block(&"marble", Vector3.ZERO, Vector3(12, 1, 7))
					for c in 6:
						for sz in [-1.0, 1.0]:
							kit.cylinder(&"marble", Vector3(-5 + c * 2.0, 1, sz * 2.8), 0.4, 0.35, 5, 8)
					kit.block(&"marble", Vector3(0, 6, 0), Vector3(12.4, 0.8, 7.2))
					kit.xform = Transform3D.IDENTITY
			"pyramids":
				if k % 4 == 0:
					var hw := rng.randf_range(16, 30)
					kit.xform = Transform3D(Basis(Vector3.UP, rng.randf() * TAU), p + Vector3(0, -0.5, 0))
					kit.pyramid(&"wall", Vector3.ZERO, hw, hw * 1.27)
					kit.xform = Transform3D.IDENTITY
				else:
					kit.cylinder(&"wall", p + Vector3(0, -1.5, 0), rng.randf_range(12, 22), rng.randf_range(4, 10), rng.randf_range(2, 5), 9)
			"fjords":
				var h := rng.randf_range(25, 60)
				var r := rng.randf_range(9, 16)
				kit.cylinder(&"rock", p + Vector3(0, base_y - 5, 0), r, r * 0.25, h - base_y, 6, false)
				kit.cylinder(&"snow", p + Vector3(0, h * 0.72, 0), r * 0.44, 0.0, h * 0.28 + 1.0 - base_y * 0.28, 6, false)
			"domes":
				if k % 2 == 0:
					var r := rng.randf_range(5, 9)
					var h := rng.randf_range(10, 22)
					kit.cylinder(&"wall", p + Vector3(0, base_y, 0), r, r, h, 12)
					kit.cylinder(&"tile", p + Vector3(0, base_y + h, 0), r * 1.02, r * 0.86, r * 0.5, 12)
					kit.cylinder(&"tile", p + Vector3(0, base_y + h + r * 0.5, 0), r * 0.86, r * 0.4, r * 0.45, 12)
					kit.cylinder(&"tile", p + Vector3(0, base_y + h + r * 0.95, 0), r * 0.4, 0.0, r * 0.4, 12, false)
					kit.cylinder(&"wall", p + Vector3(r * 1.8, base_y, 0), 0.9, 0.7, h * 1.6, 8)
					kit.cylinder(&"tile", p + Vector3(r * 1.8, base_y + h * 1.6, 0), 1.0, 0.0, 2.2, 8, false)
				else:
					kit.cylinder(&"leaf", p + Vector3(0, base_y, 0), 1.8, 0.0, rng.randf_range(12, 20), 8, false)
			"hills":
				kit.cylinder(&"hill", p + Vector3(0, -2.0, 0), rng.randf_range(18, 30), rng.randf_range(6, 14), rng.randf_range(5, 14), 10)
				if rng.randf() < 0.5:
					_tree(p + Vector3(rng.randf_range(-6, 6), rng.randf_range(2, 4), rng.randf_range(-6, 6)), rng.randf_range(2.5, 4.0), false)
			"mountains":
				if k % 5 == 0:
					var r := rng.randf_range(35, 50)
					var h := r * 0.8
					kit.cylinder(&"rock", p + Vector3(0, -1, 0), r, r * 0.3, h * 0.7, 14, false)
					kit.cylinder(&"snow", p + Vector3(0, -1 + h * 0.7, 0), r * 0.3, r * 0.06, h * 0.22, 14)
				else:
					_tree(p + Vector3(0, -0.5, 0), rng.randf_range(3.0, 5.0), false)
			"karst":
				var h := rng.randf_range(25, 65)
				var r := rng.randf_range(3.5, 7)
				kit.xform = Transform3D(Basis(Vector3.FORWARD, rng.randf_range(-0.08, 0.08)), p + Vector3(0, base_y - 10, 0))
				kit.cylinder(&"rock", Vector3.ZERO, r * 0.8, r, h * 0.5, 7)
				kit.cylinder(&"rock", Vector3(0, h * 0.5, 0), r, r * 0.55, h * 0.5, 7)
				kit.cylinder(&"leaf", Vector3(0, h, 0), r * 0.6, 0.0, 2.5, 7, false)
				kit.xform = Transform3D.IDENTITY
			"jungle":
				if k % 5 == 0:
					var w := rng.randf_range(18, 26)
					var y := -0.5
					for t in 6:
						var tw := w * (1.0 - t * 0.14)
						kit.block(&"wall", p + Vector3(0, y, 0), Vector3(tw, 3.5, tw))
						y += 3.5
					kit.block(&"wall", p + Vector3(0, y, 0), Vector3(w * 0.25, 5, w * 0.25))
				else:
					_tree(p + Vector3(0, -0.5, 0), rng.randf_range(3.5, 6.0), false)
			"taiga":
				var h := rng.randf_range(14, 26)
				kit.cylinder(&"dark", p + Vector3(0, -0.5, 0), 0.6, 0.4, h * 0.25, 6)
				for t in 3:
					kit.cylinder(&"leaf", p + Vector3(0, h * (0.18 + t * 0.24), 0), (4.2 - t * 1.1), 0.0, h * 0.4, 8, false)
		kit.xform = Transform3D.IDENTITY
	if islands():
		# drifting rocks under the platforms
		for k in 40:
			var p := Vector3(rng.randf_range(-45, 45), rng.randf_range(-24, -6), rng.randf_range(arenas[3].center.z - 30, 25))
			kit.xform = Transform3D(Basis.from_euler(Vector3(rng.randf(), rng.randf() * TAU, rng.randf())), p)
			kit.block(&"rock", Vector3.ZERO, Vector3.ONE * rng.randf_range(1.0, 4.0))
		kit.xform = Transform3D.IDENTITY
	var mi := _commit(kit, "Vista", false)
	if mi:
		mi.extra_cull_margin = 50.0


# --------------------------------------------------------------------------
# lights

func _build_lights() -> void:
	var lamps: bool = style.get("lamps", false)
	for a in arenas:
		var l := OmniLight3D.new()
		l.light_color = accent
		l.light_energy = 1.6 if lamps else 1.0
		l.omni_range = (a.radius as float) + 6.0
		l.shadow_enabled = false
		l.position = (a.center as Vector3) + Vector3(0, 6.5, 0)
		root.add_child(l)
	if lamps:
		var kit := _kit()
		for i in arenas.size():
			var a: Dictionary = arenas[i]
			for p in [_path_point(i, 0.25) + _side(i) * (PATH_W * 0.5 - 0.4), _path_point(i, 0.75) - _side(i) * (PATH_W * 0.5 - 0.4)]:
				var b := Vector3(p.x, 0, p.z)
				kit.cylinder(&"metal", b, 0.07, 0.05, 3.2, 6)
				kit.block(&"window", b + Vector3(0, 3.2, 0), Vector3(0.36, 0.45, 0.36))
				var l := OmniLight3D.new()
				l.light_color = Color(1.0, 0.75, 0.45)
				l.light_energy = 1.2
				l.omni_range = 7.0
				l.position = b + Vector3(0, 3.0, 0)
				root.add_child(l)
		_commit(kit, "Lamps")
