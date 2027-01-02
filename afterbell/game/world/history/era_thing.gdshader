// The plain worn materials of EraThings: one colour, or a small picture laid
// from three sides, a weave or a grain in relief, and snow on what faces up
// while it lies on the land.
shader_type spatial;

uniform vec3 colour : source_color = vec3(0.5);
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable, hint_default_white;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap, repeat_enable;
uniform float per_metre = 1.0;
uniform float relief = 0.0;
uniform float rough = 0.9;
uniform float metal = 0.0;
uniform float shine = 0.35;
uniform bool pictured = false;
uniform bool woven = false;            // the picture is the whole rug, laid by its UV
uniform sampler2D wear_tex : hint_default_black, filter_linear_mipmap, repeat_enable;
uniform float wear = 0.0;              // dust from the road, stains, rubbed edges
uniform bool barked = false;           // bark runs along a log, round it by its UV
uniform float snow = 0.0;
global uniform float wetness;

varying vec3 at;
varying vec3 face;
varying float up;

void vertex() {
	at = VERTEX * per_metre;
	face = NORMAL;
	up = normalize(mat3(MODEL_MATRIX) * NORMAL).y;
	vec3 a = abs(NORMAL);
	TANGENT = a.x > a.y && a.x > a.z ? vec3(0.0, 0.0, 1.0) : vec3(1.0, 0.0, 0.0);
	BINORMAL = a.y > a.x && a.y > a.z ? vec3(0.0, 0.0, 1.0) : vec3(0.0, 1.0, 0.0);
}

void fragment() {
	vec3 a = abs(face);
	vec2 uv = a.x > a.y && a.x > a.z ? at.zy : (a.y > a.z ? at.xz : at.xy);
	if (barked) {
		uv = UV;
	}
	vec3 c = colour * COLOR.rgb;
	if (pictured) {
		c *= texture(albedo_tex, woven ? UV.yx : uv).rgb;
	}
	float dusty = 0.0;
	if (wear > 0.0) {
		vec3 w = texture(wear_tex, uv / per_metre * vec2(0.30, 0.20)).rgb;
		float fine = texture(wear_tex, uv / per_metre * 2.3 + 0.37).g;
		// thick below and on what lies flat, thin on the sides
		dusty = wear * clamp(0.16 + 0.55 * smoothstep(1.1, 0.15, at.y / per_metre) + 0.30 * smoothstep(0.5, 1.0, up), 0.0, 0.8) * mix(0.35, 1.25, w.r) * mix(0.7, 1.2, fine);
		c *= 1.0 - wear * 0.30 * smoothstep(0.35, 0.9, w.g);
		c = mix(c, vec3(0.30, 0.245, 0.175), clamp(dusty, 0.0, 0.85));
	}
	float lying = snow * smoothstep(0.35, 0.75, (FRONT_FACING ? 1.0 : -1.0) * up);
	ALBEDO = mix(c * mix(1.0, 0.72, wetness), vec3(0.74, 0.77, 0.82), lying);
	if (relief > 0.0) {
		NORMAL_MAP = texture(normal_tex, uv).rgb;
		NORMAL_MAP_DEPTH = relief * (1.0 - lying);
	}
	ROUGHNESS = clamp(rough + dusty * 0.5 - wetness * 0.25, 0.05, 1.0);
	METALLIC = metal * (1.0 - lying);
	SPECULAR = shine;
}
