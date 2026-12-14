shader_type sky;
// Stylised sky for both realities. Static (no TIME) so the radiance map is
// computed once: cheap on mobile.

uniform vec3 zenith : source_color = vec3(0.23, 0.45, 0.82);
uniform vec3 horizon : source_color = vec3(0.72, 0.82, 0.92);
uniform vec3 ground : source_color = vec3(0.32, 0.33, 0.30);
uniform vec3 cloud_color : source_color = vec3(1.0, 0.98, 0.95);
uniform vec3 cloud_shadow : source_color = vec3(0.62, 0.66, 0.74);
uniform float cloud_cover = 0.48;
uniform float sun_size = 0.9995;
uniform vec3 sun_tint : source_color = vec3(1.0, 0.92, 0.75);
uniform float stars = 0.0;
uniform vec3 nebula : source_color = vec3(0.0);
uniform vec3 moon_dir = vec3(0.0, 0.5, -1.0);
uniform float moon_size = 0.0;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), u.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), u.x), u.y);
}
float fbm(vec2 p) {
	float v = 0.0; float a = 0.5;
	for (int i = 0; i < 5; i++) { v += a * noise(p); p *= 2.03; a *= 0.5; }
	return v;
}

void sky() {
	vec3 d = EYEDIR;
	float h = d.y;
	vec3 col = mix(horizon, zenith, pow(clamp(h, 0.0, 1.0), 0.55));
	col = mix(col, ground, smoothstep(0.0, -0.08, h));
	if (h > 0.0 && cloud_cover > 0.0) {
		vec2 uv = d.xz / (h + 0.18) * 1.6;
		float c = fbm(uv + vec2(3.1, 1.7));
		float shape = smoothstep(1.0 - cloud_cover, 1.0 - cloud_cover + 0.28, c);
		float shade = fbm(uv * 1.7 + vec2(0.4, 0.9));
		vec3 cc = mix(cloud_shadow, cloud_color, smoothstep(0.35, 0.75, shade));
		col = mix(col, cc, shape * smoothstep(0.0, 0.12, h) * 0.92);
	}
	if (stars > 0.0 && h > 0.0) {
		vec2 sp = d.xz / (h + 0.4) * 160.0;
		float s = step(0.996, hash(floor(sp))) * hash(floor(sp) + 3.0);
		col += vec3(s) * stars;
		float n = fbm(d.xz / (h + 0.3) * 1.3 + vec2(7.0, 2.0));
		col += nebula * smoothstep(0.45, 0.9, n) * smoothstep(0.0, 0.4, h);
	}
	if (moon_size > 0.0) {
		float m = dot(d, normalize(moon_dir));
		col = mix(col, vec3(0.86, 0.8, 1.0), smoothstep(1.0 - moon_size, 1.0 - moon_size * 0.92, m));
		col += vec3(0.25, 0.15, 0.45) * pow(max(m, 0.0), 40.0);
	}
	if (LIGHT0_ENABLED) {
		float sd = dot(d, LIGHT0_DIRECTION);
		col += sun_tint * smoothstep(sun_size, sun_size + 0.0003, sd) * 6.0;
		col += sun_tint * pow(max(sd, 0.0), 180.0) * 0.6;
	}
	COLOR = col;
}
