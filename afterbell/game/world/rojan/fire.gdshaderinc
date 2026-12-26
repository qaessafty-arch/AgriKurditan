// The shape of a flame, for the fires on the map (fire.gdshader) and the one on
// the first screen (fire_flat.gdshader).
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

float fbm(vec2 p) { return noise(p) * 0.55 + noise(p * 2.1 + 7.0) * 0.3 + noise(p * 4.3 + 3.0) * 0.15; }

// x -1 .. 1 across, y 0 at the root .. 1 at the top: colour and cover.
vec4 flame(float x, float y, float seed, float force, float time) {
	float n = fbm(vec2(x * 1.5 + seed * 70.0, y * 2.0 - time * 2.1));
	float n2 = fbm(vec2(x * 3.6 - seed * 50.0, y * 3.2 - time * 3.3));
	// the hot air bends and tears the flames as it climbs through them
	x += (noise(vec2(x * 1.2 + seed * 110.0, y * 2.4 - time * 1.9)) - 0.5) * 0.95 * y;
	x += (noise(vec2(x * 4.0 + seed * 60.0, y * 6.0 - time * 3.6)) - 0.5) * 0.3 * y;
	// three or four tongues of different height, joined at the root
	float tongue = 0.0;
	for (int i = 0; i < 4; i++) {
		float k = float(i);
		float at = (k - 1.5) * 0.33 + (hash(vec2(k, seed)) - 0.5) * 0.2;
		float tall = (0.62 + 0.45 * noise(vec2(time * (1.5 + k * 0.3) + k * 17.0, seed * 31.0))) * (1.0 - 0.32 * abs(k - 1.5)) * mix(0.55, 1.0, force);
		float w = 0.46 * pow(max(0.0, 1.0 - y / tall), 0.62) * smoothstep(-0.12, 0.14, y);
		tongue = max(tongue, smoothstep(w, w * 0.2, abs(x - at + (n - 0.5) * 0.5 * y)) * step(y, tall));
	}
	float a = tongue * smoothstep(0.1, 0.36, n + 0.42 * (1.0 - y)) * smoothstep(0.0, 0.05, y);
	float heat = tongue * (1.0 - y) + (n2 - 0.5) * 0.4;
	vec3 c = mix(vec3(0.62, 0.11, 0.02), vec3(1.0, 0.36, 0.06), smoothstep(0.1, 0.5, heat));
	c = mix(c, vec3(1.0, 0.76, 0.36), smoothstep(0.5, 0.95, heat));
	return vec4(c, clamp(a * 0.92, 0.0, 1.0));
}
