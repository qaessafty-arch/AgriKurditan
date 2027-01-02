## The leaves of Rojan's trees (RojanTrees, RojanForest): one shared
## ShaderMaterial for every crown, and the season that sets how many leaves
## there are and how far they have turned. Split from RojanTrees to keep
## both under the size aim.
class_name RojanLeaves
extends RefCounted

const LEAVES := "res://assets/rojan/leaves/leaf_spray.png"

static var leaves: ShaderMaterial
static var _near: ShaderMaterial

const LEAF_SHADER := """
shader_type spatial;
render_mode cull_disabled, depth_draw_opaque, specular_disabled, alpha_to_coverage;
#include "res://shaders/bend.gdshaderinc"
#include "res://shaders/mountain_sun.gdshaderinc"
// R shade, G the leaf's own number, B twig, A cut-out (tools/assets/build_growth.py)
uniform sampler2D leaf_tex : filter_linear_mipmap_anisotropic;
uniform float leaf_amount = 1.0;   // 0 bare .. 1 full
uniform float turn = 0.0;          // 0 green .. 1 autumn
// colours in linear light, not sRGB: a green picked by eye reads as mint
uniform vec3 green = vec3(0.074, 0.104, 0.038);
uniform vec3 gold = vec3(0.42, 0.24, 0.045);
uniform vec3 brown = vec3(0.19, 0.095, 0.035);
uniform vec3 red = vec3(0.34, 0.07, 0.03);
uniform float sway = 1.0;
// trees this near are drawn in full by RojanNearTrees instead
uniform vec2 near_at = vec2(0.0);
uniform float near_r = 0.0;
uniform float flat_cards = 1.0;     // 0: a far crown, always drawn
// the mountains' shadows and the open sky over the ground (the relief bake)
uniform sampler2D relief : filter_linear, repeat_disable, hint_default_white;
varying float v_seed;
varying float v_lit;
varying flat float v_sun;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
void vertex() {
	v_seed = hash(floor(NODE_POSITION_WORLD.xz + MODEL_MATRIX[3].xz));
	vec4 rel = textureLod(relief, MODEL_MATRIX[3].xz / 6144.0 + 0.5, 0.0);
	v_lit = mix(0.62, 1.0, rel.a);
	v_sun = sun_lit(MODEL_MATRIX[3].xz);
	float t = TIME * 1.3 + v_seed * 6.28;
	float k = max(VERTEX.y - 1.5, 0.0) * 0.012 * sway;
	float hit = jolt_of(MODEL_MATRIX[3].xz) * min(VERTEX.y, 4.0) * 0.028 * step(0.01, sway);
	VERTEX.x += sin(TIME * 27.0 + VERTEX.y * 2.1 + v_seed * 6.0) * hit;
	VERTEX.z += cos(TIME * 23.0 + VERTEX.x * 1.7) * hit;
	VERTEX.x += sin(t + VERTEX.y * 0.4) * k;
	VERTEX.z += cos(t * 0.8 + VERTEX.x * 0.3) * k;
	if (near_r > 0.0 && distance(MODEL_MATRIX[3].xz, near_at) < near_r) { VERTEX = vec3(0.0); }
}
void fragment() {
	// read a step sharper: the small mips melt the leaves into one flat patch
	vec4 tex = texture(leaf_tex, UV, -0.5);
	// far crowns have no numbered leaves: cells of the card stand in
	float n = tex.g > 0.08 ? fract(tex.g * 1.7 + v_seed) : hash(floor(UV * 23.0) + v_seed);
	float dist = length(VERTEX);
	// leaf by leaf, a crown between the camera and the player opens up
	// (a sprig at a time: single leaves going looked like flies)
	if (!IN_SHADOW_PASS && dist < mix(1.8, 3.6, hash(floor(UV * 4.0) + v_seed))) { discard; }
	float twig = step(0.5, tex.b) * step(dist, mix(9.0, 60.0, leaf_amount));   // bare, far twigs are specks in the sky
	// a leaf stays while its own number is under the season's amount
	// far off a card's leaves thin out in the small mips: cut out less there,
	// so a crown stays a crown and does not break into specks
	float cut = mix(mix(0.46, 0.35, smoothstep(3.0, 16.0, dist)), 0.12, smoothstep(16.0, 200.0, dist));
	if (n > leaf_amount && twig < 0.5) { discard; }
	// the edge is smoothed by the multisampling (a plain cut never is): half
	// covered where the cut lies, so a crown keeps its size
	ALPHA = tex.a;
	ALPHA_SCISSOR_THRESHOLD = IN_SHADOW_PASS ? cut : cut * 0.5;
	ALPHA_ANTIALIASING_EDGE = cut * 0.5;
	ALPHA_TEXTURE_COORDINATE = UV * vec2(textureSize(leaf_tex, 0));
	// a card seen on edge is a streak, not leaves: leave it out
	vec3 flat_n = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
	if (flat_cards > 0.5 && dist < 90.0 && abs(dot(flat_n, VIEW)) < mix(0.46, 0.27, smoothstep(5.0, 28.0, dist))) { discard; }
	if (flat_cards > 0.5 && !FRONT_FACING) { NORMAL = -NORMAL; }   // the mass's own light, both sides
	// light comes through a crown and round it: no side of it is black
	if (flat_cards > 0.5) { NORMAL = normalize(mix(NORMAL, (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz, 0.4)); }
	float shade = (tex.g > 0.08 ? (0.5 + tex.r * 0.9) * (0.72 + 0.56 * fract(tex.g * 9.0)) : 0.62 + tex.r * tex.r * 0.85) * (1.0 - UV2.x);
	vec3 autumn = mix(gold, brown, hash(floor(UV * 7.0) + v_seed));
	// the kind's own tint (vertex colour), and how red it turns (alpha)
	autumn = mix(autumn, red, COLOR.a * (0.5 + n * 0.5));
	ALBEDO = mix(green * COLOR.rgb * (0.7 + v_seed * 0.5) * mix(vec3(1.0), vec3(1.16, 0.98, 0.82), fract(v_seed * 5.3)), autumn, clamp(turn * (0.6 + n * 0.6), 0.0, 1.0)) * shade * v_lit;
	ALBEDO = mix(ALBEDO, vec3(0.09, 0.065, 0.045), twig);
	ROUGHNESS = 0.95;
	SPECULAR = 0.0;      // towards the sun whole far woods glinted white
	BACKLIGHT = vec3(0.07, 0.1, 0.028) * (1.0 - turn) * v_lit;
}
// the sun cut by the mountains' shadow, as on the ground under it
void light() {
	float nl = clamp(dot(NORMAL, LIGHT), 0.0, 1.0);
	DIFFUSE_LIGHT += (nl + (1.0 - nl) * BACKLIGHT) * ATTENUATION * (LIGHT_IS_DIRECTIONAL ? v_sun : 1.0) * LIGHT_COLOR / PI;
}
"""

## The leaves' shared material. The season changes it (set_season).
static func leaf_material() -> ShaderMaterial:
	if leaves == null:
		var sh := Shader.new()
		sh.code = LEAF_SHADER
		leaves = ShaderMaterial.new()
		leaves.shader = sh
		leaves.set_shader_parameter("leaf_tex", load(LEAVES))
		leaves.set_shader_parameter("relief", load(Rojan.RELIEF))
	return leaves


## The light crowns' material: the same leaves, hidden close to the player
## where RojanNearTrees draws the tree in full.
static func near_material() -> ShaderMaterial:
	if _near == null:
		_near = leaf_material().duplicate()
	return _near


## How many leaves the trees carry (0 bare .. 1 full) and how far they
## have turned (0 green .. 1 autumn brown).
static func set_season(leaf_amount: float, turn: float) -> void:
	for m: ShaderMaterial in [leaf_material(), near_material(), RojanForest.far_material()]:
		m.set_shader_parameter("leaf_amount", leaf_amount)
		m.set_shader_parameter("turn", turn)
