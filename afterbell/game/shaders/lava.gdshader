shader_type spatial;
// Molten rock (RegionBuilder._lava_pools): slow-moving bright cracks
// between darker cooling plates, glowing on its own. Where water or rain
// has crusted it (Elements: the alpha of elements_map), it is black glassy
// rock with only a faint red seam, safe to stand on until it remelts.
render_mode cull_back;

uniform sampler2D elements_map : hint_default_black, filter_linear, repeat_disable;
uniform float elements_size = 160.0;

varying vec2 v_world;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
		mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

// cellular cracks: distance to the nearest edge between random plates
float cracks(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	float d1 = 8.0;
	float d2 = 8.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 o = vec2(float(x), float(y));
			vec2 pt = vec2(hash(i + o), hash(i + o + 4.7));
			pt = 0.5 + 0.4 * sin(TIME * 0.15 + 6.28 * pt);
			float d = length(o + pt - f);
			if (d < d1) { d2 = d1; d1 = d; } else if (d < d2) { d2 = d; }
		}
	}
	return d2 - d1;
}

void vertex() {
	v_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	// the land's own coordinates: the pool's land root sits at the origin
	// while you stand in it (Region keeps the current land at 0,0)
	float crust = texture(elements_map, v_world / elements_size + 0.5).a;
	vec2 p = v_world * 0.9 + vec2(TIME * 0.05, TIME * 0.03);
	float c = cracks(p);
	float seam = smoothstep(0.16, 0.0, c);
	float churn = noise(v_world * 1.7 + TIME * 0.4);
	vec3 plate = mix(vec3(0.16, 0.05, 0.02), vec3(0.55, 0.12, 0.02), churn * 0.6);
	vec3 molten = mix(vec3(1.0, 0.35, 0.05), vec3(1.0, 0.85, 0.35), seam);
	vec3 hot = mix(plate, molten, max(seam, churn * 0.35));
	vec3 rock = vec3(0.05, 0.045, 0.05) + vec3(0.06) * noise(v_world * 4.0);
	ALBEDO = mix(hot * 0.4, rock, crust);
	// the crust's seams only smoulder, and less the harder it has set
	vec3 ember = vec3(0.35, 0.04, 0.0) * seam * 0.35 * (1.2 - crust);
	EMISSION = mix(hot * (1.6 + seam * 2.5), ember, smoothstep(0.0, 0.85, crust));
	ROUGHNESS = mix(0.55, 0.35, crust);
	SPECULAR = mix(0.3, 0.45, crust);
}
