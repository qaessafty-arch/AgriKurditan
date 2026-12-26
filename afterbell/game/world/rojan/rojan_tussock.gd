class_name RojanTussock
extends RefCounted
## The look of Rojan's grass clumps and straw tufts (RojanScatter kinds
## "tussock" and "straw"): whole painted plants that stand out pale against
## the quiet ground, where RojanGrass is the turf between them. One material
## each, told the season with the rest of the land.

const SHADER := """
shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;
uniform vec3 foot = vec3(0.034, 0.042, 0.015);
uniform vec3 tip = vec3(0.165, 0.176, 0.068);
uniform vec3 dry = vec3(0.42, 0.315, 0.165);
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
	// right by the camera it does not fill the picture
	VERTEX.y *= smoothstep(0.7, 2.0, distance(CAMERA_POSITION_WORLD, MODEL_MATRIX[3].xyz));
}
void fragment() {
	if (!FRONT_FACING) { NORMAL = -NORMAL; }
	vec3 c = mix(foot, tip * (0.82 + own * 0.36), smoothstep(0.0, 0.95, COLOR.r)) * (0.88 + COLOR.g * 0.24);
	vec3 straw = mix(foot * 1.6, dry, smoothstep(0.0, 0.8, COLOR.r)) * (0.8 + own * 0.3);
	c = mix(c, straw, clamp(season_dry * (0.55 + own * 0.6), 0.0, 1.0));
	ALBEDO = mix(c, vec3(dot(c, vec3(0.3, 0.59, 0.11))) * vec3(1.15, 0.98, 0.78), dormant * 0.8);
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
			m.set_shader_parameter("tip", Vector3(0.40, 0.29, 0.155))
			m.set_shader_parameter("foot", Vector3(0.10, 0.075, 0.035))
		_mats[kind] = m
	return _mats[kind]


static func set_season(dryness: float, dormant: float) -> void:
	for kind: String in ["tussock", "straw"]:
		material(kind).set_shader_parameter("season_dry", dryness)
		material(kind).set_shader_parameter("dormant", dormant if kind == "tussock" else 0.0)
