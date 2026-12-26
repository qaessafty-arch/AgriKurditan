class_name BoatShape
extends RefCounted
## A small wooden rowing boat, cut in code: planked sides on a curved keel,
## ribs, a rail, three seats and a pair of oars. No one place's boat is
## copied: it is the plain plank boat found on lakes everywhere. Bow at +Z.

const LONG := 4.4
const BEAM := 1.46
const STATIONS := 15
const STRAKES := 6
const SEAT_Z := -0.35          ## the rower's thwart
const SEAT_Y := 0.30
const LOCK := Vector3(0.74, 0.50, 0.22)   ## a rowlock, the left one
const OAR := 2.7
const OAR_IN := 0.78           ## of it, inboard

static var _hull: ArrayMesh
static var _oar: ArrayMesh
static var _wood: StandardMaterial3D


static func wood() -> StandardMaterial3D:
	if _wood == null:
		_wood = RojanSurfaces.material("wood").duplicate()
		_wood.uv1_triplanar = false
		_wood.uv1_world_triplanar = false
		_wood.uv1_scale = Vector3.ONE
		_wood.cull_mode = BaseMaterial3D.CULL_DISABLED
		_wood.albedo_color = Color(0.86, 0.84, 0.82)
	return _wood


## Half the width and the height of the rail and the keel at t (-1 stern, 1 bow).
static func _line(t: float) -> Vector3:
	var fore := maxf(t, 0.0)
	var aft := maxf(-t, 0.0)
	var half := BEAM * 0.5 * (1.0 - pow(fore, 2.6)) * (1.0 - 0.34 * pow(aft, 2.4))
	var rail := 0.44 + 0.20 * pow(fore, 2.0) + 0.09 * pow(aft, 2.0)
	var keel := -0.14 + 0.30 * pow(fore, 3.4) + 0.05 * pow(aft, 2.0)
	return Vector3(maxf(half, 0.015), rail, keel)


## A point of the side: u 0 at the keel, 1 at the rail.
static func _side(t: float, u: float, inner: float) -> Vector3:
	var l := _line(t)
	var out := sin(pow(u, 0.62) * PI * 0.5)
	return Vector3(maxf(0.0, l.x * out - inner), lerpf(l.z, l.y, pow(u, 1.55)) + inner * 0.7 * (1.0 - u), t * LONG * 0.5)


static func hull() -> ArrayMesh:
	if _hull:
		return _hull
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for shell in 2:
		var inner := 0.0 if shell == 0 else 0.028
		for s: float in [1.0, -1.0]:
			for i in STATIONS - 1:
				var t0 := lerpf(-1.0, 1.0, float(i) / (STATIONS - 1))
				var t1 := lerpf(-1.0, 1.0, float(i + 1) / (STATIONS - 1))
				for k in STRAKES:
					var u0 := float(k) / STRAKES
					var u1 := float(k + 1) / STRAKES
					# each plank laps a little over the one under it
					var lap := 0.012 if shell == 0 else 0.0
					var a := _side(t0, u0, inner) + Vector3(lap, 0, 0)
					var b := _side(t1, u0, inner) + Vector3(lap, 0, 0)
					var c := _side(t1, u1, inner)
					var d := _side(t0, u1, inner)
					var tone := Color.WHITE * (0.80 + 0.14 * fposmod(k * 0.37 + shell * 0.2, 1.0)) * (0.72 if shell == 1 and k < 2 else 1.0)
					_quad(st, [a, b, c, d], s, tone, k)
	# the flat stern
	for k in STRAKES:
		var a := _side(-1.0, float(k) / STRAKES, 0.0)
		var d := _side(-1.0, float(k + 1) / STRAKES, 0.0)
		_quad(st, [Vector3(-a.x, a.y, a.z), a, d, Vector3(-d.x, d.y, d.z)], 1.0, Color(0.8, 0.8, 0.8), k)
	# rail, ribs, seats, floor boards, stem
	for s: float in [1.0, -1.0]:
		for i in STATIONS - 1:
			var p := _side(lerpf(-1.0, 1.0, float(i) / (STATIONS - 1)), 1.0, 0.01)
			var q := _side(lerpf(-1.0, 1.0, float(i + 1) / (STATIONS - 1)), 1.0, 0.01)
			_beam(st, Vector3(p.x * s, p.y, p.z), Vector3(q.x * s, q.y, q.z), Vector2(0.05, 0.035), Color(0.7, 0.68, 0.66))
		for t: float in [-0.7, -0.42, -0.14, 0.14, 0.42, 0.68]:
			for k in 4:
				var p := _side(t, 0.12 + k * 0.22, 0.035)
				var q := _side(t, 0.12 + (k + 1) * 0.22, 0.035)
				_beam(st, Vector3(p.x * s, p.y, p.z), Vector3(q.x * s, q.y, q.z), Vector2(0.035, 0.03), Color(0.6, 0.58, 0.56))
		_beam(st, Vector3(LOCK.x * s, LOCK.y - 0.08, LOCK.z), Vector3(LOCK.x * s, LOCK.y + 0.05, LOCK.z), Vector2(0.05, 0.03), Color(0.32, 0.31, 0.3))
	for z: Array in [[SEAT_Z, 0.26], [1.05, 0.24], [-1.55, 0.34]]:
		var half := _line(float(z[0]) / (LONG * 0.5)).x - 0.06
		_beam(st, Vector3(-half, SEAT_Y - 0.02, z[0]), Vector3(half, SEAT_Y - 0.02, z[0]), Vector2(z[1], 0.035), Color(0.92, 0.9, 0.87))
	for x: float in [-0.24, 0.0, 0.24]:
		_beam(st, Vector3(x, -0.07, -1.5), Vector3(x * 0.8, -0.05, 1.25), Vector2(0.2, 0.02), Color(0.66, 0.64, 0.6))
	_beam(st, Vector3(0, 0.05, LONG * 0.485), Vector3(0, 0.70, LONG * 0.51), Vector2(0.06, 0.09), Color(0.62, 0.6, 0.58))
	st.generate_normals()
	st.generate_tangents()
	_hull = st.commit()
	_hull.surface_set_material(0, wood())
	return _hull


## An oar along +X from the rowlock at the origin, its handle at -X.
static func oar() -> ArrayMesh:
	if _oar:
		return _oar
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tone := Color(0.95, 0.9, 0.82)
	_beam(st, Vector3(-OAR_IN, 0, 0), Vector3(-OAR_IN + 0.18, 0, 0), Vector2(0.034, 0.034), tone * 0.8)
	_beam(st, Vector3(-OAR_IN + 0.18, 0, 0), Vector3(OAR - OAR_IN - 0.55, 0, 0), Vector2(0.046, 0.046), tone)
	_beam(st, Vector3(OAR - OAR_IN - 0.6, 0, 0), Vector3(OAR - OAR_IN, 0, 0), Vector2(0.018, 0.15), tone * 0.9)
	st.generate_normals()
	st.generate_tangents()
	_oar = st.commit()
	_oar.surface_set_material(0, wood())
	return _oar


static func _quad(st: SurfaceTool, p: Array, s: float, tone: Color, row: int) -> void:
	tone.a = 1.0
	var idx := [0, 1, 2, 0, 2, 3] if s > 0.0 else [0, 2, 1, 0, 3, 2]
	var v := row * 0.17
	var uv := [Vector2(v, p[0].z / 1.6), Vector2(v, p[1].z / 1.6), Vector2(v + 0.1, p[2].z / 1.6), Vector2(v + 0.1, p[3].z / 1.6)]
	for i: int in idx:
		var q: Vector3 = p[i]
		st.set_color(tone)
		st.set_uv(uv[i])
		st.set_smooth_group(-1)
		st.add_vertex(Vector3(q.x * s, q.y, q.z))


## A squared timber from a to b, `size` wide (level) and thick.
static func _beam(st: SurfaceTool, a: Vector3, b: Vector3, size: Vector2, tone: Color) -> void:
	tone.a = 1.0
	var d := (b - a).normalized()
	var u := d.cross(Vector3.UP if absf(d.y) < 0.9 else Vector3.BACK).normalized()
	var w := u.cross(d)
	var long := a.distance_to(b) / 1.6
	var ring := [u * size.x * 0.5 + w * size.y * 0.5, u * size.x * 0.5 - w * size.y * 0.5, -u * size.x * 0.5 - w * size.y * 0.5, -u * size.x * 0.5 + w * size.y * 0.5]
	st.set_smooth_group(-1)
	for i in 4:
		var p: Vector3 = ring[i]
		var q: Vector3 = ring[(i + 1) % 4]
		for c: Array in [[a + p, Vector2(0.0, 0.0)], [b + q, Vector2(0.1, long)], [b + p, Vector2(0.0, long)], [a + p, Vector2(0.0, 0.0)], [a + q, Vector2(0.1, 0.0)], [b + q, Vector2(0.1, long)]]:
			st.set_color(tone)
			st.set_uv((c[1] as Vector2) + Vector2(0.3, 0.0))
			st.add_vertex(c[0])
	for e: Array in [[a, 1.0], [b, -1.0]]:
		var at: Vector3 = e[0]
		for t: Array in ([[0, 1, 2], [0, 2, 3]] if e[1] > 0.0 else [[0, 2, 1], [0, 3, 2]]):
			for i: int in t:
				st.set_color(tone * Color(0.8, 0.8, 0.8))
				st.set_uv(Vector2(0.3, 0.0))
				st.add_vertex(at + ring[i])
