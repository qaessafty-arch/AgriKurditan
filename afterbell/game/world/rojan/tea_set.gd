class_name TeaSet
extends RefCounted
## Tea laid out on the rug: a round steel tray with a rolled rim, a belly
## teapot with its spout, handle and lid, and waisted glasses of tea on
## saucers, a cube of sugar by each. Turned and bent in code with smooth
## faces, one mesh shared by every house: steel, glaze (and the tea), and glass.

const STEEL := Color(0.62, 0.61, 0.58)
const DARK := Color(0.10, 0.09, 0.085)
const TEA := Color(0.36, 0.09, 0.02)
const CLEAR := Color(0.88, 0.92, 0.90, 0.05)
const CHINA := Color(0.80, 0.78, 0.72)
const SEEN := 22.0             ## metres; on a phone, SEEN_PHONE
const SEEN_PHONE := 10.0

static var _mesh: ArrayMesh


static func make(at: Vector3, turn: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = "Tea"
	mi.mesh = mesh()
	mi.position = at
	mi.rotation.y = turn
	mi.visibility_range_end = float(Settings.phone_value(SEEN_PHONE, SEEN))
	mi.layers = 1 | RojanHouse.LIGHT_LAYER
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


static func mesh() -> ArrayMesh:
	if _mesh:
		return _mesh
	var steel := SurfaceTool.new()
	var plain := SurfaceTool.new()
	var glass := SurfaceTool.new()
	for st: SurfaceTool in [steel, plain, glass]:
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# the tray: flat, a step, and a rim rolled outward
	_turn(steel, Vector3.ZERO, [[0.19, 0.0], [0.212, 0.008], [0.219, 0.021], [0.214, 0.024], [0.208, 0.021], [0.20, 0.010], [0.185, 0.004], [0.0, 0.004]], STEEL, 40)
	# the pot
	var pot := Vector3(-0.045, 0.004, -0.055)
	_turn(steel, pot, [[0.045, 0.0], [0.052, 0.004], [0.066, 0.026], [0.071, 0.048], [0.066, 0.072], [0.050, 0.094], [0.038, 0.104], [0.037, 0.112], [0.041, 0.115]], STEEL, 28)
	_turn(steel, pot + Vector3.UP * 0.113, [[0.041, 0.0], [0.036, 0.008], [0.020, 0.018], [0.006, 0.021], [0.0, 0.0215]], STEEL, 28)
	_turn(plain, pot + Vector3.UP * 0.133, [[0.004, 0.0], [0.010, 0.006], [0.011, 0.012], [0.006, 0.018], [0.0, 0.019]], DARK, 14)
	_tube(steel, [pot + Vector3(0.062, 0.040, 0), pot + Vector3(0.092, 0.052, 0), pot + Vector3(0.108, 0.082, 0), pot + Vector3(0.130, 0.106, 0)], [0.015, 0.011, 0.008, 0.006], STEEL)
	_tube(plain, [pot + Vector3(-0.055, 0.088, 0), pot + Vector3(-0.090, 0.098, 0), pot + Vector3(-0.108, 0.066, 0), pot + Vector3(-0.092, 0.034, 0), pot + Vector3(-0.066, 0.030, 0)], [0.005, 0.006, 0.006, 0.006, 0.005], DARK)
	for i in 3:
		var a := 0.15 + i * 1.02
		var p := Vector3(cos(a) * 0.125, 0.004, sin(a) * 0.125)
		_turn(plain, p, [[0.020, 0.0], [0.034, 0.003], [0.046, 0.010], [0.047, 0.0112], [0.0455, 0.0118], [0.043, 0.0105], [0.034, 0.0055], [0.0, 0.0045]], CHINA, 24)
		var g := p + Vector3.UP * 0.005
		# tea first, a hair inside the glass, then the glass round it
		_turn(plain, g, [[0.0, 0.004], [0.0185, 0.004], [0.0225, 0.015], [0.0215, 0.026], [0.0170, 0.038], [0.0190, 0.050], [0.0215, 0.058], [0.0, 0.058]], TEA, 20)
		_turn(glass, g, [[0.0195, 0.0], [0.0240, 0.014], [0.0230, 0.027], [0.0185, 0.039], [0.0205, 0.051], [0.0255, 0.070], [0.0260, 0.072]], CLEAR, 20)
		_cube(plain, p + Vector3(cos(a + 0.9) * 0.034, 0.0125, sin(a + 0.9) * 0.034), 0.0055, Color(0.93, 0.92, 0.89), a)
	_mesh = ArrayMesh.new()
	steel.commit(_mesh)
	plain.commit(_mesh)
	glass.commit(_mesh)
	_mesh.surface_set_material(0, _material(0.28, 0.9))
	_mesh.surface_set_material(1, _material(0.35, 0.0))
	var clear := _material(0.06, 0.0)
	clear.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	clear.metallic_specular = 0.7
	_mesh.surface_set_material(2, clear)
	return _mesh


static func _material(rough: float, metal: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = rough
	m.metallic = metal
	return m


## Turned on a wheel: `profile` is [radius, height] from the foot up the outside (and in
## again over the top); smooth.
static func _turn(st: SurfaceTool, at: Vector3, profile: Array, col: Color, sides: int) -> void:
	var nor: Array[Vector2] = []
	for k in profile.size():
		var a: Array = profile[maxi(k - 1, 0)]
		var b: Array = profile[mini(k + 1, profile.size() - 1)]
		var t := Vector2(float(b[0]) - float(a[0]), float(b[1]) - float(a[1])).normalized()
		nor.append(Vector2(t.y, -t.x))
	for k in profile.size() - 1:
		for i in sides:
			var q := [[k, i], [k + 1, i], [k + 1, i + 1], [k, i], [k + 1, i + 1], [k, i + 1]]
			for v: Array in q:
				var u := Vector3.RIGHT.rotated(Vector3.UP, TAU * float(v[1]) / sides)
				var pr: Array = profile[v[0]]
				st.set_color(col)
				st.set_normal((u * nor[v[0]].x + Vector3.UP * nor[v[0]].y).normalized())
				st.add_vertex(at + u * float(pr[0]) + Vector3.UP * float(pr[1]))


## A round tube through points, its radius given at each.
static func _tube(st: SurfaceTool, pts: Array, r: Array, col: Color) -> void:
	var rings: Array = []
	for i in pts.size() - 1:
		var p0: Vector3 = pts[maxi(i - 1, 0)]
		var p3: Vector3 = pts[mini(i + 2, pts.size() - 1)]
		for k in 5 if i < pts.size() - 2 else 6:
			var t := k / 5.0
			rings.append([(pts[i] as Vector3).cubic_interpolate(pts[i + 1], p0, p3, t), lerpf(r[i], r[i + 1], t)])
	const N := 10
	for i in rings.size() - 1:
		var along0 := ((rings[mini(i + 1, rings.size() - 1)][0] as Vector3) - (rings[maxi(i - 1, 0)][0] as Vector3)).normalized()
		var along1 := ((rings[mini(i + 2, rings.size() - 1)][0] as Vector3) - (rings[i][0] as Vector3)).normalized()
		for j in N:
			for v: Array in [[0, j], [1, j], [1, j + 1], [0, j], [1, j + 1], [0, j + 1]]:
				var al := along0 if v[0] == 0 else along1
				var x := Vector3.BACK            # the tubes bend in the xy plane
				var y := al.cross(x).normalized()
				var n := x * cos(TAU * v[1] / N) + y * sin(TAU * v[1] / N)
				var ring: Array = rings[i + v[0]]
				st.set_color(col)
				st.set_normal(n)
				st.add_vertex((ring[0] as Vector3) + n * float(ring[1]))


static func _cube(st: SurfaceTool, at: Vector3, half: float, col: Color, turn: float) -> void:
	var b := Basis(Vector3.UP, turn)
	for axis in 3:
		for side: float in [-1.0, 1.0]:
			var n := Vector3.ZERO
			n[axis] = side
			var u := Vector3.ZERO
			u[(axis + 1) % 3] = 1.0
			var w := n.cross(u)
			var q := [n - u - w, n + u - w, n + u + w, n - u + w]
			for i: int in [0, 2, 1, 0, 3, 2]:
				st.set_color(col)
				st.set_normal(b * n)
				st.add_vertex(at + b * (q[i] as Vector3) * half)
