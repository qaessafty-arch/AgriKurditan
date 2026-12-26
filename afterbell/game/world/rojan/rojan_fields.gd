class_name RojanFields
extends RefCounted
## The village's crops: small fields of wheat, greens and ploughed earth
## between its last houses and the open country, each with a dry-stone wall
## on the village side and a hedge on the others. The walls join the
## village's own batch (RojanVillage); each hedge is its field's, bushes near
## the player and light crowns further off; the crops are one mesh, a low canopy that reads as a field from across the valley, with real
## stalks near the player. Seeded, so every co-op player has the same fields.

const SIZE := Vector2(34.0, 21.0)
const COUNT := 5
const STALKS := 42.0           ## metres round the camera with real stalks
const CROPS := ["wheat", "greens", "wheat", "ploughed", "greens"]
## crop -> [canopy height, colour green, colour ripe]
const LOOK := {
	"wheat": [0.5, Color(0.27, 0.32, 0.12), Color(0.5, 0.44, 0.31)],
	"greens": [0.24, Color(0.2, 0.26, 0.11), Color(0.3, 0.31, 0.15)],
	"ploughed": [0.16, Color(0.32, 0.26, 0.19), Color(0.38, 0.31, 0.23)],
}
const SOIL := preload("res://assets/rojan/textures/brown_mud_dry/brown_mud_dry_diff_1k.jpg")
const CANOPY := """
shader_type spatial;
render_mode cull_back, diffuse_lambert, specular_disabled;
uniform float ripe = 0.0;
uniform float dormant = 0.0;
uniform float stalks = 0.0;   // how far real plants reach; 0 where there are none
uniform sampler2D soil : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
varying vec4 ripe_col;        // a: the crop's height
varying float bare;           // 1 where the soil shows between real plants
void vertex() {
	ripe_col = CUSTOM0;
	float away = distance((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz, CAMERA_POSITION_WORLD);
	bare = stalks > 0.0 ? 1.0 - smoothstep(stalks * 0.55, stalks * 0.95, away) : 0.0;
	// among the plants the sheet lies down and is the ground they stand in
	VERTEX.y -= max(0.0, ripe_col.a - 0.16) * bare;
	bare = max(bare, 1.0 - COLOR.a);
}
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
void fragment() {
	float far = smoothstep(25.0, 90.0, length(VERTEX));
	// rows, broken up; far off their mean, so nothing shimmers
	float row = 0.5 - 0.5 * cos(UV.y * 8.976 + (vnoise(UV * 1.4) - 0.5) * 2.2);
	float grain = vnoise(UV * vec2(5.0, 9.0)) * 0.6 + vnoise(UV * 23.0) * 0.4;
	float k = mix((0.62 + 0.38 * row) * (0.35 + 0.95 * grain), 0.62, far);
	k *= 0.75 + 0.5 * vnoise(UV / 4.5);   // thicker and thinner growth
	vec3 c = mix(COLOR.rgb, ripe_col.rgb, ripe);
	float lum = dot(c, vec3(0.3, 0.59, 0.11));
	vec3 crop = mix(c, vec3(lum) * vec3(0.95, 0.85, 0.72), dormant * 0.7) * k;
	// turned earth: a photographed soil, dark and damp in the furrows
	vec3 earth = texture(soil, UV * 0.42).rgb * mix(0.55, 1.05, mix(row, 0.55, far));
	earth = mix(vec3(dot(earth, vec3(0.3, 0.59, 0.11))), earth, 0.62) * vec3(0.66, 0.6, 0.57);
	earth *= 0.8 + 0.4 * vnoise(UV / 3.0);
	ALBEDO = mix(crop, earth, bare);
	// ridges and clods, lit as if they stood up; none far off
	float h = (row * 0.09 + vnoise(UV * 7.0) * 0.05 + vnoise(UV * 19.0) * 0.02) * (1.0 - far);
	vec3 px = dFdx(VERTEX);
	vec3 py = dFdy(VERTEX);
	vec3 r1 = cross(py, NORMAL);
	vec3 r2 = cross(NORMAL, px);
	float det = dot(px, r1);
	vec3 grad = sign(det) * (dFdx(h) * r1 + dFdy(h) * r2);
	NORMAL = normalize(abs(det) * NORMAL - grad);
	ROUGHNESS = 0.95;
}
"""

static var _canopy: ShaderMaterial
static var _stalks_mat := {}

var v: RojanVillage
var fields: Array = []         ## [centre, angle, crop]
var _hedges: Array = []        ## per field, its bushes (Array[Transform3D], from the field's centre)
var _rng := RandomNumberGenerator.new()


func _init(village: RojanVillage) -> void:
	v = village
	_rng.seed = hash([v.at, "fields"])


## Finds room for the fields on the side of `toward` and hedges and walls
## them (into the village's batches, before it is dressed).
func lay(toward: float, walls: RojanBuilder, solids: Array) -> void:
	for ring in 4:
		var r := v.edge + 44.0 + ring * 27.0
		for i in 12:
			if fields.size() >= COUNT:
				return
			var a := toward + (1.0 if i % 2 == 0 else -1.0) * ceilf(i * 0.5) * 0.17 + _rng.randf_range(-0.03, 0.03)
			var c := v.at + Vector2.from_angle(a) * r
			if _fits(c, a):
				_field(c, a, CROPS[fields.size() % CROPS.size()], walls, solids)


## A field's corners and middle, for the checks.
static func points(c: Vector2, a: float) -> Array:
	var out := Vector2.from_angle(a)
	var side := out.orthogonal()
	var pts := [c]
	for sx: float in [-0.5, 0.0, 0.5]:
		for sy: float in [-0.5, 0.5]:
			pts.append(c + side * SIZE.x * sx + out * SIZE.y * sy)
	return pts


func _fits(c: Vector2, a: float) -> bool:
	var t := v.s.terrain
	for f: Array in fields:
		if c.distance_to(f[0]) < 31.0:
			return false
	for q: Array in v.plots:
		if c.distance_to(q[0]) < float(q[1]) + 19.0:
			return false
	for p: Vector2 in points(c, a):
		if t.road_distance(p) < 7.0 or t.river_distance(p) < 24.0 or RojanTrails.distance(p) < 3.5 \
				or RojanForest.weight(p) > 0.15 or v.s._slope(p) > 0.16 or not v.s.is_free(p, 3.0):
			return false
	return RojanTrails.distance(c) > SIZE.y * 0.5 + 2.5 and v._off_posts(c, 20.0)


func _field(c: Vector2, a: float, crop: String, walls: RojanBuilder, solids: Array) -> void:
	fields.append([c, a, crop])
	var out := Vector2.from_angle(a)
	var side := out.orthogonal()
	var x := side * (SIZE.x * 0.5 + 1.2)
	var y := out * (SIZE.y * 0.5 + 1.2)
	# the wall, with a way in
	v._wall(c - x - y, c - side * 2.0 - y, walls, solids)
	v._wall(c + side * 2.0 - y, c + x - y, walls, solids)
	var hedge: Array[Transform3D] = []
	for e: Array in [[c - x - y, c - x + y], [c - x + y, c + x + y], [c + x + y, c + x - y]]:
		var from: Vector2 = e[0]
		var to: Vector2 = e[1]
		var n := int(from.distance_to(to) / 1.5)
		for i in n:
			if _rng.randf() < 0.82:
				var p := from.lerp(to, (i + 0.5) / n) + Vector2(_rng.randf_range(-0.3, 0.3), _rng.randf_range(-0.3, 0.3))
				var b := Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3.ONE * _rng.randf_range(0.55, 1.05))
				hedge.append(Transform3D(b, Vector3(p.x - c.x, _height(p) - 0.1, p.y - c.y)))
	_hedges.append(hedge)
	for k: float in [-0.33, 0.0, 0.33]:
		v.s.clear.append([c + side * SIZE.x * k, SIZE.y * 0.5])


## The crops of every field as one node.
func grow() -> Node3D:
	var node := Node3D.new()
	node.name = "Fields"
	node.position = Vector3(v.at.x, 0.0, v.at.y)
	node.set_meta("fields", fields)
	if fields.is_empty():
		return node
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_custom_format(0, SurfaceTool.CUSTOM_RGBA_FLOAT)
	for f: Array in fields:
		_canopy_of(st, f[0], f[1], f[2])
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.name = "Canopy"
	mi.mesh = st.commit()
	mi.material_override = canopy_material()
	canopy_material().set_shader_parameter("stalks", STALKS if Settings.quality_at_least("medium") else 0.0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 1100.0
	node.add_child(mi)
	for i in fields.size():
		_grow_hedge(node, fields[i][0], _hedges[i])
	if Settings.quality_at_least("medium"):
		for f: Array in fields:
			if f[2] != "ploughed":
				_stalks(node, f[0], f[1], f[2])
	return node


func _grow_hedge(node: Node3D, c: Vector2, hedge: Array[Transform3D]) -> void:
	var reach: float = Settings.quality_value(50.0, 80.0, 120.0, 170.0)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = RojanVillage.tree_mesh("bush")
	mm.instance_count = hedge.size()
	for i in hedge.size():
		mm.set_instance_transform(i, hedge[i])
	var near := MultiMeshInstance3D.new()
	near.name = "Hedge"
	RojanNearTrees.source(near, "bush", 0, hedge)
	near.multimesh = mm
	near.visibility_range_end = reach
	var far := RojanForest.far_batch({"bush": [hedge]}, 700.0)
	far.name = "HedgeFar"
	far.visibility_range_begin = reach
	for mi: MultiMeshInstance3D in [near, far]:
		mi.position = Vector3(c.x - v.at.x, 0.0, c.y - v.at.y)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.add_child(mi, true)


func _height(p: Vector2) -> float:
	return v.s.terrain.height(p.x, p.y)


## One field's canopy: a 2.4 m grid over the ground at the crop's height,
## its rim brought down to the soil.
func _canopy_of(st: SurfaceTool, c: Vector2, a: float, crop: String) -> void:
	var look: Array = LOOK[crop]
	var out := Vector2.from_angle(a)
	var side := out.orthogonal()
	var nx := int(SIZE.x / 2.4)
	var ny := int(SIZE.y / 2.4)
	var at := {}
	for i in range(-1, nx + 2):
		for j in range(-1, ny + 2):
			var rim := i < 0 or j < 0 or i > nx or j > ny
			var u := Vector2(clampi(i, 0, nx) * SIZE.x / nx, clampi(j, 0, ny) * SIZE.y / ny)
			var p := c + side * (u.x - SIZE.x * 0.5) + out * (u.y - SIZE.y * 0.5)
			var h := -0.15 if rim else float(look[0]) * _rng.randf_range(0.86, 1.1)
			at[Vector2i(i, j)] = [Vector3(p.x - v.at.x, _height(p) + h, p.y - v.at.y), u]
	var ripe := (look[2] as Color).srgb_to_linear()
	ripe.a = float(look[0])
	var green := (look[1] as Color).srgb_to_linear()
	green.a = 0.0 if crop == "ploughed" else 1.0
	for i in range(-1, nx + 1):
		for j in range(-1, ny + 1):
			var q := [at[Vector2i(i, j)], at[Vector2i(i + 1, j)], at[Vector2i(i + 1, j + 1)], at[Vector2i(i, j + 1)]]
			for k: int in [0, 1, 2, 0, 2, 3]:
				st.set_color(green)
				st.set_custom(0, ripe)
				st.set_uv(q[k][1])
				st.add_vertex(q[k][0])


## A wheat field's stalks in rows, in four pieces so those behind the
## camera or out of reach are not drawn.
func _stalks(node: Node3D, c: Vector2, a: float, crop: String) -> void:
	var out := Vector2.from_angle(a)
	var side := out.orthogonal()
	var gap: float = Settings.quality_value(1.0, 0.8, 0.62, 0.52) * (0.62 if crop == "wheat" else 1.0)
	for part in 2:
		for half in 2:
			var mid := c + side * SIZE.x * (part * 0.5 - 0.25) + out * SIZE.y * (half * 0.5 - 0.25)
			var xf: Array[Transform3D] = []
			var nx := int(SIZE.x * 0.5 / gap)
			for row in int(SIZE.y * 0.5 / 0.7):
				for i in nx:
					var p := mid + side * ((i + _rng.randf()) * gap - SIZE.x * 0.25) + out * ((row + 0.5) * 0.7 - SIZE.y * 0.25 + _rng.randf_range(-0.12, 0.12))
					var b := Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3.ONE * _rng.randf_range(0.85, 1.15))
					xf.append(Transform3D(b, Vector3(p.x - mid.x, _height(p), p.y - mid.y)))
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.use_custom_data = true
			mm.mesh = stalk_mesh(crop)
			mm.instance_count = xf.size()
			for i in xf.size():
				mm.set_instance_transform(i, xf[i])
				mm.set_instance_custom_data(i, Color(_rng.randf(), _rng.randf_range(0.0, 0.2) * (1.0 if crop == "wheat" else 0.0), _rng.randf(), 0))
			var mi := MultiMeshInstance3D.new()
			mi.name = "Stalks"
			mi.multimesh = mm
			mi.material_override = stalk_material(crop)
			mi.position = Vector3(mid.x - v.at.x, 0.0, mid.y - v.at.y)
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.visibility_range_end = STALKS + 12.0
			node.add_child(mi)


static var _stalk_meshes := {}


static func stalk_mesh(crop: String) -> ArrayMesh:
	if not _stalk_meshes.has(crop):
		_stalk_meshes[crop] = RojanGrass.tuft_mesh(3, int(Settings.phone_value(1, 2)), Vector2(0.72, 0.46)) if crop == "wheat" \
				else RojanGrass.clump_mesh(9, 5, 0.2, 0.38, 2.4)
	return _stalk_meshes[crop]


static func canopy_material() -> ShaderMaterial:
	if _canopy == null:
		_canopy = ShaderMaterial.new()
		_canopy.shader = Shader.new()
		_canopy.shader.code = CANOPY
		_canopy.set_shader_parameter("soil", SOIL)
	return _canopy


## The stalks wear the grass's shaders (wind, season, thinning by distance):
## wheat is the photographed seeding grass in the crop's colours.
static func stalk_material(crop: String) -> ShaderMaterial:
	if not _stalks_mat.has(crop) and crop == "wheat":
		var w := RojanGrass.tuft_material(STALKS)
		w.set_shader_parameter("crop", 3.0)
		w.set_shader_parameter("tall_share", 0.0)
		_stalks_mat[crop] = w
	if not _stalks_mat.has(crop):
		var m := ShaderMaterial.new()
		m.shader = Shader.new()
		m.shader.code = RojanGrass.SHADER
		m.set_shader_parameter("radius", STALKS)
		m.set_shader_parameter("flower_rate", 0.0)
		m.set_shader_parameter("base_color", Color(0.1, 0.17, 0.05))
		m.set_shader_parameter("tip_color", Color(0.24, 0.35, 0.12))
		m.set_shader_parameter("dry_color", Color(0.32, 0.36, 0.15))
		m.set_shader_parameter("far_color", Color(0.18, 0.25, 0.08))
		_stalks_mat[crop] = m
	return _stalks_mat[crop]


## The season on the crops: ripe with the dry summer, dull in winter.
static func set_season(dryness: float, dormant: float) -> void:
	canopy_material().set_shader_parameter("ripe", dryness)
	canopy_material().set_shader_parameter("dormant", dormant)
	for crop: String in ["wheat", "greens"]:
		stalk_material(crop).set_shader_parameter("season_dry", dryness)
		stalk_material(crop).set_shader_parameter("dormant", dormant)
