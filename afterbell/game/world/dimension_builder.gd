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
	var c := StandardMaterial3D.new()
	c.albedo_color = Color(accent, 0.82)
	c.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	c.emission_enabled = true
	c.emission = accent
	c.emission_energy_multiplier = 1.8
	c.roughness = 0.05
	c.metallic = 0.3
	c.rim_enabled = true
	c.rim = 0.6
	mats[&"crystal"] = c
	var g := StandardMaterial3D.new()
	g.albedo_color = Color(0.7, 0.8, 0.9, 0.22)
	g.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	g.roughness = 0.02
	g.metallic = 0.5
	mats[&"glass"] = g
	var red := _plain(Color(0.45, 0.08, 0.06), 0.8)
	mats[&"banner"] = red
	red.cull_mode = BaseMaterial3D.CULL_DISABLED


func _kit() -> MeshKit:
	var k := MeshKit.new()
	k.set_scale(&"floor", 2.6)
	k.set_scale(&"wall", 2.2)
	k.set_scale(&"rock", 2.4)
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
				kit.cylinder(&"crystal", Vector3.ZERO, h * 0.17, 0.0, h, 6, false)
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
		_:
			kit.block(&"wall", base, Vector3(1, 2, 1))


func _tree(p: Vector3, s: float) -> void:
	var names := ["CommonTree_1", "CommonTree_2", "CommonTree_3", "CommonTree_4", "CommonTree_5", "TwistedTree_1", "Bush_Common_Flowers"]
	var scene: PackedScene = load("res://assets/nature/%s.gltf" % names[rng.randi() % names.size()])
	var n := scene.instantiate() as Node3D
	n.position = p
	n.scale = Vector3.ONE * s
	n.rotation.y = rng.randf() * TAU
	root.add_child(n)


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
				_tree(p + Vector3(0, -0.5, 0), rng.randf_range(3.5, 6.0))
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
