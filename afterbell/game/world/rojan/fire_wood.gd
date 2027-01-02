class_name FireWood
extends RefCounted
## What a wood fire burns: round logs leaning on each other with their bark
## on, pale where they were cut and black where they burn, on a bed of ash
## with live embers. One mesh of two surfaces, the same for every fire.

const BARK := "res://assets/rojan/textures/jolcham_oak_bark_01/jolcham_oak_bark_01_%s_1k.jpg"
const SIDES := 10
const RINGS := 7

static var _bark: StandardMaterial3D
static var _ember: ShaderMaterial


static func mesh() -> ArrayMesh:
	var r := RandomNumberGenerator.new()
	r.seed = 77
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_ash(st, r)
	for i in 5:
		var a := TAU * i / 5.0 + r.randf_range(-0.22, 0.22)
		var foot := Vector3(cos(a), 0.0, sin(a)) * r.randf_range(0.36, 0.46) + Vector3.UP * 0.045
		var top := Vector3(cos(a + 2.8), 0.0, sin(a + 2.8)) * 0.09 + Vector3.UP * r.randf_range(0.24, 0.34)
		_log(st, r, foot, top, r.randf_range(0.038, 0.054))
	for i in 3:
		var a := TAU * i / 3.0 + 0.5
		var mid := Vector3(cos(a), 0.0, sin(a)) * 0.15 + Vector3.UP * 0.05
		var along := Vector3(-sin(a), 0.05, cos(a)) * r.randf_range(0.2, 0.27)
		_log(st, r, mid - along, mid + along, r.randf_range(0.042, 0.058))
	st.generate_normals()
	st.generate_tangents()
	var m := st.commit()
	m.surface_set_material(0, bark())
	var em := SurfaceTool.new()
	em.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 60:
		var a := r.randf() * TAU
		var d := sqrt(r.randf()) * 0.26
		_coal(em, r, Vector3(cos(a) * d, r.randf_range(0.02, 0.075) * (1.2 - d * 2.0), sin(a) * d), r.randf_range(0.012, 0.03), clampf(1.25 - d * 4.0 + r.randf_range(-0.3, 0.3), 0.0, 1.0))
	em.generate_normals()
	em.commit(m)
	if _ember == null:
		_ember = ShaderMaterial.new()
		_ember.shader = preload("res://world/rojan/fire_embers.gdshader")
	m.surface_set_material(1, _ember)
	return m


static func bark() -> StandardMaterial3D:
	if _bark == null:
		_bark = StandardMaterial3D.new()
		_bark.albedo_texture = load(BARK % "diff")
		_bark.normal_enabled = true
		_bark.normal_texture = load(BARK % "nor_gl")
		_bark.vertex_color_use_as_albedo = true
		_bark.roughness = 0.95
		_bark.metallic_specular = 0.25
	return _bark


static func _log(st: SurfaceTool, r: RandomNumberGenerator, from: Vector3, to: Vector3, thick: float) -> void:
	var along := (to - from).normalized()
	var x := along.cross(Vector3(0.3, 1.0, 0.2)).normalized()
	var y := along.cross(x)
	var own := r.randf() * TAU
	var long := from.distance_to(to)
	var ring := func(k: float) -> Array[Vector3]:
		var out: Array[Vector3] = []
		var c := from.lerp(to, k) + (x * sin(k * 3.0 + own) + y * sin(k * 4.0 + own * 2.0)) * 0.008
		for i in SIDES + 1:
			var a := TAU * i / SIDES
			out.append(c + (x * cos(a) + y * sin(a)) * thick * (1.0 - 0.2 * k + 0.10 * sin(a * 2.0 + own + k * 2.0) + 0.05 * sin(a * 3.0 + k * 9.0)))
		return out
	for n in RINGS:
		var k0 := float(n) / RINGS
		var k1 := float(n + 1) / RINGS
		var p: Array[Vector3] = ring.call(k0)
		var q: Array[Vector3] = ring.call(k1)
		for i in SIDES:
			var c: Array = [[p[i], i, k0], [q[i], i, k1], [q[i + 1], i + 1, k1], [p[i + 1], i + 1, k0]]
			for j: int in [0, 1, 2, 0, 2, 3]:
				var at: Vector3 = c[j][0]
				st.set_smooth_group(0)
				st.set_color(_burnt(at, float(c[j][1]) + own))
				st.set_uv(Vector2(float(c[j][1]) / SIDES, float(c[j][2]) * long * 2.2 + own))
				st.add_vertex(at)
	for end: float in [0.0, 1.0]:
		var p: Array[Vector3] = ring.call(end)
		var c := (p[0] + p[SIDES / 2]) * 0.5
		for i in SIDES:
			for v: Vector3 in ([c, p[i], p[i + 1]] if end == 0.0 else [c, p[i + 1], p[i]]):
				st.set_smooth_group(1 + int(end))
				var pale := 1.7 if v == c else 1.35
				st.set_color(_burnt(v, own) * Color(pale * 1.25, pale, pale * 0.75) if end == 0.0 else Color(0.1, 0.09, 0.08))
				st.set_uv(Vector2(0.5, 0.5) + Vector2((v - c).dot(x), (v - c).dot(y)) * 1.5)
				st.add_vertex(v)


## Bark outside the fire, black in it, grey ash on what has burnt through.
static func _burnt(p: Vector3, n: float) -> Color:
	var d := Vector2(p.x, p.z).length() + 0.03 * sin(n * 2.0)
	var c := Color(0.07, 0.06, 0.058).lerp(Color(0.82, 0.74, 0.66), smoothstep(0.2, 0.36, d))
	return c.lerp(Color(0.5, 0.48, 0.46), 0.5 * smoothstep(0.1, 0.02, d))


static func _ash(st: SurfaceTool, r: RandomNumberGenerator) -> void:
	const N := 22
	var own := r.randf() * TAU
	for n in 3:
		for i in N:
			for j: int in [0, 1, 2, 0, 2, 3]:
				var c: Vector2i = [Vector2i(i, n), Vector2i(i + 1, n), Vector2i(i + 1, n + 1), Vector2i(i, n + 1)][j]
				var a := TAU * (c.x % N) / N
				var d := c.y / 3.0
				var far := d * (0.42 + 0.05 * sin(a * 3.0 + own) + 0.03 * sin(a * 7.0))
				st.set_smooth_group(5)
				st.set_color(Color(0.62, 0.6, 0.58).lerp(Color(0.26, 0.23, 0.2), smoothstep(0.3, 1.0, d)))
				st.set_uv(Vector2(cos(a), sin(a)) * far * 2.0)
				st.add_vertex(Vector3(cos(a) * far, 0.045 * (1.0 - d * d) - 0.012 * d, sin(a) * far))


static func _coal(st: SurfaceTool, r: RandomNumberGenerator, at: Vector3, size: float, hot: float) -> void:
	var b := Basis.from_euler(Vector3(r.randf() * TAU, r.randf() * TAU, 0.0)).scaled(Vector3(1.3, 0.8, 1.0) * size)
	var own := r.randf()
	for s: Vector3 in [Vector3(1, 1, 1), Vector3(-1, 1, 1), Vector3(1, 1, -1), Vector3(-1, 1, -1)]:
		var tri: Array[Vector3] = [Vector3(s.x, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, s.z)]
		if s.x * s.z < 0.0:
			tri.reverse()
		for v: Vector3 in tri:
			st.set_color(Color(hot, hot, hot))
			st.set_uv(Vector2(own, 0.0))
			st.add_vertex(at + b * v)
