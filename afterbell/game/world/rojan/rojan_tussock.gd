class_name RojanTussock
extends RefCounted
## The look of Rojan's grass clumps and straw tufts (RojanScatter kinds
## "tussock" and "straw"): whole painted plants that stand out pale against
## the quiet ground, where RojanGrass is the turf between them. One material
## each, told the season with the rest of the land.

const SHADER := """
shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;
#include "res://shaders/bend.gdshaderinc"
uniform vec3 foot = vec3(0.034, 0.042, 0.015);
uniform vec3 tip = vec3(0.165, 0.176, 0.068);
uniform vec3 dry = vec3(0.285, 0.222, 0.118);
global uniform float snow_lying;
uniform float season_dry = 0.0;
uniform float dormant = 0.0;
varying flat float own;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
void vertex() {
	vec2 at = MODEL_MATRIX[3].xz;
	own = hash(floor(at * 3.0));
	float up = COLOR.r;
	float t = TIME * 1.4 + at.x * 0.13 + at.y * 0.1;
	float sway = (sin(t) * 0.6 + sin(t * 2.4 + own * 6.0) * 0.3) * up * up * 0.06;
	VERTEX.x += sway;
	VERTEX.z += sway * 0.6;
	VERTEX = pressed(VERTEX, MODEL_MATRIX, up);
	VERTEX.x += sin(TIME * 31.0 + own * 6.0) * jolt_of(at) * up * 0.10;
	// right by the camera it does not fill the picture
	VERTEX.y *= smoothstep(0.7, 2.0, distance(CAMERA_POSITION_WORLD, MODEL_MATRIX[3].xyz));
}
void fragment() {
	if (!FRONT_FACING) { NORMAL = -NORMAL; }
	vec3 c = mix(foot, tip * (0.82 + own * 0.36), smoothstep(0.0, 0.95, COLOR.r)) * (0.88 + COLOR.g * 0.24);
	vec3 straw = mix(foot * 1.6, dry, smoothstep(0.0, 0.8, COLOR.r)) * (0.8 + own * 0.3);
	c = mix(c, straw, clamp(season_dry * (0.55 + own * 0.6), 0.0, 1.0));
	ALBEDO = mix(c, vec3(dot(c, vec3(0.3, 0.59, 0.11))) * vec3(1.15, 0.98, 0.78), dormant * 0.8);
	ALBEDO = mix(ALBEDO, vec3(0.62, 0.66, 0.72), snow_lying * (0.45 + own * 0.35));
	ROUGHNESS = 0.95;
	BACKLIGHT = vec3(0.05, 0.05, 0.015) * COLOR.r;
}
"""

static var _shader: Shader
static var _mats := {}


static func material(kind: String) -> ShaderMaterial:
	if not _mats.has(kind):
		if _shader == null:
			_shader = Shader.new()
			_shader.code = SHADER
		var m := ShaderMaterial.new()
		m.shader = _shader
		if kind == "straw":
			# dead stalks: straw in every season
			m.set_shader_parameter("tip", Vector3(0.30, 0.225, 0.125))
			m.set_shader_parameter("foot", Vector3(0.10, 0.075, 0.035))
		_mats[kind] = m
	return _mats[kind]


static func set_season(dryness: float, dormant: float) -> void:
	for kind: String in ["tussock", "straw"]:
		material(kind).set_shader_parameter("season_dry", dryness)
		material(kind).set_shader_parameter("dormant", dormant if kind == "tussock" else 0.0)


## A tuft for a phone: every second blade, half the triangles.
static func sparse(m: ArrayMesh) -> ArrayMesh:
	return blades(m, 2, 1.0)


## The plant with every `one_in`th blade kept, each `wide` times as wide.
static func blades(m: ArrayMesh, one_in: int, wide: float) -> ArrayMesh:
	var arr := m.surface_get_arrays(0)
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	# a blade is what hangs together: corners at one place are one
	var at := {}
	var root := PackedInt32Array()
	root.resize(v.size())
	for i in v.size():
		var key := Vector3i((v[i] * 2000.0).round())
		root[i] = at.get_or_add(key, i)
	var find := func(i: int) -> int:
		while root[i] != i:
			i = root[i]
		return i
	for t in range(0, idx.size(), 3):
		var a: int = find.call(idx[t])
		for k in [1, 2]:
			root[find.call(idx[t + k])] = a
	var each := {}
	for t in range(0, idx.size(), 3):
		(each.get_or_add(find.call(idx[t]), []) as Array).append(t)
	var kept := PackedInt32Array()
	var n := 0
	for b: int in each:
		n += 1
		if (n - 1) % one_in != 0:
			continue
		for t: int in each[b]:
			for k in 3:
				kept.append(idx[t + k])
	if wide != 1.0:
		_narrow(v, idx, wide)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_INDEX] = kept
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return mesh


## Draws a blade's two edges together: each corner goes towards the one
## straight across from it, by the most level side of its triangles.
static func _narrow(v: PackedVector3Array, idx: PackedInt32Array, wide: float) -> void:
	var across := {}         # a place -> [how far from level, the place across]
	for t in range(0, idx.size(), 3):
		for k in 3:
			var a := v[idx[t + k]]
			var b := v[idx[t + (k + 1) % 3]]
			var off := absf(a.y - b.y) / maxf(a.distance_to(b), 0.0001)
			if off > 0.5:
				continue
			for pair: Array in [[a, b], [b, a]]:
				var key := Vector3i(((pair[0] as Vector3) * 2000.0).round())
				if not across.has(key) or off < float(across[key][0]):
					across[key] = [off, pair[1]]
	for i in v.size():
		var key := Vector3i((v[i] * 2000.0).round())
		if across.has(key):
			var mid := (v[i] + (across[key][1] as Vector3)) * 0.5
			v[i] = mid + (v[i] - mid) * wide
