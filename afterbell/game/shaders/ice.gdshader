shader_type spatial;
// Lake ice (the Frostmarch): blue-green depth toward the middle of each
// plate, white cracks along the cell edges of a cellular noise, small
// trapped bubbles, a glossy top that catches the sky at a low angle, and a
// dusting of snow that drifts in from the shore under global snow_cover.
render_mode cull_back;

uniform sampler2D cracks : filter_linear_mipmap, repeat_enable;
uniform vec3 deep : source_color = vec3(0.16, 0.34, 0.42);
uniform vec3 pale : source_color = vec3(0.62, 0.8, 0.86);
global uniform float snow_cover;

varying vec3 w_pos;

void vertex() {
	w_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float hash12(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	vec2 uv = w_pos.xz * 0.06;
	float cell = texture(cracks, uv).r;
	float fine = texture(cracks, uv * 3.7 + 0.37).r;
	// cell edges (low distance difference) are the cracks
	float crack = 1.0 - smoothstep(0.02, 0.07, cell);
	crack = max(crack, (1.0 - smoothstep(0.01, 0.04, fine)) * 0.5);
	vec3 col = mix(deep, pale, smoothstep(0.05, 0.6, cell));
	// bubbles frozen in
	vec2 g = floor(w_pos.xz * 9.0);
	float bub = step(0.985, hash12(g)) * (1.0 - smoothstep(0.1, 0.35, length(fract(w_pos.xz * 9.0) - 0.5)));
	col = mix(col, vec3(0.9, 0.96, 1.0), max(crack * 0.85, bub * 0.6));
	// snow blown across the ice in streaks
	float streak = texture(cracks, vec2(w_pos.x * 0.02 + w_pos.z * 0.05, w_pos.z * 0.012)).r;
	float sn = snow_cover * smoothstep(0.45, 0.75, streak) * 0.7;
	col = mix(col, vec3(0.9, 0.93, 0.98), sn);
	ALBEDO = col;
	ROUGHNESS = mix(0.06, 0.6, max(crack, sn));
	SPECULAR = 0.7;
	METALLIC = 0.0;
	// a little clear depth: fresnel brightening at grazing angles
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
	EMISSION = pale * fres * 0.12;
}
