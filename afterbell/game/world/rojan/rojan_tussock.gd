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
#include "res://shaders/mountain_sun.gdshaderinc"
varying flat float v_sun;
uniform vec3 foot = vec3(0.034, 0.042, 0.015);
uniform vec3 tip = vec3(0.142, 0.148, 0.062);
uniform vec3 dry = vec3(0.285, 0.222, 0.118);
global uniform float snow_lying;
uniform float season_dry = 0.0;
uniform float dormant = 0.0;
varying flat float own;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
void vertex() {
	v_sun = sun_lit(MODEL_MATRIX[3].xz);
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
// as the ground is lit: the sun cut by the mountains' shadow
void light() {
	float nl = clamp(dot(NORMAL, LIGHT), 0.0, 1.0);
	DIFFUSE_LIGHT += (nl + (1.0 - nl) * BACKLIGHT) * ATTENUATION * (LIGHT_IS_DIRECTIONAL ? v_sun : 1.0) * LIGHT_COLOR / PI;
}
"""

static var _shader: Shader
static var _mats := {}
static var _grown := {}


static func material(kind: String) -> ShaderMaterial:
	if not _mats.has(kind):
		if _shader == null:
			_shader = Shader.new()
			_shader.code = SHADER
		var m := ShaderMaterial.new()
		m.shader = _shader
		if kind == "straw":
			# dead stalks: straw in every season
			m.set_shader_parameter("tip", Vector3(0.25, 0.195, 0.110))
			m.set_shader_parameter("foot", Vector3(0.10, 0.075, 0.035))
		_mats[kind] = m
	return _mats[kind]


static func set_season(dryness: float, dormant: float) -> void:
	for kind: String in ["tussock", "straw"]:
		material(kind).set_shader_parameter("season_dry", dryness)
		material(kind).set_shader_parameter("dormant", dormant if kind == "tussock" else 0.0)


## A tussock as bunch grass grows: fine blades out of one crown, the outer ones
## arching over, the inner ones upright, some bent. `straw`: fewer, stiffer
## stalks, most of them with a seed head. Its size is about that of the
## painted plant it stands in for. Corner colours: r how high up the blade,
## g the blade's own shade.
static func grown(kind: String, variant: int, few := false) -> ArrayMesh:
	var key := "%s %d %s" % [kind, variant, few]
	if _grown.has(key):
		return _grown[key]
	var straw := kind == "straw"
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([kind, variant, "grown"])
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := (18 if straw else 28) if few else (38 if straw else 58)
	for i in n:
		var share := (i + 0.5) / n
		var turn := i * 2.39996 + rng.randf() * 0.5
		var out := Vector3(cos(turn), 0.0, sin(turn))
		var side := out.cross(Vector3.UP).rotated(Vector3.UP, rng.randf_range(-0.7, 0.7))
		var from := out * sqrt(share) * (0.08 if straw else 0.085) * (1.45 if few else 1.0)
		var long := (rng.randf_range(0.34, 0.62) if straw else rng.randf_range(0.24, 0.46)) * (1.0 - 0.25 * share)
		var arch := (rng.randf_range(0.10, 0.70) if straw else rng.randf_range(0.25, 0.95)) * (0.45 + 0.75 * share)
		var wide := (0.0030 if straw else 0.0058) * (1.75 if few else 1.0) * rng.randf_range(0.8, 1.25)
		var shade := rng.randf()
		var pts := PackedVector3Array()
		for k: float in [0.0, 0.42, 0.78, 1.0]:
			pts.append(from + out * long * arch * k * k + Vector3.UP * long * (k - 0.42 * arch * k * k))
		# lit as the clump is, not each blade by itself: soft, and no flicker
		var nor := (out * (0.25 + 0.5 * share) + Vector3.UP).normalized()
		var w: Array[float] = [wide, wide * 0.9, wide * (1.9 if straw and i % 3 != 0 else 0.55), 0.0]
		for k in 3:
			var a := pts[k] - side * w[k]
			var b := pts[k] + side * w[k]
			var c := pts[k + 1] + side * w[k + 1]
			var d := pts[k + 1] - side * w[k + 1]
			var lo := Color([0.0, 0.42, 0.78][k], shade, 0.0)
			var hi := Color([0.42, 0.78, 1.0][k], shade, 0.0)
			for v: Array in ([[a, lo], [b, lo], [c, hi], [a, lo], [c, hi], [d, hi]] if k < 2 else [[a, lo], [b, lo], [c, hi]]):
				st.set_color(v[1])
				st.set_normal(nor)
				st.add_vertex(v[0])
	st.index()
	_grown[key] = st.commit()
	return _grown[key]
