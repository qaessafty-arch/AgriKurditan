shader_type spatial;
// A shepherd dog's coat: short hair lying back along the body and down the
// legs, each lock a little lighter or darker than the next. `lie` is where on
// the resting animal a point is, in metres, so the hair moves with the skin.
render_mode diffuse_burley, specular_schlick_ggx;

varying vec3 own;
varying float leg;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	own = vec3(UV, UV2.x);
	leg = UV2.y;
}

float hair(float across, float along) {
	float bend = noise(vec2(across * 9.0, along * 7.0)) * 0.05;
	return noise(vec2((across + bend) * 210.0, along * 22.0)) * 0.55 + noise(vec2((across - bend) * 75.0, along * 12.0)) * 0.45;
}

void fragment() {
	// own.x across, own.y nose to tail, own.z up
	float body = hair(own.z * 0.8 + own.x * 0.6, own.y);
	float down = hair(own.y + own.x * 0.6, own.z);
	float h = mix(body, down, leg);
	float far = smoothstep(4.0, 22.0, -VERTEX.z);
	h = mix(h, 0.5, far);
	float patchy = noise(vec2(own.y * 7.0, own.z * 9.0 + own.x * 5.0));
	ALBEDO = COLOR.rgb * mix(0.62, 1.34, h) * mix(0.86, 1.1, patchy);
	NORMAL = normalize(NORMAL + vec3(dFdx(h), dFdy(h), 0.0) * 0.5 * (1.0 - far));
	ROUGHNESS = 0.92;
	SPECULAR = 0.2;
}
