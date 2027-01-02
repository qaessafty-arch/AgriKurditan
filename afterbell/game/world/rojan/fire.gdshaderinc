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

// The burning gas itself, simulated (tools/assets/build_fire.py): 8 x 8 frames
// in a loop, one run into the next. x across (-1 to 1), y up (0 to 1). Gives
// colour already times its own cover, and how much of what is behind it hides.
uniform sampler2D flames : source_color, repeat_disable, filter_linear_mipmap;

vec4 flame(float x, float y, float own, float strong, float time) {
	float t = fract(time * 0.34 + own) * 64.0;
	float f = floor(t);
	float tall = mix(0.45, 1.0, strong);
	vec2 in_cell = vec2(clamp(x * 0.5 * (own > 0.5 ? -1.0 : 1.0) + 0.5, 0.01, 0.99), clamp(1.0 - y / tall, 0.01, 0.99));
	vec2 a = (vec2(mod(f, 8.0), floor(f / 8.0)) + in_cell) / 8.0;
	float g = mod(f + 1.0, 64.0);
	vec2 b = (vec2(mod(g, 8.0), floor(g / 8.0)) + in_cell) / 8.0;
	vec4 p = texture(flames, a);
	vec4 q = texture(flames, b);
	p.rgb *= p.a;
	q.rgb *= q.a;
	vec4 c = mix(p, q, t - f);
	return y > tall ? vec4(0.0) : vec4(c.rgb * strong, c.a * 0.7);
}
