shader_type spatial;
// Tyre tracks laid on the ground (TyreTracks): the tread's bars pressed in
// between two edges. Each length fades by itself from its birth.
render_mode blend_mix, depth_draw_never, cull_disabled, shadows_disabled, specular_disabled;
uniform float now = 0.0;
varying float left;

void vertex() {
	float age = now - INSTANCE_CUSTOM.x;
	left = 1.0 - smoothstep(0.55, 1.0, age / max(INSTANCE_CUSTOM.y, 0.1));
}

void fragment() {
	float x = abs(UV.x * 2.0 - 1.0);
	float along = UV.y;
	float bar = smoothstep(0.35, 0.6, abs(fract(along * 7.0 + x * 0.9) * 2.0 - 1.0));
	float edge = 1.0 - smoothstep(0.86, 1.0, x);
	float rut = smoothstep(0.70, 0.90, x) * edge;
	ALBEDO = pow(COLOR.rgb, vec3(2.2)) * (0.85 + 0.30 * bar);
	ALPHA = COLOR.a * left * edge * (0.45 + 0.40 * (1.0 - bar) + 0.25 * rut);
	ROUGHNESS = 0.95;
}
