shader_type spatial;
// What a round leaves where it struck (HitMarks): a dark pit, broken at its
// rim, with a ring of bruised surface round it. Fades by itself at the end.
render_mode blend_mix, depth_draw_never, cull_disabled, shadows_disabled, specular_disabled;
uniform float now = 0.0;
varying float left;
varying flat float own;
varying flat float ring;

void vertex() {
	float age = now - INSTANCE_CUSTOM.x;
	left = 1.0 - smoothstep(0.8, 1.0, age / max(INSTANCE_CUSTOM.y, 0.1));
	own = INSTANCE_CUSTOM.z;
	ring = INSTANCE_CUSTOM.w;
}

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	// chipped, not round: no two alike
	vec2 seed = vec2(own * 91.0, own * 37.0);
	float chip = vnoise(p * 2.6 + seed) * 0.62 + vnoise(p * 6.5 + seed) * 0.38;
	float r = length(p) + (chip - 0.5) * 0.75;
	float pit = 1.0 - smoothstep(0.14, 0.32, r);
	float bruise = (1.0 - smoothstep(0.42, 0.62, r)) * ring;
	vec3 rim = pow(COLOR.rgb, vec3(2.2)) * (0.65 + 0.6 * vnoise(p * 9.0 + seed));
	ALBEDO = mix(rim, vec3(0.012, 0.010, 0.008), pit);
	ALPHA = max(pit * 0.95, bruise * COLOR.a) * left * (1.0 - smoothstep(0.85, 1.0, length(p)));
	ROUGHNESS = 0.95;
}
