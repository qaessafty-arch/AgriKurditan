shader_type spatial;
// Fire and smoke billboards for Elements. One quad per burning cell, turned
// to the camera about the up axis. Flames: a licking tongue shape cut from
// scrolling noise, white-yellow at the root to deep orange at the tips,
// added to the scene. Smoke (smoke = 1): soft grey puffs that rise, swell
// and thin. INSTANCE_CUSTOM.r is the cell's fire strength, .g a phase so
// neighbouring flames do not flicker together.
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;

uniform float smoke = 0.0;

varying float v_strength;
varying float v_phase;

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

float fbm(vec2 p) {
	return noise(p) * 0.55 + noise(p * 2.1) * 0.3 + noise(p * 4.3) * 0.15;
}

void vertex() {
	v_strength = INSTANCE_CUSTOM.r;
	v_phase = INSTANCE_CUSTOM.g;
	// cylindrical billboard: keep the instance's scale and origin, face the camera
	vec3 origin = MODEL_MATRIX[3].xyz;
	float sc = length(MODEL_MATRIX[0].xyz);
	vec3 to_cam = CAMERA_POSITION_WORLD - origin;
	to_cam.y = 0.0;
	to_cam = normalize(to_cam + vec3(0.0001, 0.0, 0.0));
	vec3 right = normalize(cross(vec3(0.0, 1.0, 0.0), to_cam));
	vec3 world = origin + right * VERTEX.x * sc + vec3(0.0, 1.0, 0.0) * VERTEX.y * sc;
	if (smoke > 0.5) {
		float t = fract(TIME * 0.12 + v_phase);
		world.y += t * 5.0 * sc;
		world += right * sin(TIME * 0.5 + v_phase * 6.28) * 0.6;
	}
	VERTEX = (inverse(MODEL_MATRIX) * vec4(world, 1.0)).xyz;
}

void fragment() {
	vec2 uv = UV;
	float y = 1.0 - uv.y;               // 0 at the root, 1 at the top
	float x = (uv.x - 0.5) * 2.0;
	if (smoke > 0.5) {
		float t = fract(TIME * 0.12 + v_phase);
		float r = length(vec2(x, (y - 0.5) * 2.0));
		float n = fbm(uv * 3.0 + vec2(v_phase * 9.0, -TIME * 0.2));
		float a = smoothstep(1.0, 0.2, r + (n - 0.5) * 0.6) * (1.0 - t) * smoothstep(0.0, 0.15, t);
		ALBEDO = mix(vec3(0.22, 0.2, 0.19), vec3(0.5, 0.49, 0.48), t);
		ALPHA = a * 0.45 * clamp(v_strength + 0.2, 0.0, 1.0);
	} else {
		float n = fbm(vec2(x * 1.6 + v_phase * 7.0, y * 2.2 - TIME * 2.6));
		float n2 = fbm(vec2(x * 3.1 - v_phase * 5.0, y * 3.4 - TIME * 3.7));
		// sway: the whole flame leans and wavers, more at the top
		x += (noise(vec2(TIME * 1.3 + v_phase * 11.0, 0.0)) - 0.5) * 0.5 * y * y;
		// tongues: a full belly near the root, splitting into licks above
		float width = 0.82 * pow(1.0 - y, 0.55) + 0.04;
		float licks = 0.5 + 0.5 * sin(x * 7.0 + v_phase * 20.0 + n2 * 4.0);
		float edge = abs(x) + (n - 0.5) * 0.7 * y + licks * 0.22 * y * y;
		float body = smoothstep(width, width * 0.25, edge);
		float tip = smoothstep(1.0, 0.35, y + (n2 - 0.5) * 0.7);
		float a = body * tip * smoothstep(0.0, 0.08, y);
		// breaks in the flame where the noise thins it
		a *= smoothstep(0.18, 0.42, n + 0.35 * (1.0 - y));
		vec3 hot = vec3(1.0, 0.92, 0.62);
		vec3 mid = vec3(1.0, 0.52, 0.12);
		vec3 cool = vec3(0.75, 0.16, 0.04);
		vec3 c = mix(hot, mid, smoothstep(0.05, 0.45, y + (1.0 - body) * 0.3));
		c = mix(c, cool, smoothstep(0.45, 0.95, y));
		ALBEDO = c * 2.2;
		ALPHA = clamp(a * (0.55 + 0.45 * v_strength), 0.0, 1.0);
	}
}
