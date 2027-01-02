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
	"sackcloth": [Color("6a5842"), 1.0, 0.0],
	"wicker": [Color("776548"), 0.95, 0.0],
	"clay": [Color("7d6450"), 0.9, 0.0],
	"dark_clay": [Color("4d4038"), 0.9, 0.0],
	"hide": [Color("5b4431"), 0.85, 0.0],
	"goatskin": [Color("3c3028"), 0.75, 0.0],
	"rope": [Color("9c8862"), 0.98, 0.0],
	"felt": [Color("8f8674"), 1.0, 0.0],
	"goathair": [Color("564b40"), 1.0, 0.0],
	"canvas": [Color("b09b74"), 1.0, 0.0],
	"red_cloth": [Color("5c2b25"), 1.0, 0.0],
	"blue_cloth": [Color("323d4d"), 1.0, 0.0],
	"green_cloth": [Color("3f5a3c"), 1.0, 0.0],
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
	"khaki": [Color("5d5a41"), 0.62, 0.1],
	"dope": [Color("8b8e8a"), 0.48, 0.30],
	"khaki_cloth": [Color("7d7452"), 1.0, 0.0],
	"yellow_cloth": [Color("a8863a"), 1.0, 0.0],
	"camel": [Color("8a6c48"), 0.95, 0.0],
	# about 1990: cement, painted sheet iron, window glass, plastic sheeting
	"cement": [Color("8b8982"), 0.93, 0.0],
	"blue_iron": [Color("3c5a68"), 0.55, 0.25],
	"green_iron": [Color("42584a"), 0.55, 0.25],
	"brown_iron": [Color("5a4334"), 0.58, 0.25],
	"grey_iron": [Color("6d6f6e"), 0.50, 0.35],
	"red_coat": [Color("7c3b30"), 0.92, 0.0],
	"pale_wood": [Color("a39b88"), 0.75, 0.0],
	"white_paint": [Color("c9c4b4"), 0.42, 0.0],
	"pane": [Color("232a2e"), 0.10, 0.25],
	"blue_sheet": [Color("2f5878"), 0.45, 0.0],
	"olive": [Color("4b4d38"), 0.66, 0.15],
	"rust": [Color("3b2c25"), 0.95, 0.1],
	"log": [Color("6b5644"), 0.95, 0.0],
	"kilim": [Color(0.80, 0.78, 0.74), 0.97, 0.0],
	"rubber": [Color("1d1c1b"), 0.92, 0.0],
}

## More things, kept apart so that this file stays readable.
## What was painted or beaten has years of dust, runs and rubbed places.
const WORN := {"khaki": 0.75, "olive": 0.8, "white_paint": 0.6, "blue_sheet": 0.45, "blue_iron": 0.7, "green_iron": 0.7, "grey_iron": 0.5, "brown_iron": 0.4, "rubber": 0.35, "iron": 0.3}
const EASED := ["khaki", "olive", "white_paint", "blue_iron", "green_iron", "red_coat"]
const MORE := ["res://world/history/era_arms.gd", "res://world/history/era_gear.gd", "res://world/history/era_household.gd", "res://world/history/era_works.gd", "res://world/history/era_sixties.gd", "res://world/history/era_thirties.gd", "res://world/history/era_twelfth.gd", "res://world/history/era_herders.gd", "res://world/history/era_nineties.gd"]

static var _clean := {}               ## a surface -> the same, in a hand
static var _paint := {}
static var _made := {}

const ROJAN_TEX := "res://assets/rojan/textures/%s/%s_%s_1k.jpg"
const WEAVE := "res://assets/characters/people/T_Weave_Normal.png"
## What each group has besides its colour: [picture's scan or "", relief's scan
## ("weave" for cloth), how many of it to a metre, how deep, colour over a picture]
const LOOKS := {
	"timber": ["weathered_planks", "weathered_planks", 0.9, 1.0, Color(1.0, 0.94, 0.86)],
	"walnut": ["weathered_planks", "weathered_planks", 0.9, 1.0, Color(0.62, 0.48, 0.36)],
	"log": ["jolcham_oak_bark_01", "jolcham_oak_bark_01", 1.0, 1.0, Color(0.95, 0.86, 0.78)],      # by its UV, along the log
	"straw": ["withered_grass", "withered_grass", 0.9, 1.0, Color(0.72, 0.64, 0.45)],
	"clay": ["", "clay_plaster", 1.1, 0.8], "dark_clay": ["", "clay_plaster", 1.1, 0.8], "hide": ["", "clay_plaster", 1.1, 0.8], "bread": ["", "clay_plaster", 1.1, 0.8],
	"concrete": ["", "clay_plaster", 0.42, 0.55], "cement": ["", "clay_plaster", 0.5, 0.5], "red_coat": ["", "clay_plaster", 0.4, 0.6], "pale_stone": ["", "clay_plaster", 0.8, 0.8],
	"wicker": ["", "weave", 2.2, 1.0],
}
static var _snow := 0.0


static func paint(key: String) -> ShaderMaterial:
	if not _paint.has(key):
		var spec: Array = PAINT[key]
		var cloth := key.ends_with("cloth") or key in ["felt", "goathair", "canvas", "kilim"]
		var m := ShaderMaterial.new()
		m.shader = _shader(cloth)
		m.set_shader_parameter("rough", spec[1])
		m.set_shader_parameter("metal", spec[2])
		m.set_shader_parameter("snow", _snow * _lies(key))
		var look: Array = LOOKS.get(key, ["", "weave", 6.0, 1.0] if cloth or key == "goatskin" else [])
		m.set_shader_parameter("colour", look[4] if look.size() > 4 else spec[0])
		if not look.is_empty():
			if look[0] != "":
				m.set_shader_parameter("albedo_tex", load(ROJAN_TEX % [look[0], look[0], "diff"]))
				m.set_shader_parameter("pictured", true)
			m.set_shader_parameter("normal_tex", load(WEAVE) if look[1] == "weave" else load(ROJAN_TEX % [look[1], look[1], "nor_gl"]))
			m.set_shader_parameter("per_metre", look[2])
			m.set_shader_parameter("relief", look[3])
		m.set_shader_parameter("barked", key == "log")
		if key in WORN:
			m.set_shader_parameter("wear_tex", load("res://assets/rojan/textures/wall_wear/wall_wear.png"))
			m.set_shader_parameter("wear", WORN[key])
		if key == "kilim":
			# plain stripes and lozenges in the rugs' own dyes, no region's pattern
			var img := RojanSurfaces.carpet_image(RojanSurfaces.CARPETS["carpet"])
			img.generate_mipmaps()
			m.set_shader_parameter("albedo_tex", ImageTexture.create_from_image(img))
			m.set_shader_parameter("pictured", true)
			m.set_shader_parameter("woven", true)
		_paint[key] = m
	return _paint[key]


## Cloth is seen from both sides.
static func _shader(both: bool) -> Shader:
	var plain: Shader = load("res://world/history/era_thing.gdshader")
	if not both:
		return plain
	if not _paint.has("_cloth"):
		var s := Shader.new()
		s.code = plain.code.replace("shader_type spatial;", "shader_type spatial;\nrender_mode cull_disabled;")
		_paint["_cloth"] = s
	return _paint["_cloth"]


## Snow lies on everything out of doors, or is gone.
static func set_snow(much: float) -> void:
	_snow = much
	for key: String in _paint:
		if _paint[key] is ShaderMaterial:
			(_paint[key] as ShaderMaterial).set_shader_parameter("snow", much * _lies(key))


## Rugs, bedding and clothes are brushed off; nothing lies on a fire.
static func _lies(key: String) -> float:
	if key in ["ember", "fire"]:
		return 0.0
	return 0.22 if key.ends_with("_cloth") or key == "felt" else 1.0


## What is in a hand is shaken clean: no snow lies on it.
static func shake_clean(thing: MeshInstance3D) -> void:
	for s in thing.mesh.get_surface_count():
		var m := thing.mesh.surface_get_material(s) as ShaderMaterial
		if m == null:
			continue
		if not _clean.has(m):
			_clean[m] = m.duplicate()
			(_clean[m] as ShaderMaterial).set_shader_parameter("snow", 0.0)
		thing.set_surface_override_material(s, _clean[m])


## One thing, standing (or lying) at its node's origin. Meshes are made once.
static func make(kind: String, seen := 60.0) -> MeshInstance3D:
	if not _made.has(kind):
		var t: Turner = Turner.new()
		for more: String in MORE:
			if not t.has_method("_" + kind):
				t = (load(more) as GDScript).new()
		t.call("_" + kind)
		_made[kind] = t.mesh()
	var mi := MeshInstance3D.new()
	mi.name = kind.to_pascal_case()
	mi.mesh = _made[kind]
	mi.visibility_range_end = seen
	return mi


static func kinds() -> Array[String]:
	var out: Array[String] = []
	for from: GDScript in [Turner] + MORE.map(func(p: String) -> GDScript: return load(p)):
		for m: Dictionary in from.get_script_method_list():
			var n := String(m.name).trim_prefix("_")
			# whoever asks for something first is a part of a thing and none itself
			if String(m.name).begins_with("_") and (m.args as Array).is_empty() and not n in ["init"] and not out.has(n):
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
		var least := minf(size.x, minf(size.y, size.z))
		if key in EASED and least >= 0.05:
			_g(key).add(EraShapes.eased(size, minf(0.045, least * 0.3), shade), Transform3D(Basis.from_euler(turn), at))
			return
		_g(key).box(Transform3D(Basis.from_euler(turn), at), size, Vector3i.ZERO, EraMason._tinted(24, Color(shade, shade, shade)))

	## A round bar from a to b.
	func bar(key: String, a: Vector3, b: Vector3, ra: float, rb := -1.0, sides := 10, shade := 1.0) -> void:
		var cm := CylinderMesh.new()
		var thick := maxf(ra, rb)
		# a stick may have six sides; a log, a drum or a wheel shows its corners
		var full := 6 if thick < 0.025 else (10 if thick < 0.07 else (16 if thick < 0.2 else 24))
		if thick >= 0.07:
			sides = maxi(sides, full)
		cm.radial_segments = mini(sides, int(Settings.phone_value(maxi(full, 14 if key == "hide" else 6), 64)))
		cm.rings = 0
		cm.bottom_radius = ra
		cm.top_radius = ra if rb < 0.0 else rb
		cm.height = a.distance_to(b)
		var arr := cm.get_mesh_arrays()
		arr[Mesh.ARRAY_COLOR] = EraMason._tinted((arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size(), Color(shade, shade, shade))
		if key == "log":      # the bark as large on a stump as on a trunk
			arr[Mesh.ARRAY_TEX_UV] = Transform2D.IDENTITY.scaled(Vector2(maxf(1.0, roundf(ra * 14.0)), 2.0 * a.distance_to(b) / 0.45)) * (arr[Mesh.ARRAY_TEX_UV] as PackedVector2Array)
		var up := (b - a).normalized()
		var side := up.cross(Vector3.RIGHT if absf(up.x) < 0.9 else Vector3.FORWARD).normalized()
		_g(key).add(arr, Transform3D(Basis(side, up, side.cross(up)), (a + b) * 0.5))

	func ball(key: String, at: Vector3, r: Vector3, shade := 1.0) -> void:
		var sm := SphereMesh.new()
		sm.radial_segments = int(Settings.phone_value(9, 14))
		sm.rings = int(Settings.phone_value(4, 8))
		sm.radius = 1.0
		sm.height = 2.0
		var arr := sm.get_mesh_arrays()
		arr[Mesh.ARRAY_COLOR] = EraMason._tinted((arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size(), Color(shade, shade, shade))
		_g(key).add(arr, Transform3D(Basis.from_scale(r), at))

	## Something stuffed or folded: a quilt, a cushion, a mattress. Full in the
	## middle, drawn in at the edges, quilted in rows if `rows` says so.
	func soft(key: String, at: Vector3, size: Vector3, turn := Vector3.ZERO, shade := 1.0, rows := 0) -> void:
		for side: float in [1.0, -1.0]:
			_g(key).add(EraShapes.stuffed(size, side, shade, rows, int(Settings.phone_value(10, 16))), Transform3D(Basis.from_euler(turn), at))

	## A ball pushed about: a full sack, a heap. Darker where it folds and
	## toward the ground. `sides`: fewer where many lie together.
	func lump(key: String, at: Vector3, r: Vector3, rough: float, number: int, shade := 1.0, sides := 22) -> void:
		var sm := SphereMesh.new()
		sm.radial_segments = int(Settings.phone_value(mini(12, sides), sides))
		sm.rings = int(Settings.phone_value(7, sides * 0.6))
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

	## A pot's outline, (radius, height), turned and smooth; open at the top,
	## dark inside. Thrown by hand: a little uneven, darker toward the foot.
	func pot(key: String, at: Vector3, outline: Array, sides := 18) -> void:
		var line := PackedVector2Array()
		for i in outline.size() - 1:
			var p0: Vector2 = outline[maxi(i - 1, 0)]
			var p3: Vector2 = outline[mini(i + 2, outline.size() - 1)]
			for k in 3:
				line.append((outline[i] as Vector2).cubic_interpolate(outline[i + 1], p0, p3, k / 3.0))
		line.append(outline[-1])
		var v := PackedVector3Array()
		var n := PackedVector3Array()
		var uv := PackedVector2Array()
		var c := PackedColorArray()
		var idx := PackedInt32Array()
		for j in line.size():
			var way := (line[mini(j + 1, line.size() - 1)] - line[maxi(j - 1, 0)]).normalized()
			for i in sides + 1:
				var a := TAU * i / sides
				var out := Vector3(cos(a), 0, sin(a))
				var wob := 1.0 + 0.012 * sin(a * 2.0 + j)
				v.append(at + out * line[j].x * wob + Vector3.UP * line[j].y)
				n.append((out * way.y - Vector3.UP * way.x).normalized())
				uv.append(Vector2(float(i) / sides, line[j].y))
				var k := (0.80 + 0.20 * smoothstep(0.0, 0.5, float(j) / line.size())) * (0.95 + 0.05 * sin(j * 1.9 + a * 2.0))
				c.append(Color(k, k, k))
		for j in line.size() - 1:
			for i in sides:
				var p := j * (sides + 1) + i
				var q := p + sides + 1
				idx.append_array([p, p + 1, q, p + 1, q + 1, q])
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = v
		arr[Mesh.ARRAY_NORMAL] = n
		arr[Mesh.ARRAY_TEX_UV] = uv
		arr[Mesh.ARRAY_COLOR] = c
		arr[Mesh.ARRAY_INDEX] = idx
		_g(key).add(arr, Transform3D.IDENTITY)
		var top: Vector2 = outline[-1]
		bar("dark", at + Vector3.UP * (top.y - 0.012), at + Vector3.UP * (top.y + 0.002), top.x * 0.82, -1.0, sides)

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
		soft("white_cloth", Vector3(0, 0.31, 0.0), Vector3(0.36, 0.11, 0.72))
		soft("white_cloth", Vector3(0, 0.385, -0.25), Vector3(0.26, 0.07, 0.17), Vector3(0.15, 0, 0))
		soft("red_cloth", Vector3(0, 0.385, 0.09), Vector3(0.40, 0.10, 0.50), Vector3.ZERO, 1.0, 4)

	func _millstone() -> void:
		bar("pale_stone", Vector3.ZERO, Vector3.UP * 0.10, 0.30, 0.30, 22, 0.85)
		bar("pale_stone", Vector3.UP * 0.105, Vector3.UP * 0.20, 0.28, 0.27, 22)
		bar("timber", Vector3(0.2, 0.2, 0), Vector3(0.2, 0.42, 0), 0.016)
		bar("dark", Vector3.UP * 0.19, Vector3.UP * 0.203, 0.04)

	func _grain_sack() -> void:
		lump("canvas", Vector3(0, 0.26, 0), Vector3(0.24, 0.29, 0.20), 0.13, 3, 0.58)
		bar("canvas", Vector3(0, 0.50, 0), Vector3(0, 0.62, 0), 0.06, 0.09, 9, 0.55)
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

	func _quilts() -> void:
		var cols: Array[String] = ["felt", "red_cloth", "white_cloth", "blue_cloth", "ochre_cloth", "red_cloth"]
		for i in cols.size():
			soft(cols[i], Vector3(0.02 * sin(i * 2.1), 0.07 + i * 0.105, 0.015 * cos(i * 3.7)), Vector3(1.05 - 0.03 * (i % 3), 0.125, 0.68 - 0.02 * (i % 2)), Vector3(0, 0.03 * sin(i * 1.7), 0), 0.95, 6 if i > 0 else 0)
		soft("white_cloth", Vector3(0.18, 0.72, 0), Vector3(0.52, 0.15, 0.36), Vector3(0, 0.1, 0), 0.95)

	func _bundle() -> void:
		lump("felt", Vector3(0, 0.22, 0), Vector3(0.28, 0.23, 0.21), 0.16, 4, 0.62)
		bar("rope", Vector3(-0.27, 0.22, 0), Vector3(-0.27, 0.23, 0), 0.02)
		bar("felt", Vector3(0.02, 0.42, 0), Vector3(0.06, 0.52, 0), 0.05, 0.09, 8, 0.55)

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
