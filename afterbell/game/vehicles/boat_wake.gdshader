shader_type spatial;
// The white water a motor boat leaves (BoatWake): a churned middle and two
// spreading edges, breaking up and sinking away with age.
render_mode cull_disabled, depth_draw_never, shadows_disabled, specular_disabled;

uniform sampler2D foam : filter_linear_mipmap, repeat_enable;
varying vec2 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	float age = UV.y;
	float side = abs(UV.x);
	float grain = texture(foam, at * 0.31).r * 0.6 + texture(foam, at * 0.093 + 0.37).r * 0.4;
	float middle = (1.0 - smoothstep(0.10, 0.42, side)) * (1.0 - smoothstep(0.1, 0.9, age));
	float edge = smoothstep(0.55, 0.86, side) * (1.0 - smoothstep(0.90, 1.0, side)) * (1.0 - smoothstep(0.0, 0.7, age));
	float much = max(middle, edge * 0.9) * COLOR.r;
	ALBEDO = vec3(0.80, 0.86, 0.88);
	ROUGHNESS = 0.9;
	ALPHA = smoothstep(1.0 - much, 1.35 - much, grain + 0.28) * 0.85 * smoothstep(0.0, 0.02, age);
}
