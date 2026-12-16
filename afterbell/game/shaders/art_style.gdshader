shader_type canvas_item;
// One full-screen pass that turns the rendered world into a chapter's art
// style. `mode` picks the style (ArtStyle.MODES); `accent` is the chapter
// colour; `strength` fades the effect (0 = untouched).

uniform sampler2D screen : hint_screen_texture, filter_linear_mipmap;
uniform int mode = 0;
uniform vec4 accent : source_color = vec4(0.85, 0.3, 0.25, 1.0);
uniform float strength : hint_range(0.0, 1.0) = 1.0;
uniform float pixel_rows = 150.0;

const int EDITORIAL = 0;
const int BRUTALISM = 1;
const int MINIMALISM = 2;
const int ART_DECO = 3;
const int PIXEL = 4;
const int MAXIMALISM = 5;
const int GLASS = 6;
const int UKIYO_E = 7;
const int CYBERPUNK = 8;
const int NOIR = 9;
const int POP_ART = 10;
const int MATRIX = 11;
const int GRADE = 12;

float luma(vec3 c) { return dot(c, vec3(0.299, 0.587, 0.114)); }

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

vec3 px(vec2 uv) { return textureLod(screen, uv, 0.0).rgb; }

// Luminance edge strength (Sobel on four neighbours), 0..1.
float edge(vec2 uv, vec2 step) {
	float l = luma(px(uv - vec2(step.x, 0.0)));
	float r = luma(px(uv + vec2(step.x, 0.0)));
	float u = luma(px(uv - vec2(0.0, step.y)));
	float d = luma(px(uv + vec2(0.0, step.y)));
	return clamp(length(vec2(r - l, d - u)) * 4.0, 0.0, 1.0);
}

vec3 posterize(vec3 c, float levels) { return floor(c * levels + 0.5) / levels; }

vec3 saturate_by(vec3 c, float s) { return mix(vec3(luma(c)), c, s); }

// Rotated dot screen: 1 inside a dot sized by `v` (0..1 ink coverage).
float halftone(vec2 frag, float v, float cell, float angle) {
	mat2 r = mat2(vec2(cos(angle), -sin(angle)), vec2(sin(angle), cos(angle)));
	vec2 p = r * frag / cell;
	vec2 f = fract(p) - 0.5;
	return step(length(f), sqrt(clamp(v, 0.0, 1.0)) * 0.62);
}

vec3 hue_of(vec3 c) {
	float mx = max(c.r, max(c.g, c.b));
	float mn = min(c.r, min(c.g, c.b));
	return (mx - mn) < 1e-4 ? vec3(0.0) : (c - mn) / (mx - mn);
}

float bayer4(vec2 p) {
	int x = int(mod(p.x, 4.0));
	int y = int(mod(p.y, 4.0));
	int i = x + y * 4;
	float m[16] = float[](0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0);
	return m[i] / 16.0 - 0.5;
}

// Falling glyph rain for the Matrix style: 0..1 brightness at `frag`.
float glyph_rain(vec2 frag, vec2 res, float t) {
	float cw = max(10.0, res.y / 48.0);
	vec2 cell = floor(frag / cw);
	vec2 in_cell = fract(frag / cw);
	float col = cell.x;
	float speed = 0.25 + hash(vec2(col, 7.0)) * 0.6;
	float rows = res.y / cw;
	float head = fract(t * speed * 0.35 + hash(vec2(col, 3.0))) * (rows + 18.0) - 9.0;
	float dist = head - cell.y;
	float trail = dist < 0.0 ? 0.0 : exp(-dist * 0.18) * step(dist, 26.0);
	vec2 g = floor(in_cell * 5.0);
	float bit = step(0.5, hash(g + cell * 5.0 + floor(t * (2.0 + hash(cell) * 6.0))));
	float inset = step(0.12, in_cell.x) * step(in_cell.x, 0.88) * step(0.1, in_cell.y) * step(in_cell.y, 0.9);
	return trail * bit * inset + (abs(dist) < 0.6 ? 0.6 * bit * inset : 0.0);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 res = 1.0 / SCREEN_PIXEL_SIZE;
	vec2 frag = uv * res;
	vec2 one = SCREEN_PIXEL_SIZE;
	vec3 src = px(uv);
	vec3 c = src;
	float g = hash(frag + fract(TIME) * 61.0);
	vec2 vc = uv - 0.5;
	float vig = 1.0 - dot(vc, vc) * 1.2;

	if (mode == EDITORIAL) {
		vec3 paper = vec3(0.95, 0.92, 0.84);
		vec3 ink = vec3(0.10, 0.11, 0.16);
		float l = luma(src);
		float e = edge(uv, one * 1.5);
		float shade = 1.0 - smoothstep(0.15, 0.75, l);
		float dots = halftone(frag, shade, 6.0, 0.785);
		c = mix(paper, ink, dots * 0.85);
		vec3 h = hue_of(src);
		float spot = smoothstep(0.35, 0.6, max(src.r - src.g, src.b - src.g) + 0.2 * (1.0 - l));
		c = mix(c, accent.rgb * (0.6 + 0.4 * l), spot * 0.35 * dots + 0.0 * h.r);
		c = mix(c, ink, smoothstep(0.25, 0.6, e));
		c *= 0.94 + 0.06 * g;
	} else if (mode == BRUTALISM) {
		float l = luma(src);
		l = pow(clamp((l - 0.08) * 1.35, 0.0, 1.0), 1.15);
		l = floor(l * 5.0 + 0.5) / 5.0;
		vec3 concrete = mix(vec3(0.16, 0.16, 0.17), vec3(0.86, 0.84, 0.80), l);
		float pits = step(0.985, hash(floor(frag / 2.0)));
		concrete *= 0.88 + 0.12 * g - pits * 0.25;
		float warm = smoothstep(0.25, 0.55, src.r - src.b);
		c = mix(concrete, accent.rgb * (0.4 + 0.8 * l), warm * 0.6);
		c = mix(c, vec3(0.05), smoothstep(0.3, 0.7, edge(uv, one * 2.0)));
		c *= vig;
	} else if (mode == MINIMALISM) {
		vec3 s = saturate_by(src, 0.25);
		s = posterize(pow(s, vec3(0.7)), 4.0);
		float l = luma(s);
		c = mix(vec3(0.93, 0.93, 0.91), vec3(0.22, 0.23, 0.26), 1.0 - smoothstep(0.2, 0.95, l));
		float keep = smoothstep(0.25, 0.5, length(src - vec3(luma(src))) * 2.0);
		c = mix(c, accent.rgb, keep * 0.75);
	} else if (mode == ART_DECO) {
		float l = luma(src);
		vec3 black = vec3(0.03, 0.03, 0.04);
		vec3 gold = vec3(0.83, 0.63, 0.25);
		vec3 cream = vec3(0.98, 0.92, 0.75);
		c = l < 0.5 ? mix(black, gold, smoothstep(0.08, 0.5, l)) : mix(gold, cream, smoothstep(0.5, 0.95, l));
		c = floor(c * 6.0) / 6.0 + 0.04;
		float e = edge(uv, one * 1.3);
		c = mix(c, gold * 1.3, smoothstep(0.2, 0.5, e));
		vec2 sun = vec2(0.5, -0.15);
		vec2 d = uv - sun;
		float rays = step(0.82, abs(sin(atan(d.y, d.x) * 28.0))) * smoothstep(1.2, 0.2, length(d));
		c += gold * rays * 0.08 * (1.0 - l);
		c *= vig;
	} else if (mode == PIXEL) {
		float rows = pixel_rows;
		vec2 grid = vec2(rows * res.x / res.y, rows);
		vec2 cell = floor(uv * grid);
		vec3 p = px((cell + 0.5) / grid);
		p = saturate_by(p, 1.25);
		p += bayer4(cell) * 0.16;
		c = posterize(clamp(p, 0.0, 1.0), 4.0);
		vec2 f = fract(uv * grid);
		c *= 0.92 + 0.08 * step(0.08, min(f.x, f.y));
	} else if (mode == MAXIMALISM) {
		vec3 s = saturate_by(src, 1.9);
		s = pow(clamp(s, 0.0, 1.0), vec3(0.85));
		vec2 q = (uv - 0.5) * vec2(res.x / res.y, 1.0);
		float r = length(q);
		float a = atan(q.y, q.x);
		float orn = sin(a * 12.0 + r * 40.0 - TIME * 0.6) * sin(r * 70.0 - a * 6.0);
		float flat_area = 1.0 - edge(uv, one * 2.0);
		c = s + vec3(0.9, 0.55, 0.2) * smoothstep(0.7, 1.0, orn) * 0.18 * flat_area;
		c = mix(c, vec3(1.0, 0.82, 0.35), smoothstep(0.35, 0.7, edge(uv, one)) * 0.5);
		c = mix(c, c * vec3(1.15, 0.9, 1.2), 0.5 + 0.5 * sin(uv.x * 9.0 + uv.y * 7.0 + TIME * 0.3));
	} else if (mode == GLASS) {
		vec3 blur = vec3(0.0);
		float tot = 0.0;
		for (int i = -2; i <= 2; i++) {
			for (int j = -2; j <= 2; j++) {
				float w = 1.0 / (1.0 + float(i * i + j * j));
				blur += textureLod(screen, uv + vec2(float(i), float(j)) * one * 3.0, 1.5).rgb * w;
				tot += w;
			}
		}
		blur /= tot;
		vec2 tile = fract(uv * vec2(6.0 * res.x / res.y, 6.0));
		float pane = smoothstep(0.0, 0.02, tile.x) * smoothstep(0.0, 0.02, tile.y);
		vec3 frost = mix(blur, vec3(0.92, 0.95, 1.0), 0.28);
		frost = mix(frost, saturate_by(frost, 1.25) + vec3(0.05, 0.02, 0.08), 0.5);
		float center = smoothstep(0.55, 0.15, length(vc * vec2(1.2, 1.6)));
		c = mix(frost, src * 1.05 + 0.04, center);
		c += (1.0 - pane) * 0.12;
		c += smoothstep(0.985, 1.0, sin((uv.x + uv.y) * 14.0 - TIME * 0.4)) * 0.06;
	} else if (mode == UKIYO_E) {
		vec3 indigo = vec3(0.13, 0.22, 0.40);
		vec3 verm = vec3(0.80, 0.27, 0.18);
		vec3 paper = vec3(0.93, 0.87, 0.74);
		vec3 moss = vec3(0.45, 0.50, 0.33);
		float l = luma(src);
		float lv = floor(l * 4.0 + 0.5) / 4.0;
		vec3 base = mix(indigo, paper, lv);
		float warm = smoothstep(0.05, 0.3, src.r - src.b);
		float green = smoothstep(0.03, 0.2, src.g - max(src.r, src.b));
		c = mix(base, mix(verm, paper, lv * 0.6), warm * 0.8);
		c = mix(c, mix(moss, paper, lv * 0.5), green * 0.7);
		float fibre = hash(floor(frag / vec2(1.0, 7.0))) * 0.06;
		c *= 0.95 + fibre;
		c = mix(c, vec3(0.08, 0.07, 0.08), smoothstep(0.22, 0.5, edge(uv, one * 1.6)));
	} else if (mode == CYBERPUNK) {
		float ca = 2.5;
		vec3 split = vec3(px(uv + vec2(one.x * ca, 0.0)).r, src.g, px(uv - vec2(one.x * ca, 0.0)).b);
		float l = luma(split);
		vec3 deep = vec3(0.06, 0.02, 0.14);
		vec3 mag = vec3(1.0, 0.16, 0.6);
		vec3 cy = vec3(0.1, 0.95, 1.0);
		vec3 h = hue_of(split);
		vec3 neon = mix(mag, cy, smoothstep(0.3, 0.7, h.b + h.g * 0.5 - h.r * 0.5));
		c = mix(deep, neon, smoothstep(0.12, 0.85, l));
		c = mix(c, vec3(1.0, 0.95, 1.0), smoothstep(0.85, 1.0, l));
		c += cy * smoothstep(0.25, 0.6, edge(uv, one)) * 0.8;
		c *= 0.86 + 0.14 * step(0.5, fract(frag.y * 0.5));
		c *= vig;
	} else if (mode == NOIR) {
		float l = luma(src);
		l = smoothstep(0.08, 0.8, l);
		l = pow(l, 1.3);
		c = vec3(l) * vec3(1.0, 0.98, 0.95);
		float red = smoothstep(0.18, 0.4, src.r - max(src.g, src.b));
		c = mix(c, vec3(0.85, 0.08, 0.06) * (0.5 + l), red);
		c += (g - 0.5) * 0.09;
		c *= mix(0.35, 1.0, clamp(vig * 1.1, 0.0, 1.0));
	} else if (mode == POP_ART) {
		vec3 s = clamp(saturate_by(src, 1.6) * 1.1, 0.0, 1.0);
		vec3 flat_c = posterize(s, 2.0);
		vec3 cmy = 1.0 - s;
		float dc = halftone(frag, cmy.r * 0.8, 7.0, 0.26);
		float dm = halftone(frag, cmy.g * 0.8, 7.0, 1.31);
		float dy = halftone(frag, cmy.b * 0.8, 7.0, 0.0);
		vec3 dots = vec3(1.0) - vec3(dc, 0.0, 0.0) * vec3(1.0, 0.0, 0.0) - vec3(0.0, dm, 0.0) - vec3(0.0, 0.0, dy);
		c = mix(flat_c, flat_c * dots, 0.55);
		c = mix(c, vec3(0.04), smoothstep(0.2, 0.45, edge(uv, one * 2.0)));
	} else if (mode == MATRIX) {
		float l = luma(src);
		vec3 green = vec3(0.1, 1.0, 0.35);
		c = green * pow(l, 1.2) * 0.85;
		c += green * smoothstep(0.2, 0.5, edge(uv, one)) * 0.6;
		c += green * glyph_rain(frag, res, TIME) * 0.55;
		c *= 0.9 + 0.1 * step(0.5, fract(frag.y * 0.33));
		c *= vig;
	} else if (mode == GRADE) {
		// The default look: one art bible, with only a light chapter grade.
		float l = luma(src);
		c = mix(src, src * mix(accent.rgb, vec3(1.0), 0.55), (1.0 - l) * 0.35);
		c = (c - 0.5) * 1.04 + 0.5;
		c *= 0.97 + 0.03 * vig;
	}
	COLOR = vec4(mix(src, c, strength), 1.0);
}
