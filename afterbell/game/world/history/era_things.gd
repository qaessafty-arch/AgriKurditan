class_name EraThings
extends RefCounted
## Things of the older chapters that no scan in the project shows: weapons and
## armour of about 1600, a siege gun, water skins and jars, bread ovens, looms,
## a cradle, wicker screens, tents. Built in code from simple shapes in plain
## worn materials. What each is copied from, and what waits for someone who
## knows better, is in docs/HISTORY.md.

const PAINT := {
	"iron": [Color("4b4a48"), 0.55, 0.7],
	"steel": [Color("8d8b86"), 0.38, 0.85],
	"bronze": [Color("6f5836"), 0.45, 0.75],
	"brass": [Color("7d6438"), 0.4, 0.8],
	"walnut": [Color("4a3222"), 0.7, 0.0],
	"timber": [Color("6e5a44"), 0.92, 0.0],
	"wicker": [Color("776548"), 0.95, 0.0],
	"clay": [Color("7d6450"), 0.9, 0.0],
	"dark_clay": [Color("4d4038"), 0.9, 0.0],
	"hide": [Color("5b4431"), 0.85, 0.0],
	"goatskin": [Color("3c3028"), 0.75, 0.0],
	"rope": [Color("9c8862"), 0.98, 0.0],
	"felt": [Color("8f8674"), 1.0, 0.0],
	"goathair": [Color("35302b"), 1.0, 0.0],
	"canvas": [Color("b09b74"), 1.0, 0.0],
	"red_cloth": [Color("6b2f28"), 1.0, 0.0],
	"blue_cloth": [Color("323d4d"), 1.0, 0.0],
	"ochre_cloth": [Color("99763a"), 1.0, 0.0],
	"white_cloth": [Color("b9ad94"), 1.0, 0.0],
	"straw": [Color("9c8450"), 1.0, 0.0],
	"bread": [Color("b98c53"), 0.95, 0.0],
	"ice": [Color("c8d6de"), 0.25, 0.0],
	"snow": [Color("d9dee4"), 0.95, 0.0],
	"dark": [Color("141210"), 1.0, 0.0],
	"ember": [Color("5a2a18"), 1.0, 0.0],
	"parchment": [Color("cdbd97"), 0.95, 0.0],
	"concrete": [Color("8f8d86"), 0.9, 0.0],
	"pale_stone": [Color("8a8476"), 0.88, 0.0],
	"glass": [Color("55636a"), 0.12, 0.2],
}

## More things, kept apart so that this file stays readable.
const GEAR := "res://world/history/era_gear.gd"

static var _paint := {}
static var _made := {}


static func paint(key: String) -> StandardMaterial3D:
	if not _paint.has(key):
		var spec: Array = PAINT[key]
		var m := StandardMaterial3D.new()
		m.albedo_color = spec[0]
		m.roughness = spec[1]
		m.metallic = spec[2]
		m.metallic_specular = 0.35
		m.vertex_color_use_as_albedo = true
		if float(spec[2]) == 0.0 and key != "ice" and key != "glass":
			m.detail_enabled = false
			m.normal_enabled = key.ends_with("cloth") or key in ["felt", "goathair", "canvas", "goatskin", "wicker", "straw"]
			if m.normal_enabled:
				m.normal_texture = load("res://assets/characters/people/T_Weave_Normal.png")
				m.uv1_triplanar = true
				m.uv1_scale = Vector3.ONE * (2.2 if key == "wicker" else 6.0)
		if key == "straw":
			# cut stalks: the dry grass scan, lighter
			m.albedo_texture = load("res://assets/rojan/textures/withered_grass/withered_grass_diff_1k.jpg")
			m.normal_texture = load("res://assets/rojan/textures/withered_grass/withered_grass_nor_gl_1k.jpg")
			m.albedo_color = Color(1.0, 0.94, 0.72)
			m.uv1_scale = Vector3.ONE * 0.9
		if key in ["concrete", "pale_stone"]:
			m.normal_enabled = true
			m.normal_texture = load("res://assets/rojan/textures/clay_plaster/clay_plaster_nor_gl_1k.jpg")
			m.normal_scale = 0.55
			m.uv1_triplanar = true
			m.uv1_world_triplanar = true
			m.uv1_scale = Vector3.ONE * 0.42
		if key.ends_with("cloth") or key in ["canvas", "goathair", "felt"]:
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
		_paint[key] = m
	return _paint[key]


## One thing, standing (or lying) at its node's origin. Meshes are made once.
static func make(kind: String, seen := 60.0) -> MeshInstance3D:
	if not _made.has(kind):
		var t: Turner = Turner.new()
		if not t.has_method("_" + kind):
			t = (load(GEAR) as GDScript).new()
		t.call("_" + kind)
		_made[kind] = t.mesh()
	var mi := MeshInstance3D.new()
	mi.name = kind.to_pascal_case()
	mi.mesh = _made[kind]
	mi.visibility_range_end = seen
	return mi


static func kinds() -> Array[String]:
	var out: Array[String] = []
	for from: GDScript in [Turner, load(GEAR)]:
		for m: Dictionary in from.get_script_method_list():
			var n := String(m.name).trim_prefix("_")
			if String(m.name).begins_with("_") and not n in ["init", "g", "lay", "turned"] and not out.has(n):
				out.append(n)
	return out


## The key of a material made here.
static func paint_of(m: Material) -> String:
	return str(_paint.find_key(m))


## Shapes one thing.
class Turner:
	var tools := {}

	func _g(key: String) -> MeshGather:
		if not tools.has(key):
			tools[key] = MeshGather.new()
		return tools[key]

	func mesh() -> ArrayMesh:
		var out := ArrayMesh.new()
		for key: String in tools:
			(tools[key] as MeshGather).commit(out)
			out.surface_set_material(out.get_surface_count() - 1, EraThings.paint(key))
		return out

	func box(key: String, at: Vector3, size: Vector3, turn := Vector3.ZERO, shade := 1.0) -> void:
		_g(key).box(Transform3D(Basis.from_euler(turn), at), size, Vector3i.ZERO, EraMason._tinted(24, Color(shade, shade, shade)))

	## A round bar from a to b.
	func bar(key: String, a: Vector3, b: Vector3, ra: float, rb := -1.0, sides := 10, shade := 1.0) -> void:
		var cm := CylinderMesh.new()
		cm.radial_segments = sides
		cm.rings = 0
		cm.bottom_radius = ra
		cm.top_radius = ra if rb < 0.0 else rb
		cm.height = a.distance_to(b)
		var arr := cm.get_mesh_arrays()
		arr[Mesh.ARRAY_COLOR] = EraMason._tinted((arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size(), Color(shade, shade, shade))
		var up := (b - a).normalized()
		var side := up.cross(Vector3.RIGHT if absf(up.x) < 0.9 else Vector3.FORWARD).normalized()
		_g(key).add(arr, Transform3D(Basis(side, up, side.cross(up)), (a + b) * 0.5))

	func ball(key: String, at: Vector3, r: Vector3, shade := 1.0) -> void:
		var sm := SphereMesh.new()
		sm.radial_segments = 14
		sm.rings = 8
		sm.radius = 1.0
		sm.height = 2.0
		var arr := sm.get_mesh_arrays()
		arr[Mesh.ARRAY_COLOR] = EraMason._tinted((arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size(), Color(shade, shade, shade))
		_g(key).add(arr, Transform3D(Basis.from_scale(r), at))

	## A ball pushed about: a full sack, a heap. Darker where it folds and
	## toward the ground.
	func lump(key: String, at: Vector3, r: Vector3, rough: float, number: int, shade := 1.0) -> void:
		var sm := SphereMesh.new()
		sm.radial_segments = 22
		sm.rings = 13
		sm.radius = 1.0
		sm.height = 2.0
		var arr := sm.get_mesh_arrays()
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var n: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
		var cols := PackedColorArray()
		for i in v.size():
			var p := v[i]
			var fold := sin(p.x * 4.1 + number) * sin(p.y * 3.3 + number * 1.7) + 0.6 * sin(p.z * 7.7 + p.x * 5.0 + number * 2.3) + 0.35 * sin(p.y * 13.0 + p.x * 9.0 + number)
			v[i] = p * (1.0 + rough * fold * 0.5)
			n[i] = (n[i] + Vector3(cos(p.x * 5.0 + number), 0.0, cos(p.z * 7.7 + number)) * rough * 0.8).normalized()
			var k := shade * (0.88 + 0.16 * fold) * lerpf(0.62, 1.05, smoothstep(-1.0, 0.5, p.y))
			cols.append(Color(k, k, k))
		arr[Mesh.ARRAY_VERTEX] = v
		arr[Mesh.ARRAY_NORMAL] = n
		arr[Mesh.ARRAY_COLOR] = cols
		_g(key).add(arr, Transform3D(Basis.from_scale(r), at))

	## A pot's outline, (radius, height), turned; open at the top, dark inside.
	func pot(key: String, at: Vector3, outline: Array, sides := 18) -> void:
		for i in outline.size() - 1:
			var p: Vector2 = outline[i]
			var q: Vector2 = outline[i + 1]
			if absf(q.y - p.y) > 0.001:
				bar(key, at + Vector3.UP * p.y, at + Vector3.UP * q.y, p.x, q.x, sides, 0.9 + 0.1 * sin(i * 2.0))
		var top: Vector2 = outline[-1]
		bar("dark", at + Vector3.UP * (top.y - 0.012), at + Vector3.UP * (top.y + 0.002), top.x * 0.82, -1.0, sides)

	# --- weapons, about 1600 --------------------------------------------------

	## A matchlock with a long barrel and a slim stock, lying along z, muzzle at +z.
	func _matchlock() -> void:
		bar("iron", Vector3(0, 0.035, -0.32), Vector3(0, 0.035, 0.86), 0.015, 0.011, 8)
		box("walnut", Vector3(0, 0.012, 0.10), Vector3(0.036, 0.036, 1.0))
		box("walnut", Vector3(0, -0.012, -0.50), Vector3(0.036, 0.055, 0.34), Vector3(0.10, 0, 0))
		box("walnut", Vector3(0, -0.04, -0.68), Vector3(0.042, 0.10, 0.10), Vector3(0.10, 0, 0))
		box("iron", Vector3(0.024, 0.03, -0.30), Vector3(0.01, 0.035, 0.12))
		bar("iron", Vector3(0.028, 0.05, -0.34), Vector3(0.012, 0.085, -0.28), 0.005)
		bar("iron", Vector3(0, -0.02, -0.38), Vector3(0, -0.05, -0.35), 0.004)
		for z: float in [0.0, 0.25, 0.5]:
			box("brass", Vector3(0, 0.022, z), Vector3(0.040, 0.05, 0.018))
		bar("rope", Vector3(0.03, 0.05, -0.34), Vector3(0.045, -0.10, -0.44), 0.005)

	## A curved sabre in its scabbard's shape, lying along z.
	func _spear() -> void:
		bar("timber", Vector3(0, -0.95, 0), Vector3(0, 1.15, 0), 0.016, 0.013, 8)
		bar("steel", Vector3(0, 1.13, 0), Vector3(0, 1.24, 0), 0.018, 0.022, 8)
		bar("steel", Vector3(0, 1.24, 0), Vector3(0, 1.48, 0), 0.026, 0.002, 4)

	func _sabre() -> void:
		var last := Vector3(0, 0, 0.0)
		for i in range(1, 9):
			var t := i / 8.0
			var p := Vector3(0, -0.13 * t * t, 0.80 * t)
			box("steel", (last + p) * 0.5, Vector3(0.006, 0.034 * (1.0 - 0.6 * t * t), p.distance_to(last) + 0.01), Vector3(atan2(last.y - p.y, p.z - last.z), 0, 0))
			last = p
		box("brass", Vector3(0, 0, -0.01), Vector3(0.016, 0.12, 0.018))
		bar("hide", Vector3(0, 0.0, -0.02), Vector3(0, -0.02, -0.13), 0.013)
		ball("brass", Vector3(0, -0.03, -0.14), Vector3(0.018, 0.022, 0.018))

	## A round shield of hide with five iron bosses, lying face up.
	func _shield() -> void:
		for i in 5:
			var r0 := 0.30 * (1.0 - i / 5.0)
			var r1 := 0.30 * (1.0 - (i + 1) / 5.0)
			bar("hide", Vector3(0, 0.012 + 0.018 * i, 0), Vector3(0, 0.030 + 0.018 * i, 0), r0, maxf(r1, 0.03), 24, 0.85 + 0.05 * i)
		ball("iron", Vector3(0, 0.10, 0), Vector3(0.05, 0.03, 0.05))
		for k in 4:
			var a := PI * 0.25 + k * PI * 0.5
			ball("iron", Vector3(cos(a) * 0.16, 0.06, sin(a) * 0.16), Vector3(0.025, 0.016, 0.025))

	## A short bow, unstrung line and all, standing.
	func _bow() -> void:
		var pts: Array[Vector3] = [Vector3(0.05, -0.60, 0), Vector3(-0.05, -0.50, 0), Vector3(-0.14, -0.24, 0), Vector3(-0.09, 0, 0), Vector3(-0.14, 0.24, 0), Vector3(-0.05, 0.50, 0), Vector3(0.05, 0.60, 0)]
		for i in 6:
			bar("walnut", pts[i] + Vector3.UP * 0.6, pts[i + 1] + Vector3.UP * 0.6, 0.012, 0.012, 8)
		bar("rope", pts[0] + Vector3.UP * 0.6, pts[6] + Vector3.UP * 0.6, 0.002, 0.002, 4)

	func _arrows() -> void:
		pot("hide", Vector3.ZERO, [Vector2(0.05, 0), Vector2(0.06, 0.3), Vector2(0.07, 0.55)], 10)
		for i in 9:
			var a := i * 2.4
			var p := Vector3(cos(a), 0, sin(a)) * 0.04
			bar("timber", p + Vector3.UP * 0.3, p * 1.4 + Vector3.UP * 0.80, 0.004, 0.004, 5)
			box("white_cloth", p * 1.38 + Vector3.UP * 0.75, Vector3(0.022, 0.09, 0.002), Vector3(0, a, 0))

	## A bronze siege gun on its bed of beams, muzzle toward +z.
	func _cannon() -> void:
		bar("bronze", Vector3(0, 0.95, -1.35), Vector3(0, 1.12, 1.55), 0.31, 0.215, 22)
		for q: Vector2 in [Vector2(-1.35, 0.35), Vector2(-0.55, 0.325), Vector2(0.35, 0.295), Vector2(1.46, 0.27)]:
			var y := 0.95 + 0.0586 * (q.x + 1.35)
			bar("bronze", Vector3(0, y, q.x), Vector3(0, y + 0.005, q.x + 0.09), q.y, q.y, 22, 0.85)
		ball("bronze", Vector3(0, 0.94, -1.46), Vector3(0.15, 0.15, 0.17))
		bar("dark", Vector3(0, 1.121, 1.552), Vector3(0, 1.122, 1.565), 0.125, 0.125, 18)
		bar("bronze", Vector3(-0.45, 1.0, -0.15), Vector3(0.45, 1.0, -0.15), 0.07, 0.07, 12)
		for s: float in [-1.0, 1.0]:
			box("timber", Vector3(s * 0.42, 0.62, -0.35), Vector3(0.17, 0.62, 2.5), Vector3(-0.05, 0, 0))
			box("timber", Vector3(s * 0.42, 0.16, -1.5), Vector3(0.2, 0.32, 0.9), Vector3(-0.18, 0, 0))
			for z: float in [0.45, -0.95]:
				bar("timber", Vector3(s * 0.55, 0.42, z), Vector3(s * 0.70, 0.42, z), 0.42, 0.42, 22, 0.82)
				bar("iron", Vector3(s * 0.545, 0.42, z), Vector3(s * 0.705, 0.42, z), 0.10, 0.10, 12)
				for k in 6:
					var a := TAU * k / 6.0
					box("iron", Vector3(s * 0.708, 0.42 + sin(a) * 0.25, z + cos(a) * 0.25), Vector3(0.012, 0.05, 0.24), Vector3(-a, 0, 0))
		for z: float in [0.45, -0.95]:
			bar("timber", Vector3(-0.6, 0.42, z), Vector3(0.6, 0.42, z), 0.075, 0.075, 10)
		box("timber", Vector3(0, 0.72, -1.2), Vector3(0.7, 0.14, 0.3))

	func _shot_pile() -> void:
		for l in 3:
			var n := 3 - l
			for i in n:
				for j in n:
					ball("iron", Vector3((i - (n - 1) * 0.5) * 0.235, 0.115 + l * 0.165, (j - (n - 1) * 0.5) * 0.235), Vector3.ONE * 0.117)

	func _powder_keg() -> void:
		pot("timber", Vector3.ZERO, [Vector2(0.17, 0.0), Vector2(0.21, 0.13), Vector2(0.22, 0.25), Vector2(0.21, 0.37), Vector2(0.17, 0.5)], 16)
		for y: float in [0.06, 0.18, 0.32, 0.44]:
			bar("iron", Vector3.UP * y, Vector3.UP * (y + 0.025), 0.222 - absf(y - 0.25) * 0.14, -1.0, 16)

	## A wicker screen the diggers work behind, two metres high.
	func _wicker_screen() -> void:
		for i in 7:
			bar("timber", Vector3(-1.05 + i * 0.35, 0, 0), Vector3(-1.05 + i * 0.35, 2.05, 0), 0.03, 0.022, 6)
		for j in 22:
			for i in 6:
				var s := 1.0 if (i + j) % 2 == 0 else -1.0
				box("wicker", Vector3(-0.875 + i * 0.35, 0.10 + j * 0.088, s * 0.028), Vector3(0.38, 0.075, 0.022), Vector3(0, s * 0.10, 0), 0.8 + 0.2 * float((i * 7 + j * 5) % 5) / 4.0)
		for s: float in [-0.8, 0.8]:
			bar("timber", Vector3(s, 1.5, 0), Vector3(s, 0, -1.1), 0.035, 0.035, 6)

	## An earth-filled wicker basket. Many stand together, so it is a light shape.
	func _gabion() -> void:
		for j in 4:
			var r := 0.47 if j % 2 == 0 else 0.45
			bar("wicker", Vector3(0, j * 0.28, 0), Vector3(0, (j + 1) * 0.28, 0), r, r + 0.01, 10, 0.78 + 0.22 * float(j % 2))
		for k in 5:
			var a := TAU * k / 5.0
			box("timber", Vector3(cos(a) * 0.47, 0.64, sin(a) * 0.47), Vector3(0.035, 1.28, 0.035))
		bar("hide", Vector3(0, 1.1, 0), Vector3(0, 1.2, 0), 0.44, 0.15, 9, 1.1)

	func _pick() -> void:
		bar("timber", Vector3.ZERO, Vector3(0, 0.95, 0), 0.018)
		box("iron", Vector3(0, 0.92, 0.12), Vector3(0.03, 0.035, 0.26), Vector3(0.18, 0, 0))
		box("iron", Vector3(0, 0.92, -0.12), Vector3(0.05, 0.02, 0.24), Vector3(-0.18, 0, 0))

	# --- water ------------------------------------------------------------------

	## A goat's skin sewn up and full of water, as carried on the back.
	func _water_skin() -> void:
		ball("goatskin", Vector3(0, 0.30, 0), Vector3(0.17, 0.30, 0.13))
		ball("goatskin", Vector3(0, 0.14, 0.01), Vector3(0.19, 0.16, 0.15), 0.9)
		bar("goatskin", Vector3(0, 0.55, 0), Vector3(0.02, 0.70, 0.02), 0.05, 0.028, 8)
		bar("rope", Vector3(0.014, 0.655, 0.014), Vector3(0.016, 0.68, 0.016), 0.042)
		for s: float in [-1.0, 1.0]:
			bar("goatskin", Vector3(s * 0.13, 0.10, 0.02), Vector3(s * 0.22, 0.0, 0.05), 0.035, 0.015, 7)
			bar("goatskin", Vector3(s * 0.12, 0.48, 0.02), Vector3(s * 0.20, 0.58, 0.04), 0.03, 0.013, 7)
		bar("rope", Vector3(-0.20, 0.57, 0.04), Vector3(-0.21, 0.05, 0.05), 0.009, 0.009, 6)

	## A tall storage jar.
	func _big_jar() -> void:
		pot("clay", Vector3.ZERO, [Vector2(0.17, 0.0), Vector2(0.31, 0.22), Vector2(0.38, 0.48), Vector2(0.37, 0.72), Vector2(0.26, 0.96), Vector2(0.17, 1.06), Vector2(0.21, 1.12)])
		for s: float in [-1.0, 1.0]:
			bar("clay", Vector3(s * 0.33, 0.86, 0), Vector3(s * 0.21, 1.06, 0), 0.025)

	func _water_jar() -> void:
		pot("clay", Vector3.ZERO, [Vector2(0.09, 0.0), Vector2(0.16, 0.10), Vector2(0.18, 0.22), Vector2(0.12, 0.34), Vector2(0.055, 0.40), Vector2(0.075, 0.47)], 14)
		bar("clay", Vector3(0.06, 0.44, 0), Vector3(0.17, 0.34, 0), 0.014)
		bar("clay", Vector3(0.17, 0.34, 0), Vector3(0.17, 0.24, 0), 0.014)

	func _basin() -> void:
		pot("dark_clay", Vector3.ZERO, [Vector2(0.15, 0.0), Vector2(0.27, 0.10), Vector2(0.31, 0.19)])

	func _copper_pot() -> void:
		pot("bronze", Vector3.ZERO, [Vector2(0.18, 0.0), Vector2(0.26, 0.08), Vector2(0.27, 0.20), Vector2(0.23, 0.30), Vector2(0.27, 0.33)])

	# --- the house and its work --------------------------------------------------

	## A bread oven sunk in a clay bench: the tenûr.
	func _oven() -> void:
		pot("clay", Vector3.ZERO, [Vector2(0.62, 0.0), Vector2(0.60, 0.30), Vector2(0.52, 0.52), Vector2(0.40, 0.66), Vector2(0.33, 0.70)], 22)
		box("clay", Vector3(0.95, 0.16, 0), Vector3(0.9, 0.32, 0.9), Vector3.ZERO, 0.9)
		bar("ember", Vector3(0, 0.25, 0), Vector3(0, 0.27, 0), 0.30)
		for i in 4:
			bar("bread", Vector3(0.95, 0.325 + i * 0.013, 0.02 * (i % 2)), Vector3(0.95, 0.336 + i * 0.013, 0.02 * (i % 2)), 0.24, 0.235, 18, 0.9 + 0.1 * (i % 2))

	## An upright loom with a rug half done.
	func _loom() -> void:
		for s: float in [-0.8, 0.8]:
			box("timber", Vector3(s, 0.9, 0), Vector3(0.09, 1.8, 0.09))
			box("timber", Vector3(s, 0.04, 0), Vector3(0.12, 0.08, 0.6))
		for y: float in [0.24, 1.66]:
			bar("timber", Vector3(-0.86, y, 0), Vector3(0.86, y, 0), 0.045)
		for i in 44:
			var x := -0.70 + i * 1.4 / 43.0
			box("white_cloth", Vector3(x, 0.95, 0.0), Vector3(0.004, 1.4, 0.004))
		var bands: Array[String] = ["red_cloth", "blue_cloth", "red_cloth", "ochre_cloth", "red_cloth", "white_cloth", "blue_cloth"]
		for i in bands.size():
			box(bands[i], Vector3(0, 0.33 + i * 0.075, 0.004), Vector3(1.42, 0.076, 0.012))
		for i in 7:
			box("ochre_cloth", Vector3(-0.6 + i * 0.2, 0.405, 0.011), Vector3(0.05, 0.05, 0.004), Vector3(0, 0, PI * 0.25))
		box("timber", Vector3(0.2, 0.86, 0.05), Vector3(0.5, 0.03, 0.05))

	## A wooden cradle hung to swing, with its cover.
	func _cradle() -> void:
		for z: float in [-0.42, 0.42]:
			for s: float in [-1.0, 1.0]:
				bar("timber", Vector3(s * 0.28, 0, z), Vector3(0, 0.82, z), 0.02)
			bar("timber", Vector3(-0.2, 0.26, z * 0.86), Vector3(0.2, 0.26, z * 0.86), 0.018)
		bar("timber", Vector3(0, 0.82, -0.5), Vector3(0, 0.82, 0.5), 0.022)
		box("timber", Vector3(0, 0.24, 0), Vector3(0.36, 0.03, 0.74))
		for s: float in [-1.0, 1.0]:
			box("timber", Vector3(s * 0.19, 0.32, 0), Vector3(0.025, 0.16, 0.74), Vector3(0, 0, -s * 0.2))
		ball("white_cloth", Vector3(0, 0.33, 0.02), Vector3(0.14, 0.09, 0.32))
		box("red_cloth", Vector3(0, 0.43, 0.05), Vector3(0.40, 0.015, 0.54))

	func _millstone() -> void:
		bar("pale_stone", Vector3.ZERO, Vector3.UP * 0.10, 0.30, 0.30, 22, 0.85)
		bar("pale_stone", Vector3.UP * 0.105, Vector3.UP * 0.20, 0.28, 0.27, 22)
		bar("timber", Vector3(0.2, 0.2, 0), Vector3(0.2, 0.42, 0), 0.016)
		bar("dark", Vector3.UP * 0.19, Vector3.UP * 0.203, 0.04)

	func _grain_sack() -> void:
		lump("canvas", Vector3(0, 0.26, 0), Vector3(0.24, 0.29, 0.20), 0.13, 3, 0.8)
		bar("canvas", Vector3(0, 0.50, 0), Vector3(0, 0.62, 0), 0.06, 0.09, 9)
		bar("rope", Vector3(0, 0.52, 0), Vector3(0, 0.545, 0), 0.066)

	func _hay() -> void:
		lump("straw", Vector3(0, 0.30, 0), Vector3(1.05, 0.95, 0.95), 0.16, 1)
		lump("straw", Vector3(0.35, 0.15, 0.55), Vector3(0.8, 0.42, 0.62), 0.2, 5, 0.95)
		lump("straw", Vector3(-0.6, 0.08, -0.3), Vector3(0.75, 0.28, 0.8), 0.22, 8, 0.9)

	func _straw_bundle() -> void:
		for i in 14:
			var a := i * 2.399
			var r := 0.13 * sqrt(i / 14.0)
			bar("straw", Vector3(cos(a) * r, 0, sin(a) * r), Vector3(cos(a) * r * 1.5, 0.75, sin(a) * r * 1.5), 0.03, 0.02, 5, 0.8 + 0.2 * (i % 3) / 2.0)
		bar("rope", Vector3(0, 0.33, 0), Vector3(0, 0.36, 0), 0.17)

	func _firewood() -> void:
		for l in 4:
			for i in 6 - l:
				var x := (i - (5 - l) * 0.5) * 0.15
				bar("walnut", Vector3(x, 0.07 + l * 0.125, -0.45), Vector3(x + 0.02, 0.07 + l * 0.125, 0.45), 0.07, 0.06, 7, 1.0 + 0.3 * float((i + l) % 3) / 2.0)

	func _quilts() -> void:
		var cols: Array[String] = ["red_cloth", "white_cloth", "blue_cloth", "ochre_cloth", "red_cloth"]
		for i in cols.size():
			ball(cols[i], Vector3(0, 0.10 + i * 0.13, 0), Vector3(0.52, 0.10, 0.33))

	func _bundle() -> void:
		ball("red_cloth", Vector3(0, 0.22, 0), Vector3(0.30, 0.22, 0.26))
		ball("red_cloth", Vector3(0.03, 0.45, 0), Vector3(0.07, 0.07, 0.07), 0.8)

	func _spindle() -> void:
		bar("timber", Vector3.ZERO, Vector3(0, 0.26, 0), 0.006, 0.004, 6)
		ball("white_cloth", Vector3(0, 0.12, 0), Vector3(0.035, 0.05, 0.035))
		bar("timber", Vector3(0, 0.05, 0), Vector3(0, 0.06, 0), 0.03)

	func _oil_lamp() -> void:
		ball("dark_clay", Vector3(0, 0.03, 0), Vector3(0.06, 0.032, 0.05))
		bar("dark_clay", Vector3(0.04, 0.035, 0), Vector3(0.10, 0.045, 0), 0.018, 0.012, 8)
		bar("ember", Vector3(0.10, 0.045, 0), Vector3(0.105, 0.06, 0), 0.004)

	func _hearth() -> void:
		for k in 9:
			var a := TAU * k / 9.0
			ball("pale_stone", Vector3(cos(a) * 0.42, 0.07, sin(a) * 0.42), Vector3(0.14, 0.11, 0.12), 0.7 + 0.2 * (k % 3) / 2.0)
		bar("ember", Vector3(0, 0.0, 0), Vector3(0, 0.03, 0), 0.34, 0.30, 14, 0.6)

	func _snow_pit() -> void:
		# an old heap, grey with dust, sunk and cut into on one side, straw all over it
		ball("snow", Vector3(-0.2, -0.25, -0.2), Vector3(2.5, 1.25, 2.3), 0.80)
		ball("snow", Vector3(0.5, -0.2, -0.6), Vector3(1.9, 1.35, 1.6), 0.74)
		for i in 11:
			box("snow", Vector3(-1.0 + (i % 4) * 0.62 + 0.1 * sin(i * 3.0), 0.16 + (i / 4) * 0.31, 1.75 - (i / 4) * 0.42), Vector3(0.58, 0.30, 0.44), Vector3(0.02 * sin(i), 0.10 * sin(i * 2.3), 0.02), 0.72 + 0.10 * absf(sin(i * 1.9)))
		for i in 90:
			var a := i * 2.4
			var r := 2.35 * sqrt(float(i) / 90.0)
			var up := maxf(0.02, 1.02 * sqrt(maxf(0.0, 1.0 - r * r / 5.6)) + 0.02)
			box("straw", Vector3(cos(a) * r - 0.2, up, sin(a) * r - 0.2), Vector3(0.62, 0.02, 0.07), Vector3(0.25 * sin(i * 1.3), i * 1.7, 0.22 * cos(i * 2.1)), 0.62 + 0.3 * absf(sin(i * 0.7)))

	func _snow_block() -> void:
		box("snow", Vector3(0, 0.15, 0), Vector3(0.5, 0.3, 0.38))
		box("snow", Vector3(0.02, 0.31, 0.01), Vector3(0.44, 0.04, 0.32), Vector3(0, 0.08, 0))

	func _seat() -> void:
		box("pale_stone", Vector3(0, 0.22, 0), Vector3(0.72, 0.44, 0.50), Vector3(0, 0.1, 0.02), 0.5)
		box("pale_stone", Vector3(0.05, 0.10, 0.05), Vector3(0.80, 0.22, 0.56), Vector3(0, -0.1, 0), 0.44)

	func _round_stone() -> void:
		ball("pale_stone", Vector3.ZERO, Vector3(0.42, 0.36, 0.39), 0.8)
		ball("pale_stone", Vector3(0.12, 0.08, 0.05), Vector3(0.30, 0.30, 0.30), 0.72)

	func _stone_heap() -> void:
		for i in 11:
			var a := i * 2.399
			var r := 0.42 * sqrt(i / 11.0)
			ball("pale_stone", Vector3(cos(a) * r, 0.14 + (0.20 if i < 4 else 0.0), sin(a) * r), Vector3(0.17, 0.14, 0.15), 0.75 + 0.25 * (i % 4) / 3.0)

	# --- tents and camp ----------------------------------------------------------

	## A round command tent: a drum of cloth under a low cone.
	func _pavilion() -> void:
		var n := 20
		for i in n:
			var a := TAU * (i + 0.5) / n
			if i in [4, 5]:
				continue
			var striped := i % 4 < 2
			box("red_cloth" if striped else "white_cloth", Vector3(cos(a) * 2.9, 0.95, sin(a) * 2.9), Vector3(0.03, 1.9, TAU * 2.9 / n + 0.03), Vector3(0, -a, 0))
		bar("white_cloth", Vector3(0, 1.88, 0), Vector3(0, 3.55, 0), 3.15, 0.08, n)
		bar("red_cloth", Vector3(0, 1.72, 0), Vector3(0, 1.90, 0), 3.17, 3.15, n)
		bar("timber", Vector3(0, 0, 0), Vector3(0, 3.9, 0), 0.05)
		ball("brass", Vector3(0, 3.95, 0), Vector3(0.09, 0.12, 0.09))
		for i in 8:
			var a := TAU * (i + 0.25) / 8.0
			bar("rope", Vector3(cos(a) * 3.1, 1.8, sin(a) * 3.1), Vector3(cos(a) * 4.5, 0, sin(a) * 4.5), 0.012, 0.012, 4)
