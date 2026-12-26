## The leaves of Rojan's trees (RojanTrees, RojanForest): one shared
## ShaderMaterial for every crown, and the season that sets how many leaves
## there are and how far they have turned. Split from RojanTrees to keep
## both under the size aim.
class_name RojanLeaves
extends RefCounted

const LEAVES := "res://assets/nature/Leaves_NormalTree_C.png"

static var leaves: ShaderMaterial
static var _near: ShaderMaterial

const LEAF_SHADER := """
shader_type spatial;
render_mode cull_disabled, depth_draw_opaque, specular_disabled;
// cards: A cut-out (the kit's painted leaves), the light is in UV2
// far crowns: R shade, A cut-out (RojanForest.crown_image)
uniform sampler2D leaf_tex : filter_linear_mipmap;
uniform float leaf_amount = 1.0;   // 0 bare .. 1 full
uniform float turn = 0.0;          // 0 green .. 1 autumn
// colours in linear light, not sRGB: one quiet olive, darker below and
// inside a crown, warm where the sun is on it (the painted look, F63)
uniform vec3 green = vec3(0.082, 0.099, 0.036);
uniform vec3 deep = vec3(0.026, 0.037, 0.017);
uniform vec3 gold = vec3(0.40, 0.23, 0.05);
uniform vec3 brown = vec3(0.21, 0.11, 0.04);
uniform vec3 red = vec3(0.33, 0.08, 0.035);
uniform float sway = 1.0;
// trees this near are drawn in full by RojanNearTrees instead
uniform vec2 near_at = vec2(0.0);
uniform float near_r = 0.0;
uniform float flat_cards = 1.0;     // 0: a far crown, always drawn
// the mountains' shadows and the open sky over the ground (the relief bake)
uniform sampler2D relief : filter_linear, repeat_disable, hint_default_white;
varying float v_seed;
varying float v_lit;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
void vertex() {
	v_seed = hash(floor(NODE_POSITION_WORLD.xz + MODEL_MATRIX[3].xz));
	vec4 rel = textureLod(relief, MODEL_MATRIX[3].xz / 4096.0 + 0.5, 0.0);
	v_lit = mix(0.5, 1.0, rel.b) * mix(0.62, 1.0, rel.a);
	float t = TIME * 1.3 + v_seed * 6.28;
	float k = max(VERTEX.y - 1.5, 0.0) * 0.012 * sway;
	VERTEX.x += sin(t + VERTEX.y * 0.4) * k;
	VERTEX.z += cos(t * 0.8 + VERTEX.x * 0.3) * k;
	if (near_r > 0.0 && distance(MODEL_MATRIX[3].xz, near_at) < near_r) { VERTEX = vec3(0.0); }
}
void fragment() {
	vec4 tex = texture(leaf_tex, UV);
	float dist = length(VERTEX);
	// the card's own number (far crowns have none: patches of the card)
	float n = flat_cards > 0.5 ? fract(UV2.y + v_seed) : hash(floor(UV * 23.0) + v_seed);
	// card by card, a crown between the camera and the player opens up
	if (!IN_SHADOW_PASS && dist < mix(2.2, 4.2, n)) { discard; }
	// a leaf stays while its own number is under the season's amount; far
	// off the small mips thin the leaves out, so cut less there
	float cut = mix(0.5, 0.2, smoothstep(14.0, 160.0, dist));
	if (tex.a < cut || n > leaf_amount) { discard; }
	if (flat_cards > 0.5) {
		// lit as one soft round mass, the same from both sides of a card
		if (!FRONT_FACING) { NORMAL = -NORMAL; }
		NORMAL = normalize(mix(NORMAL, (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz, 0.3));
	}
	float dark = flat_cards > 0.5 ? clamp(UV2.x + (n - 0.5) * 0.22, 0.0, 1.0) : clamp(1.2 - tex.r * 1.05, 0.0, 1.0);
	vec3 fresh = mix(green, deep, dark) * COLOR.rgb * (0.86 + v_seed * 0.28);
	vec3 autumn = mix(gold, brown, fract(n * 3.7)) * mix(1.0, 0.45, dark);
	// the kind's own tint (vertex colour), and how red it turns (alpha)
	autumn = mix(autumn, red * mix(1.0, 0.5, dark), COLOR.a * (0.5 + n * 0.5));
	ALBEDO = mix(fresh, autumn, clamp(turn * (0.6 + n * 0.6), 0.0, 1.0)) * v_lit;
	ROUGHNESS = 0.95;
	SPECULAR = 0.0;      // towards the sun whole far woods glinted white
	BACKLIGHT = vec3(0.05, 0.056, 0.018) * (1.0 - turn) * v_lit * (1.0 - dark);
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
