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
	vec3 c = colour * COLOR.rgb;
	if (pictured) {
		c *= texture(albedo_tex, uv).rgb;
	}
	float lying = snow * smoothstep(0.35, 0.75, (FRONT_FACING ? 1.0 : -1.0) * up);
	ALBEDO = mix(c * mix(1.0, 0.72, wetness), vec3(0.74, 0.77, 0.82), lying);
	if (relief > 0.0) {
		NORMAL_MAP = texture(normal_tex, uv).rgb;
		NORMAL_MAP_DEPTH = relief * (1.0 - lying);
	}
	ROUGHNESS = clamp(rough - wetness * 0.25, 0.05, 1.0);
	METALLIC = metal * (1.0 - lying);
	SPECULAR = shine;
}
