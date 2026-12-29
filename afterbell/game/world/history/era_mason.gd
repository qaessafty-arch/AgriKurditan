class_name EraMason
extends RefCounted
## What the history chapters' buildings are put together with: boxes and turned
## shapes (domes, drums, ovens) in the scanned surfaces of RojanSurfaces, the
## stone fort pieces (Poly Haven, CC0), scanned props, and one solid body for
## all of it. A place makes one or a few of these; each is one mesh.

const FORT := "res://assets/rojan/structures/modular_fort_01/modular_fort_01_piece_%s.res"
const PROP := "res://assets/rojan/props/%s/%s_game.res"
const STRUCT := "res://assets/rojan/structures/%s/%s_game.res"
const ROCK := "res://assets/rojan/rocks/%s/%s_game.res"

var root: Node3D
var body: StaticBody3D
var seen := 1500.0
var frame := Transform3D.IDENTITY      ## everything is put in this frame
var _tools := {}
var _pieces: Array = []
var _towers: Array = []

static var _shapes := {}
static var _lite := {}
static var _surfaces := {}


func _init(parent: Node3D, called: String, at := Vector3.ZERO) -> void:
	root = Node3D.new()
	root.name = called
	root.position = at
	parent.add_child(root)
	body = StaticBody3D.new()
	body.name = "Body"
	body.set_meta(&"surface", &"stone")
	root.add_child(body)


func _tool(key: String) -> MeshGather:
	if not _tools.has(key):
		_tools[key] = MeshGather.new()
	return _tools[key]


static func _tinted(n: int, col: Color) -> PackedColorArray:
	var c := PackedColorArray()
	c.resize(n)
	c.fill(col)
	return c


func box(key: String, at: Vector3, size: Vector3, yaw := 0.0, solid := true, tint := Color.WHITE, tilt := Vector2.ZERO) -> void:
	var xf := frame * Transform3D(Basis.from_euler(Vector3(tilt.x, yaw, tilt.y)), at)
	_tool(key).box(xf, size, Vector3i.ZERO, _tinted(24, tint))
	if solid:
		var s := BoxShape3D.new()
		s.size = size
		_solid(s, xf)


func _solid(s: Shape3D, xf: Transform3D) -> void:
	var cs := CollisionShape3D.new()
	cs.shape = s
	cs.transform = xf
	body.add_child(cs)


## A shape turned about the upright axis. `profile`: (radius, height) from the
## bottom up along the outside; drawn from inside instead with `inward`. From
## angle `a0` to `a1`; `solid` gives it its own surface to stand against.
func turned(key: String, at: Vector3, profile: PackedVector2Array, sides := 24, inward := false, solid := false, tint := Color.WHITE, a0 := 0.0, a1 := TAU) -> void:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var uv := PackedVector2Array()
	var idx := PackedInt32Array()
	var rows := profile.size()
	for j in rows:
		var before := profile[maxi(j - 1, 0)]
		var after := profile[mini(j + 1, rows - 1)]
		var along := (after - before).normalized()
		for i in sides + 1:
			var a := lerpf(a0, a1, float(i) / sides)
			var out := Vector3(cos(a), 0.0, sin(a))
			v.append(out * profile[j].x + Vector3.UP * profile[j].y)
			var nn := (out * along.y - Vector3.UP * along.x).normalized()
			n.append(-nn if inward else nn)
			uv.append(Vector2(a, profile[j].y))
	for j in rows - 1:
		for i in sides:
			var p := j * (sides + 1) + i
			var q := p + sides + 1
			if inward:
				idx.append_array([p, q, p + 1, p + 1, q, q + 1])
			else:
				idx.append_array([p, p + 1, q, p + 1, q + 1, q])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_COLOR] = _tinted(v.size(), tint)
	arr[Mesh.ARRAY_INDEX] = idx
	_tool(key).add(arr, frame * Transform3D(Basis.IDENTITY, at))
	if solid:
		var faces := PackedVector3Array()
		for i in idx:
			faces.append(v[i])
		var s := ConcavePolygonShape3D.new()
		s.backface_collision = true
		s.set_faces(faces)
		_solid(s, frame * Transform3D(Basis.IDENTITY, at))


## A round wall with a gap for a door at angle `door` (radians), `wide` metres.
func ring(key: String, at: Vector3, r: float, thick: float, high: float, door := INF, wide := 1.4, sides := 20, tint := Color.WHITE) -> void:
	for i in sides:
		var a := TAU * (i + 0.5) / sides
		if door != INF and absf(angle_difference(a, door)) * r < wide * 0.5 + 0.1:
			if high > 2.3:
				box(key, at + Vector3(cos(a) * r, high * 0.5 + 1.05, sin(a) * r), Vector3(thick, high - 2.1, TAU * r / sides + 0.12), -a, true, tint)
			continue
		box(key, at + Vector3(cos(a) * r, high * 0.5 - 0.6, sin(a) * r), Vector3(thick, high + 1.2, TAU * r / sides + 0.12), -a, true, tint)


## Steps from `a` up to `b`, `wide` metres across.
func stairs(key: String, a: Vector3, b: Vector3, wide: float, tint := Color.WHITE) -> void:
	var flat := Vector3(b.x - a.x, 0, b.z - a.z)
	var n := maxi(2, ceili(absf(b.y - a.y) / 0.24))
	var yaw := atan2(flat.x, flat.z)
	for i in n:
		var p := a.lerp(b, (i + 0.5) / n)
		var top := lerpf(a.y, b.y, (i + 1.0) / n)
		box(key, Vector3(p.x, top - 0.45, p.z), Vector3(wide, 0.9, flat.length() / n + 0.03), yaw, false, tint)
	# feet go up a plane, not over edges
	var s := BoxShape3D.new()
	var long := a.distance_to(b) + 0.4
	s.size = Vector3(wide, 0.3, long)
	var dir := (b - a).normalized()
	var xf := Transform3D(Basis.looking_at(-dir, Vector3.UP), (a + b) * 0.5 + Vector3(0, 0.12, 0) - Vector3.UP * 0.15)
	_solid(s, frame * xf)


## A plain flat-roofed house for the back of a crowd of them: walls, roof edge,
## beam ends, a door and windows. It is not entered.
func hut(at: Vector3, size: Vector3, yaw: float, key := "stone", seed_value := 0) -> void:
	var was := frame
	frame = frame * Transform3D(Basis(Vector3.UP, yaw), at)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var t := rng.randf_range(0.86, 1.0)
	box(key, Vector3(0, size.y * 0.5 - 1.0, 0), size + Vector3(0, 2.0, 0), 0.0, true, Color(t, t * 0.985, t * 0.96))
	box("roof", Vector3(0, size.y + 0.14, 0), Vector3(size.x + 0.35, 0.30, size.z + 0.35))
	for i in int(size.x / 0.75):
		box("wood", Vector3(-size.x * 0.5 + 0.4 + i * 0.75, size.y - 0.14, 0), Vector3(0.13, 0.14, size.z + 0.7), 0.0, false, Color(0.6, 0.53, 0.45))
	var door := rng.randf_range(-size.x * 0.28, size.x * 0.28)
	var f := size.z * 0.5
	box("wood", Vector3(door, 0.95, f + 0.01), Vector3(1.0, 1.9, 0.08), 0.0, false, Color(0.55, 0.47, 0.40))
	box("wood", Vector3(door, 1.98, f + 0.03), Vector3(1.4, 0.18, 0.16), 0.0, false, Color(0.6, 0.53, 0.45))
	for x: float in [door - 1.9, door + 1.9]:
		if absf(x) < size.x * 0.5 - 0.5:
			box("dark", Vector3(x, size.y * 0.62, f - 0.02), Vector3(0.5, 0.55, 0.08), 0.0, false)
			box("wood", Vector3(x, size.y * 0.62 + 0.36, f + 0.02), Vector3(0.8, 0.12, 0.12), 0.0, false, Color(0.6, 0.53, 0.45))
	frame = was


# --- the fort's pieces and the scans ------------------------------------------

static func lite(m: Mesh) -> Mesh:
	if not Settings.as_phone:
		return m
	if not _lite.has(m):
		_lite[m] = RojanLite.quarter(m)
	return _lite[m]


## A stretch of the thick curtain wall from a to b (its outside to the right
## of the way), stretched a little to fit.
func curtain(a: Vector3, b: Vector3, kind := "wall_thick_straight_01") -> void:
	var m: Mesh = load(FORT % kind)
	var box_ := m.get_aabb()
	var flat := Vector3(b.x - a.x, 0, b.z - a.z)
	var n := maxi(1, roundi(flat.length() / box_.size.z))
	var long := flat.length() / n
	var yaw := atan2(flat.x, flat.z)
	for i in n:
		var p := a.lerp(b, float(i) / n)
		var basis := Basis(Vector3.UP, yaw) * Basis.from_scale(Vector3(1, 1, long / box_.size.z))
		piece(m, Transform3D(basis, p - Basis(Vector3.UP, yaw) * Vector3(box_.size.x * 0.5, 0, 0)))


func tower(at: Vector3, wide := 1.0, tall := 1.0) -> void:
	_towers.append(piece(load(FORT % "tower_round"), Transform3D(Basis(Vector3.UP, at.x).scaled_local(Vector3(wide, tall, wide)), at)))
	_pieces.pop_back()


## The round tower as seen from across the fortress: the scan's own light copy
## has lost its crown of battlements to a ring of spikes.
static func _far_tower() -> ArrayMesh:
	if not _surfaces.has("far tower"):
		var g := MeshGather.new()
		var rings := [Vector2(7.92, 0.0), Vector2(7.7, 1.5), Vector2(7.13, 3.0), Vector2(6.3, 11.6), Vector2(0.05, 11.6)]
		for i in rings.size() - 1:
			var cm := CylinderMesh.new()
			cm.radial_segments = 18
			cm.rings = 0
			cm.cap_top = false
			cm.cap_bottom = false
			cm.bottom_radius = rings[i].x
			cm.top_radius = rings[i + 1].x
			cm.height = maxf(rings[i + 1].y - rings[i].y, 0.02)
			var arr := cm.get_mesh_arrays()
			arr[Mesh.ARRAY_COLOR] = _tinted((arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size(), Color.WHITE)
			g.add(arr, Transform3D(Basis.IDENTITY, Vector3.UP * (rings[i].y + cm.height * 0.5)))
		for i in 9:
			var a := TAU * i / 9.0
			g.box(Transform3D(Basis(Vector3.UP, -a), Vector3(cos(a) * 5.85, 12.5, sin(a) * 5.85)), Vector3(0.9, 1.95, 2.5), Vector3i.ZERO, _tinted(24, Color.WHITE))
		var mesh := ArrayMesh.new()
		g.commit(mesh)
		_surfaces["far tower"] = mesh
	return _surfaces["far tower"]


func piece(m: Mesh, xf: Transform3D, solid := true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = lite(m)
	mi.transform = frame * xf
	mi.visibility_range_end = seen
	root.add_child(mi)
	_pieces.append(mi)
	if solid:
		if not _shapes.has(m):
			_shapes[m] = m.create_trimesh_shape()
		_solid(_shapes[m], frame * xf)
	return mi


## A scanned thing standing at `at`.
func prop(asset: String, at: Vector3, yaw := 0.0, size := 1.0, solid := false, from := PROP) -> MeshInstance3D:
	var m: Mesh = load(from % [asset, asset])
	var a := m.get_aabb()
	var basis := Basis(Vector3.UP, yaw).scaled(Vector3.ONE * size)
	var mi := MeshInstance3D.new()
	mi.name = asset
	mi.mesh = lite(m)
	mi.transform = frame * Transform3D(basis, at - basis * Vector3(a.get_center().x, a.position.y, a.get_center().z))
	mi.visibility_range_end = 40.0 + a.size.length() * size * 26.0
	root.add_child(mi)
	if solid:
		var s := BoxShape3D.new()
		s.size = a.size * size
		_solid(s, frame * Transform3D(Basis(Vector3.UP, yaw), at + Vector3.UP * a.size.y * size * 0.5))
	return mi


## The fort's masonry is grey-tan limestone: the walls made here take its colour.
static func surface(key: String) -> Material:
	if key != "stone" and key != "roof" and key != "plaster":
		return RojanSurfaces.material(key)
	if not _surfaces.has(key):
		var m := RojanSurfaces.material(key).duplicate() as StandardMaterial3D
		m.albedo_color = {"stone": Color(1.13, 1.46, 1.70), "roof": Color(0.98, 1.08, 1.25), "plaster": Color(1.1, 1.22, 1.5)}[key]
		_surfaces[key] = m
	return _surfaces[key]


## Far walls keep the masonry of the near ones: their light meshes have no
## picture of their own, and plain colour looked like plaster from the yard.
static func _far_stone() -> StandardMaterial3D:
	if not _surfaces.has("far"):
		var m := surface("stone").duplicate() as StandardMaterial3D
		m.vertex_color_use_as_albedo = false
		m.albedo_color = Color(1.16, 1.40, 1.66)
		m.uv1_scale *= 0.55
		m.normal_enabled = false
		_surfaces["far"] = m
	return _surfaces["far"]


## Snow on the flat roofs, or the clay under it again.
static func set_snow(lying: bool) -> void:
	var m := surface("roof") as StandardMaterial3D
	if not m.has_meta(&"bare"):
		m.set_meta(&"bare", [m.albedo_texture, m.albedo_color])
	var bare: Array = m.get_meta(&"bare")
	m.albedo_texture = load(RojanSurfaces.TEX % ["snow_02", "snow_02", "diff"]) if lying else bare[0]
	m.albedo_color = Color(1.0, 1.0, 1.0) if lying else bare[1]


## Lays the gathered shapes down as one mesh.
func done() -> Node3D:
	for far: MeshInstance3D in RojanLite.patch_props(root, _pieces):      # far off, a patch of wall is one light mesh
		far.material_override = _far_stone()
	_pieces.clear()
	for t: MeshInstance3D in _towers:
		if RojanLite.of(t.mesh) != null:
			var far := MeshInstance3D.new()
			far.name = "FarTower"
			far.mesh = _far_tower()
			far.transform = t.transform
			far.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			far.material_override = _far_stone()
			root.add_child(far)
			RojanLite.swap([t], far, RojanLite.switch_distance(), seen, 1.0)
	_towers.clear()
	if _tools.is_empty():
		return root
	var mesh := ArrayMesh.new()
	for key: String in _tools:
		(_tools[key] as MeshGather).commit(mesh)
		mesh.surface_set_material(mesh.get_surface_count() - 1, EraThings.paint(key) if EraThings.PAINT.has(key) else surface(key))
	var mi := MeshInstance3D.new()
	mi.name = "Mesh"
	mi.mesh = mesh
	mi.visibility_range_end = seen
	root.add_child(mi)
	_tools.clear()
	return root
