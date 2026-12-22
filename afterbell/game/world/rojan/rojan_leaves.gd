## The leaves of Rojan's trees (RojanTrees, RojanForest): one shared
## ShaderMaterial for every crown, and the season that sets how many leaves
## there are and how far they have turned. Split from RojanTrees to keep
## both under the size aim; the shader itself is unchanged.
class_name RojanLeaves
extends RefCounted

static var leaves: ShaderMaterial

const LEAF_SHADER := """
shader_type spatial;
render_mode cull_disabled, depth_draw_opaque;
uniform sampler2D leaf_tex : source_color, filter_linear_mipmap;
uniform float leaf_amount = 1.0;   // 0 bare .. 1 full
uniform float turn = 0.0;          // 0 green .. 1 autumn
// colours in linear light, not sRGB: a green picked by eye reads as mint
uniform vec3 green = vec3(0.095, 0.135, 0.04);
uniform vec3 gold = vec3(0.42, 0.24, 0.045);
uniform vec3 brown = vec3(0.19, 0.095, 0.035);
uniform vec3 red = vec3(0.34, 0.07, 0.03);
uniform float sway = 1.0;
varying float v_seed;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
void vertex() {
	v_seed = hash(floor(NODE_POSITION_WORLD.xz + MODEL_MATRIX[3].xz));
	float t = TIME * 1.3 + v_seed * 6.28;
	float k = max(VERTEX.y - 1.5, 0.0) * 0.012 * sway;
	VERTEX.x += sin(t + VERTEX.y * 0.4) * k;
	VERTEX.z += cos(t * 0.8 + VERTEX.x * 0.3) * k;
}
void fragment() {
	vec4 tex = texture(leaf_tex, UV);
	float n = hash(floor(UV * 23.0) + v_seed);
	// a leaf stays while its own number is under the season's amount
	// far off a card's leaves thin out in the small mips: cut out less there,
	// so a crown stays a crown and does not break into specks
	float cut = mix(0.5, 0.12, smoothstep(30.0, 260.0, length(VERTEX)));
	if (tex.a < cut || n > leaf_amount) { discard; }
	float shade = 0.75 + tex.r * 0.45;
	vec3 autumn = mix(gold, brown, hash(floor(UV * 7.0) + v_seed));
	// the kind's own tint (vertex colour), and how red it turns (alpha)
	autumn = mix(autumn, red, COLOR.a * (0.5 + n * 0.5));
	ALBEDO = mix(green * COLOR.rgb * (0.85 + v_seed * 0.3), autumn, clamp(turn * (0.6 + n * 0.6), 0.0, 1.0)) * shade;
	ROUGHNESS = 0.9;
	BACKLIGHT = vec3(0.05, 0.07, 0.015) * (1.0 - turn);
}
"""

## The leaves' shared material. The season changes it (set_season).
static func leaf_material() -> ShaderMaterial:
	if leaves == null:
		var sh := Shader.new()
		sh.code = LEAF_SHADER
		leaves = ShaderMaterial.new()
		leaves.shader = sh
		leaves.set_shader_parameter("leaf_tex", ImageTexture.create_from_image(leaf_image()))
	return leaves


## How many leaves the trees carry (0 bare .. 1 full) and how far they
## have turned (0 green .. 1 autumn brown).
static func set_season(leaf_amount: float, turn: float) -> void:
	for m: ShaderMaterial in [leaf_material(), RojanForest.far_material()]:
		m.set_shader_parameter("leaf_amount", leaf_amount)
		m.set_shader_parameter("turn", turn)


## A card of leaves: small oval leaves scattered over a square, alpha cut
## out, the red channel a little shading. Drawn in code; 128 x 128.
static func leaf_image() -> Image:
	const N := 128
	var img := Image.create(N, N, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	for i in 150:
		var c := Vector2(rng.randf_range(8, N - 8), rng.randf_range(8, N - 8))
		# denser toward the middle, so the card's edge is ragged
		if c.distance_to(Vector2(N, N) * 0.5) > N * 0.5 * rng.randf_range(0.7, 1.0):
			continue
		var a := rng.randf() * TAU
		var l := rng.randf_range(5.0, 9.0)
		var w := l * 0.45
		var shade := rng.randf_range(0.2, 1.0)
		var dir := Vector2.from_angle(a)
		for y in range(int(c.y - l), int(c.y + l) + 1):
			for x in range(int(c.x - l), int(c.x + l) + 1):
				if x < 0 or y < 0 or x >= N or y >= N:
					continue
				var d := Vector2(x, y) - c
				var u := d.dot(dir) / l
				var v := d.dot(dir.orthogonal()) / w
				if u * u + v * v <= 1.0:
					img.set_pixel(x, y, Color(shade, 0, 0, 1))
	img.generate_mipmaps()
	return img
