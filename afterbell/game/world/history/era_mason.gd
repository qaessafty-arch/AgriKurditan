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
var ground := 0.0                      ## the height of the ground in the frame, for the dirt at a wall's foot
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
	if FACED.has(key):
		face_box(key, xf, size, tint)
	else:
		_tool(key).box(xf, size, Vector3i.ZERO, _tinted(24, tint))
	if solid:
		var s := BoxShape3D.new()
		s.size = size
		_solid(s, xf)


## A box laid in metres for era_wall.gdshader: the picture runs along each
## face, timber's grain along its longest side, and every corner knows how
## high above the ground it is.
func face_box(key: String, xf: Transform3D, size: Vector3, tint := Color.WHITE) -> void:
	var long := size.max_axis_index()
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var uv := PackedVector2Array()
	var c := PackedColorArray()
	var idx := PackedInt32Array()
	for axis in 3:
		for s: float in [-1.0, 1.0]:
			var out := Vector3.ZERO
			out[axis] = s
			var up := Vector3.UP if axis != 1 else Vector3.BACK
			if key == "wood":
				up = Vector3.ZERO
				up[long if long != axis else (axis + 1) % 3] = 1.0
			var side := up.cross(out)
			var h := size * 0.5
			var p := v.size()
			for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				var at := (out + side * q.x + up * q.y) * h
				v.append(at)
				n.append(out)
				uv.append(Vector2(side.dot(at), -up.dot(at)))
				c.append(Color(tint, _high((xf * at).y)))
			idx.append_array([p, p + 2, p + 1, p, p + 3, p + 2])
	_add(key, v, n, uv, c, idx, xf)


func _add(key: String, v: PackedVector3Array, n: PackedVector3Array, uv: PackedVector2Array, c: PackedColorArray, idx: PackedInt32Array, xf := Transform3D.IDENTITY) -> void:
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_COLOR] = c
	arr[Mesh.ARRAY_INDEX] = idx
	_tool(key).add(arr, xf)


## Height above the ground of the frame, as the wall shader reads it.
func _high(y: float) -> float:
	return clampf((y - frame.origin.y - ground + 1.0) / 9.0, 0.0, 1.0)


## A thing of EraThings built into this mesh, so that a yard full of them is
## drawn in one go for each material.
func thing(kind: String, at: Vector3, yaw := 0.0, size := 1.0, tilt := 0.0) -> void:
	var one := EraThings.make(kind)
	var xf := frame * Transform3D(Basis.from_euler(Vector3(tilt, yaw, 0.0)).scaled(Vector3.ONE * size), at)
	for s in one.mesh.get_surface_count():
		_tool(EraThings.paint_of(one.mesh.surface_get_material(s))).add(one.mesh.surface_get_arrays(s), xf)
	one.free()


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
	var round_ := 0.0
	for p in profile:
		round_ = maxf(round_, p.x)
	var length := 0.0
	for j in rows:
		if j > 0:
			length += profile[j].distance_to(profile[j - 1])
		var before := profile[maxi(j - 1, 0)]
		var after := profile[mini(j + 1, rows - 1)]
		var along := (after - before).normalized()
		for i in sides + 1:
			var a := lerpf(a0, a1, float(i) / sides)
			var out := Vector3(cos(a), 0.0, sin(a))
			v.append(out * profile[j].x + Vector3.UP * profile[j].y)
			var nn := (out * along.y - Vector3.UP * along.x).normalized()
			n.append(-nn if inward else nn)
			uv.append(Vector2(a * round_, -length))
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
	var cols := _tinted(v.size(), tint)
	if FACED.has(key):
		for i in v.size():
			cols[i].a = _high((frame * (at + v[i])).y)
	arr[Mesh.ARRAY_COLOR] = cols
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


## A round wall with a gap for a door at angle `door` (radians), `wide` metres:
## smooth outside and in, solid all round.
func ring(key: String, at: Vector3, r: float, thick: float, high: float, door := INF, wide := 1.4, sides := 20, tint := Color.WHITE) -> void:
	var gap := wide * 0.5 / r
	var from := 0.0 if door == INF else door + gap
	var to := TAU if door == INF else door + TAU - gap
	var o := r + thick * 0.5
	var i := r - thick * 0.5
	var lip := 0.05
	turned(key, at, PackedVector2Array([Vector2(o + 0.10, -1.2), Vector2(o + 0.06, 0.0), Vector2(o, high * 0.6), Vector2(o - 0.02, high - lip), Vector2(o - lip, high)]), sides * 2, false, false, tint, from, to)
	turned(key, at, PackedVector2Array([Vector2(i, -1.2), Vector2(i, high)]), sides * 2, true, false, tint, from, to)
	turned(key, at, PackedVector2Array([Vector2(o - lip, high), Vector2(i, high + 0.001)]), sides * 2, false, false, tint, from, to)
	if door != INF:
		for s: float in [-1.0, 1.0]:
			var a := door + s * (gap + 0.02)
			box(key, at + Vector3(cos(a) * r, high * 0.5 - 0.6, sin(a) * r), Vector3(thick + 0.12, high + 1.2, 0.34), -a, false, tint)
		if high > 2.3:
			box(key, at + Vector3(cos(door) * r, high * 0.5 + 1.05, sin(door) * r), Vector3(thick * 0.96, high - 2.1, wide + 0.3), -door, true, tint)
	for k in sides:
		var a := TAU * (k + 0.5) / sides
		if door != INF and absf(angle_difference(a, door)) * r < wide * 0.5 + 0.1:
			continue
		var b := BoxShape3D.new()
		b.size = Vector3(thick, high + 1.2, TAU * r / sides + 0.12)
		_solid(b, frame * Transform3D(Basis(Vector3.UP, -a), at + Vector3(cos(a) * r, high * 0.5 - 0.6, sin(a) * r)))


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


## What era_wall.gdshader is told of each surface. The fort's masonry is
## grey-tan limestone, and the walls made here are of the same hill.
const FACED := {
	"stone": {"shade": Vector3(2.22, 2.10, 1.86), "grey": 0.86, "relief": 1.25},
	"plaster": {"shade": Vector3(1.50, 1.72, 2.25), "worn": 0.42, "relief": 0.8},
	"roof": {"shade": Vector3(0.98, 1.04, 1.16), "grey": 0.25, "relief": 0.8},
	"wood": {"timber": true, "shade": Vector3(1.0, 1.0, 1.0)},
	"floor": {"shade": Vector3(1.5, 1.45, 1.35), "grey": 0.5},
	# a town of about 1990: cement plastered smooth and painted
	"coat": {"of": "plaster", "shade": Vector3(2.5, 2.75, 3.15), "worn": 0.05, "grey": 0.75, "relief": 0.45},
	"cement_floor": {"of": "plaster", "shade": Vector3(1.35, 1.48, 1.72), "grey": 0.9, "relief": 0.6},
	"red_wall": {"of": "plaster", "shade": Vector3(1.62, 0.52, 0.42), "worn": 0.10, "grey": 0.75, "relief": 0.45},
}


static func surface(key: String) -> Material:
	if not FACED.has(key):
		return RojanSurfaces.material(key)
	if not _surfaces.has(key):
		var m := ShaderMaterial.new()
		m.shader = load("res://world/history/era_wall.gdshader")
		var spec: Array = RojanSurfaces.SURFACES[FACED[key].get("of", key)]
		for part: Array in [["albedo_tex", "diff"], ["normal_tex", "nor_gl"], ["arm_tex", "arm"]]:
			m.set_shader_parameter(part[0], load(RojanSurfaces.TEX % [spec[0], spec[0], part[1]]))
		m.set_shader_parameter("under_tex", load(RojanSurfaces.TEX % ["stacked_stone_wall", "stacked_stone_wall", "diff"]))
		m.set_shader_parameter("under_shade", (FACED.stone as Dictionary).shade * 0.85)
		m.set_shader_parameter("wear_tex", load(RojanSurfaces.WEAR))
		m.set_shader_parameter("metres", float(spec[1]))
		for p: String in FACED[key]:
			if p != "of":
				m.set_shader_parameter(p, FACED[key][p])
		_surfaces[key] = m
	return _surfaces[key]


## Far walls keep the masonry of the near ones: their light meshes have no
## picture of their own, and plain colour looked like plaster from the yard.
static func _far_stone() -> StandardMaterial3D:
	if not _surfaces.has("far"):
		var m := RojanSurfaces.material("stone").duplicate() as StandardMaterial3D
		m.vertex_color_use_as_albedo = false
		m.albedo_color = Color(1.16, 1.40, 1.66)
		m.uv1_scale *= 0.55
		m.normal_enabled = false
		_surfaces["far"] = m
	return _surfaces["far"]


## Snow on all that faces up, or none.
static func set_snow(lying: bool) -> void:
	for key: String in FACED:
		(surface(key) as ShaderMaterial).set_shader_parameter("snow", 1.0 if lying else 0.0)
	EraThings.set_snow(0.95 if lying else 0.0)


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
