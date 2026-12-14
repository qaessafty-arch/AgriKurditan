shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
// The Veil's rift floor: slow drifting violet energy with bright veins.

uniform vec3 deep : source_color = vec3(0.08, 0.02, 0.16);
uniform vec3 glow : source_color = vec3(0.75, 0.4, 1.0);
uniform vec3 vein : source_color = vec3(0.6, 0.9, 1.0);

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), u.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), u.x), u.y);
}
float fbm(vec2 p) {
	float v = 0.0, a = 0.5;
	for (int i = 0; i < 4; i++) { v += a * noise(p); p *= 2.03; a *= 0.5; }
	return v;
}

void fragment() {
	vec2 p = UV * vec2(12.0, 3.0);
	float t = TIME * 0.06;
	float n = fbm(p + vec2(t, -t * 0.7) + fbm(p * 0.7 - t) * 1.5);
	float v = 1.0 - abs(fbm(p * 1.6 + t * 1.3) * 2.0 - 1.0);
	v = pow(v, 10.0);
	float edge = smoothstep(0.0, 0.25, UV.y) * smoothstep(1.0, 0.75, UV.y);
	vec3 c = mix(deep, glow, n * n * 1.6) + vein * v * 1.6;
	ALBEDO = c * (0.35 + 0.65 * edge) * 1.6;
}
