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

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float a = atan(p.y, p.x);
	float ragged = 0.80 + 0.12 * sin(a * 5.0 + own * 40.0) + 0.08 * sin(a * 11.0 + own * 90.0);
	float r = length(p) / ragged;
	float pit = 1.0 - smoothstep(0.24, 0.36, r);
	float bruise = (1.0 - smoothstep(0.55, 1.0, r)) * ring;
	vec3 rim = pow(COLOR.rgb, vec3(2.2)) * (0.86 + 0.28 * fract(own * 17.0 + floor(a * 3.0) * 0.37));
	ALBEDO = mix(rim, vec3(0.012, 0.010, 0.008), pit);
	ALPHA = max(pit * 0.95, bruise * COLOR.a) * left;
	ROUGHNESS = 0.95;
}
