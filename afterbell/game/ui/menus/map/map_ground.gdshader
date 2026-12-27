shader_type spatial;
render_mode unshaded, cull_back, fog_disabled, shadows_disabled;
// The whole country as the map shows it: its picture laid over its heights,
// with mist over what has not been seen, height lines, the grid and who
// holds what. Its light is in the picture.

uniform sampler2D heights : filter_nearest, repeat_disable;
uniform sampler2D land : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D seen : filter_linear, repeat_disable;
uniform float tall = 1.0;
uniform float size = 4096.0;
uniform float topographic = 0.0;
uniform float lines = 0.0;
uniform float grid = 0.0;
uniform float control = 0.0;
uniform float mist = 1.0;
uniform vec4 holds[32];         // x, z, reach, who: 1 ours, 2 theirs, 3 between
uniform int held = 0;
uniform float pixel = 4.0;      // metres to a pixel of the screen

varying float high;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vn(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
float cloud(vec2 p) {
	return vn(p) * 0.5 + vn(p * 2.1 + 7.0) * 0.27 + vn(p * 4.3 + 3.0) * 0.15 + vn(p * 9.1) * 0.08;
}

void vertex() {
	vec4 t = texelFetch(heights, ivec2(round(UV * 256.0)), 0);
	high = (round(t.r * 255.0) * 256.0 + round(t.g * 255.0)) / 32.0 - 100.0;
	VERTEX.y = high * tall;
}

float stripe(float v, float every, float w) {
	float d = abs(fract(v / every - 0.5) - 0.5) * every;
	return 1.0 - smoothstep(w * 0.5, w * 1.6, d / max(fwidth(v), 0.0001));
}

void fragment() {
	vec2 p = (UV - 0.5) * size;
	vec3 col = texture(land, UV).rgb;
	// close by, a grain finer than the picture has
	col *= mix(1.0, 0.86 + 0.28 * vn(p * 0.9), smoothstep(1.6, 0.5, pixel));
	if (topographic > 0.0) {
		float g = dot(col, vec3(0.3, 0.6, 0.1));
		vec3 paper = mix(vec3(0.20, 0.27, 0.24), vec3(0.42, 0.36, 0.27), smoothstep(60.0, 420.0, high));
		paper = mix(paper, vec3(0.80, 0.83, 0.88), smoothstep(480.0, 820.0, high));
		float water = smoothstep(0.02, 0.08, col.b - col.r);
		col = mix(col, mix(paper * (0.22 + 1.9 * g), vec3(0.05, 0.16, 0.28), water), topographic);
	}
	if (lines > 0.0) {
		float thin = stripe(high, 25.0, 1.0) * smoothstep(9.0, 3.0, pixel) * 0.34;
		float thick = stripe(high, 100.0, 1.3) * 0.5;
		vec3 ink = topographic > 0.5 ? vec3(0.90, 0.84, 0.68) * 0.55 : vec3(0.02, 0.02, 0.015);
		col = mix(col, ink, max(thin, thick) * lines);
	}
	if (control > 0.0) {
		float who = 0.0, best = 0.0;
		for (int i = 0; i < held; i++) {
			float k = 1.0 - distance(p, holds[i].xy) / holds[i].z;
			if (k > best) { best = k; who = holds[i].w; }
		}
		float edge = 1.0 - smoothstep(0.0, 0.035, abs(best - 0.03));
		float inside = smoothstep(0.02, 0.06, best);
		// told apart by pattern as well as by colour
		float hatch = who > 2.5 ? step(0.72, max(sin(p.x * 0.09) * sin(p.y * 0.09) + 0.45, 0.0)) : who > 1.5 ? step(0.55, fract((p.x + p.y) / 60.0)) : 1.0;
		vec3 c = who > 2.5 ? vec3(0.80, 0.55, 0.13) : who > 1.5 ? vec3(0.70, 0.10, 0.07) : vec3(0.10, 0.36, 0.75);
		col = mix(col, c, control * max(inside * hatch * 0.36, edge * 0.85 * step(0.001, best)));
	}
	if (grid > 0.0) {
		vec2 q = p + size * 0.5;
		col = mix(col, vec3(0.93, 0.90, 0.80), grid * 0.24 * max(stripe(q.x, 500.0, 0.8), stripe(q.y, 500.0, 0.8)));
	}
	// mist: over the unseen, and round the country's edge
	float puff = cloud(p / 330.0);
	// billows: bright on the side of the light, dark behind
	float lit = clamp(0.5 + (puff - cloud(p / 330.0 + vec2(0.16, 0.16))) * 3.4, 0.0, 1.0);
	float known = texture(seen, UV).r;
	float veil = 1.0 - smoothstep(0.28, 0.62, known + (puff - 0.5) * 0.55);
	vec2 e = min(UV, 1.0 - UV) * size;
	float rim = 1.0 - smoothstep(10.0, 210.0, min(e.x, e.y) + (puff - 0.5) * 260.0);
	vec3 grey = mix(vec3(0.030, 0.033, 0.027), vec3(0.205, 0.207, 0.185), smoothstep(0.22, 0.72, puff) * 0.55 + lit * 0.45);
	grey = mix(grey, vec3(0.47, 0.465, 0.43), smoothstep(0.62, 1.0, lit) * smoothstep(0.42, 0.75, puff) * 0.5);
	vec3 dim = vec3(dot(col, vec3(0.3, 0.55, 0.15))) * vec3(0.66, 0.65, 0.58);
	col = mix(col, mix(dim * 0.7, grey, 0.72), veil * mist);
	col = mix(col, grey, rim * 0.94);
	ALBEDO = col;
}
