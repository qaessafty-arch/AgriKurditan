shader_type spatial;
// The white water a motor boat leaves (BoatWake): a churned middle, thick
// at the propeller, that opens into a web of foam and sinks away, and a
// low broken crest rolling off to each side. Never a painted stripe: how
// much foam there is decides how much of the web shows.
render_mode cull_disabled, depth_draw_never, shadows_disabled, specular_disabled;

uniform sampler2D foam : filter_linear_mipmap, repeat_enable;
varying vec2 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	float age = UV.y;
	vec2 patches = texture(foam, at * 0.085).rg;
	float web = texture(foam, at * 0.27 + patches.r * 0.12).g;
	float fine = texture(foam, at * 0.71 - patches.r * 0.2).g;
	// the edges of it all wander
	float side = abs(UV.x) + (patches.r - 0.5) * 0.45;
	float churn = (1.0 - smoothstep(0.12, 0.62, side)) * mix(1.0, 0.0, smoothstep(0.02, 0.85, age));
	float crest = smoothstep(0.50, 0.80, side) * (1.0 - smoothstep(0.84, 1.0, side)) * (1.0 - smoothstep(0.02, 0.5, age)) * 0.62;
	float much = max(churn, crest) * COLOR.r * (0.55 + 0.9 * patches.r);
	float lace = web * 0.62 + fine * 0.38;
	float white = smoothstep(1.02 - much * 0.78, 1.18 - much * 0.55, lace);
	// under it the water is full of air: pale, without an edge
	float air = much * 0.30 * (1.0 - age);
	ALBEDO = mix(vec3(0.36, 0.55, 0.56), vec3(0.93, 0.95, 0.94), white);
	ROUGHNESS = 0.9;
	ALPHA = max(white * 0.88, air) * smoothstep(0.0, 0.015, age) * (1.0 - smoothstep(0.92, 1.0, abs(UV.x)));
}
