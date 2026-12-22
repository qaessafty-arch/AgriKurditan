class_name RojanGrass
extends Node3D
## Dense grass close to the player (docs/ROJAN.md, Stage 5b): blades, not
## cards. Each clump is a handful of tapered blades built in code; clumps
## are drawn as one MultiMesh per 12 m cell, only within RADIUS of the
## focus, and shrink to nothing towards the edge so nothing pops. The
## blades lean in the wind in the shader. Meadows only: off the roads, the
## places' levelled ground, the river, the buildings and steep or high
## ground. Placement is seeded per cell, so the same ground grows the same
## grass every time.

const CELL := 12.0
const RADIUS := 30.0                ## metres of grass round the focus
const CLUMPS := 380                 ## clumps a cell tries to place
const BLADES := 14                  ## blades in a clump
const BUILD_PER_FRAME := 3
const MAX_SLOPE := 0.2              ## 1 - normal.y
const MAX_HEIGHT := 470.0
const SHADER := """
shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;
uniform vec3 base_color : source_color = vec3(0.19, 0.24, 0.08);
uniform vec3 tip_color : source_color = vec3(0.4, 0.45, 0.2);
uniform vec3 dry_color : source_color = vec3(0.58, 0.53, 0.3);
uniform float radius = 30.0;
// the season (S2)
uniform float season_dry = 0.0;
uniform float height_scale = 1.0;
uniform float bloom = 0.0;
uniform float dormant = 0.0;
// how many tips flower at full bloom, and the third flower colour
uniform float flower_rate = 0.18;
uniform vec3 flower_c : source_color = vec3(0.8, 0.2, 0.25);
varying float tint;
varying float dry;
void vertex() {
	float up = UV.y;   // 0 at the root, 1 at the tip
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float d = distance(world.xz, CAMERA_POSITION_WORLD.xz);
	float grow = 1.0 - smoothstep(radius * 0.35, radius, d);
	VERTEX.y *= grow * height_scale;
	float t = TIME * 1.6 + world.x * 0.21 + world.z * 0.17;
	float sway = (sin(t) * 0.6 + sin(t * 2.3 + 1.7) * 0.25) * up * up * 0.09;
	VERTEX.x += sway;
	VERTEX.z += sway * 0.6;
	// soft light: the blades are thin, so light them as the ground
	NORMAL = normalize(mix(NORMAL, vec3(0.0, 1.0, 0.0), 0.85));
	tint = INSTANCE_CUSTOM.r;
	dry = INSTANCE_CUSTOM.g;
}
void fragment() {
	vec3 c = mix(base_color, tip_color, smoothstep(0.0, 1.0, UV.y));
	c = mix(c, dry_color * mix(0.7, 1.0, UV.y), clamp(dry + season_dry, 0.0, 1.0));
	float lum = dot(c, vec3(0.3, 0.59, 0.11));
	c = mix(c, vec3(lum) * vec3(0.95, 0.85, 0.72), dormant * 0.75);
	// spring: a few blades flower at the tip, white, yellow or red
	float pick = fract(tint * 7.31);
	float fr = bloom * flower_rate;
	if (pick < fr && UV.y > 0.82) {
		c = pick < fr * 0.33 ? vec3(0.95, 0.92, 0.85) : (pick < fr * 0.66 ? vec3(0.95, 0.78, 0.2) : flower_c);
	}
	ALBEDO = c * (0.85 + tint * 0.3);
	ROUGHNESS = 0.9;
	BACKLIGHT = vec3(0.08, 0.09, 0.03);
}
"""

var terrain: RojanTerrain
var focus: Node3D
var keep_clear: Array = []          ## [Vector2 centre, radius]: buildings
var cells := {}                     ## Vector2i -> MultiMeshInstance3D
var _mesh: ArrayMesh
var _mat: ShaderMaterial
var _radius := RADIUS
var _density := 1.0
var _cell := CELL
var _clumps := CLUMPS
## the tall-grass meadow layer (RojanMeadow), kept in step with this one
var meadow: RojanGrass


func setup(t: RojanTerrain) -> RojanGrass:
	terrain = t
	RojanForest.plan(t)
	name = "Grass"
	if not Settings.quality_at_least("medium"):
		# the low preset, on any device
		_radius = 18.0
		_density = 0.4
	elif OS.has_feature("mobile"):
		# phones: fewer clumps over a shorter reach
		_radius = 22.0
		_density = 0.55
	_mesh = clump_mesh(BLADES, 7)
	_mat = ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = SHADER
	_mat.shader = sh
	_mat.set_shader_parameter("radius", _radius)
	meadow = RojanMeadow.new().setup_meadow(t)
	add_child(meadow)
	return self


## One clump: `blades` tapered blades, each two segments and a tip, leaning
## out from the middle. UV.y runs 0 at the root to 1 at the tip.
static func clump_mesh(blades: int, seed_value: int, h_lo := 0.2, h_hi := 0.55, w_mul := 1.0) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for b in blades:
		var ang := rng.randf() * TAU
		var root := Vector3(cos(ang), 0.0, sin(ang)) * rng.randf_range(0.0, 0.3)
		var h := rng.randf_range(h_lo, h_hi)
		var w := rng.randf_range(0.009, 0.016) * w_mul
		var face := rng.randf() * TAU
		var side := Vector3(cos(face), 0.0, sin(face))
		var lean := Vector3(cos(ang), 0.0, sin(ang)) * rng.randf_range(0.04, 0.16)
		var n := side.cross(Vector3.UP).normalized()
		var pts: Array[Vector3] = []
		var uvs: Array[float] = []
		for k in 3:
			var f := float(k) / 3.0
			var c := root + Vector3.UP * h * f + lean * f * f
			var half := w * (1.0 - f * 0.55)
			pts.append(c - side * half)
			pts.append(c + side * half)
			uvs.append(f)
			uvs.append(f)
		var tip := root + Vector3.UP * h + lean
		for k in 2:
			var i := k * 2
			_tri(st, pts[i], pts[i + 1], pts[i + 2], uvs[i], uvs[i + 1], uvs[i + 2], n)
			_tri(st, pts[i + 1], pts[i + 3], pts[i + 2], uvs[i + 1], uvs[i + 3], uvs[i + 2], n)
		_tri(st, pts[4], pts[5], tip, uvs[4], uvs[5], 1.0, n)
	return st.commit()


static func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, ua: float, ub: float, uc: float, n: Vector3) -> void:
	for v: Array in [[a, ua], [b, ub], [c, uc]]:
		st.set_normal(n)
		st.set_uv(Vector2(0.5, v[1]))
		st.add_vertex(v[0])


func _process(_delta: float) -> void:
	if meadow:
		meadow.focus = focus
		meadow.keep_clear = keep_clear
	if focus and is_instance_valid(focus):
		_refresh(focus.global_position, BUILD_PER_FRAME)


## Grows every cell round `at` now (start, teleports, screenshots, tests).
func build_all_now(at: Vector3) -> void:
	_refresh(at, 1 << 20)
	if meadow:
		meadow.keep_clear = keep_clear
		meadow.build_all_now(at)


## Whether a cell (its corner, its size) may hold any grass at all.
func _cell_wanted(_origin: Vector2) -> bool:
	return true


## Whether a clump may grow at p; `roll` is 0..1. Under the closed stand
## (RojanForest.weight) little grass grows: the canopy shades it out, so
## only one clump in five is kept in the deep wood, none thinned in the open.
func _spot_ok(p: Vector2, roll: float) -> bool:
	return roll >= RojanForest.weight(p) * 0.8


func _refresh(at: Vector3, budget: int) -> void:
	var c0 := Vector2i(floori(at.x / _cell), floori(at.z / _cell))
	var reach := int(ceil(_radius / _cell)) + 1
	var want := {}
	var todo: Array = []
	for dz in range(-reach, reach + 1):
		for dx in range(-reach, reach + 1):
			var c := c0 + Vector2i(dx, dz)
			var mid := (Vector2(c) + Vector2(0.5, 0.5)) * _cell
			if mid.distance_to(Vector2(at.x, at.z)) > _radius + _cell * 0.75:
				continue
			if not _cell_wanted(Vector2(c) * _cell):
				continue
			want[c] = true
			if not cells.has(c):
				todo.append([mid.distance_squared_to(Vector2(at.x, at.z)), c])
	for c: Vector2i in cells.keys():
		if not want.has(c):
			var mi: Node = cells[c]
			if is_instance_valid(mi):
				mi.queue_free()
			cells.erase(c)
	todo.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for i in mini(budget, todo.size()):
		_build(todo[i][1], sqrt(todo[i][0]))


## `away` is the cell's distance from the focus: far cells, which the
## shader shrinks anyway, get fewer clumps.
func _build(c: Vector2i, away := 0.0) -> void:
	var origin := Vector2(c) * _cell
	var mid := origin + Vector2.ONE * _cell * 0.5
	var mi := MultiMeshInstance3D.new()
	mi.name = "Grass_%d_%d" % [c.x, c.y]
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.material_override = _mat
	add_child(mi)
	cells[c] = mi
	# what the whole cell is near decides which checks each clump needs
	var half_diag := _cell * 0.75
	var near_road := terrain.road_distance(mid) < RojanTerrain.ROAD_HALF + 2.0 + half_diag
	var near_river := terrain.river_distance(mid) < 10.0 + half_diag
	var near_place := false
	# the villages' own fields are green from the medium preset up; a weak
	# phone keeps its triangles for the houses
	var fields := Settings.quality_at_least("medium")
	for id: String in RojanTerrain.PLACES:
		if mid.distance_to(RojanTerrain.PLACES[id].at) < float(RojanTerrain.PLACES[id].radius) + half_diag:
			near_place = true
	var clear_here: Array = []
	for k: Array in keep_clear:
		if mid.distance_to(k[0]) < float(k[1]) + half_diag:
			clear_here.append(k)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(c) ^ 0x6a55
	var xf: Array[Transform3D] = []
	var custom: Array[Color] = []
	var n := int(_clumps * _density * lerpf(1.0, 0.45, clampf((away - _cell) / _radius, 0.0, 1.0)))
	for i in n:
		var p := origin + Vector2(rng.randf(), rng.randf()) * _cell
		var yaw := rng.randf() * TAU
		var s := rng.randf_range(0.75, 1.3)
		var tint := rng.randf()
		if not _spot_ok(p, tint):
			continue
		if near_road and terrain.road_distance(p) < RojanTerrain.ROAD_HALF + 1.5:
			continue
		if near_river and terrain.river_distance(p) < 9.0:
			continue
		if near_place and (terrain.is_trodden(p) if fields else terrain.place_at(p) != ""):
			continue
		var blocked := false
		for k: Array in clear_here:
			if p.distance_to(k[0]) < float(k[1]):
				blocked = true
				break
		if blocked:
			continue
		var h := terrain.height(p.x, p.y)
		if h > MAX_HEIGHT:
			continue
		var slope := 1.0 - terrain.normal(p.x, p.y, 1.5).y
		if slope > MAX_SLOPE:
			continue
		var b := Basis(Vector3.UP, yaw).scaled(Vector3(s, s * rng.randf_range(0.8, 1.25), s))
		xf.append(Transform3D(b, Vector3(p.x - origin.x, h - 0.02, p.y - origin.y)))
		# drier on slopes and higher up
		var dry := clampf(slope * 3.0 + (h - 300.0) / 300.0, 0.0, 0.8) * rng.randf_range(0.6, 1.0)
		custom.append(Color(tint, dry, 0.0, 0.0))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = _mesh
	mm.instance_count = xf.size()
	for i in xf.size():
		mm.set_instance_transform(i, xf[i])
		mm.set_instance_custom_data(i, custom[i])
	mi.multimesh = mm
	mi.position = Vector3(origin.x, 0.0, origin.y)
	# the roots, kept on the CPU side for checks (a headless renderer keeps
	# no MultiMesh buffer to read back)
	var roots := PackedVector3Array()
	for t in xf:
		roots.append(mi.position + t.origin)
	mi.set_meta("roots", roots)


func clump_count() -> int:
	var t := 0
	for mi: MultiMeshInstance3D in cells.values():
		if is_instance_valid(mi) and mi.multimesh:
			t += mi.multimesh.instance_count
	return t


## The season's look on the blades (S2): how dry they are, how tall they
## stand and how many flower. Only shader values change; nothing is rebuilt.
func set_season(dryness: float, height: float, bloom: float, dormant := 0.0) -> void:
	if _mat == null:
		return
	_mat.set_shader_parameter("season_dry", dryness)
	_mat.set_shader_parameter("height_scale", height)
	_mat.set_shader_parameter("bloom", bloom)
	_mat.set_shader_parameter("dormant", dormant)
	if meadow:
		meadow.set_season(dryness, height, bloom, dormant)
