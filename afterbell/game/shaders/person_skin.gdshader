shader_type spatial;
// A made face (player/face_kit.gd): one skin picture in the person's own tone,
// with hair on the skull, brows, beard and marks laid over it in their own
// colours, so nothing has to be painted for each person. The eyes stand at
// u + 2 in the mesh and the dark behind the lips at u = 4.
// Forward+ (Windows) lets a little light travel under the skin; the Mobile
// renderer has no such pass and draws it as before.
render_mode cull_back, sss_mode_skin;

uniform sampler2D skin : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D relief : hint_normal, filter_linear_mipmap, repeat_disable;
uniform sampler2D rough : filter_linear_mipmap, repeat_disable;
uniform sampler2D scalp : filter_linear_mipmap, repeat_disable;
uniform sampler2D beard : filter_linear_mipmap, repeat_disable;
uniform sampler2D brow : filter_linear_mipmap, repeat_disable;
uniform sampler2D marks : filter_linear_mipmap, repeat_disable;
uniform sampler2D eyes : filter_linear_mipmap, repeat_disable;
uniform vec4 beard_rect;      // where each picture lies on the face: x, y, 1 / width, 1 / height
uniform vec4 brow_rect;
uniform vec4 mark_rect;
uniform vec3 tone : source_color = vec3(0.7, 0.5, 0.4);
uniform vec3 hair : source_color = vec3(0.08, 0.06, 0.05);
uniform vec3 iris : source_color = vec3(0.3, 0.2, 0.12);
uniform float scalp_on = 0.0;
uniform float grey = 0.0;           // 1: hair that keeps some dark strands among the light
uniform vec3 mark_on = vec3(0.0);
uniform float beard_on = 0.0;
uniform float brow_on = 1.0;

const vec2 EYE_A = vec2(0.7065, 0.2975);      // the two irises in the eyes' picture
const vec2 EYE_B = vec2(0.2910, 0.7105);
const float EYE_R = 0.1135;
const float MIDDLE = 0.30;    // the skin pictures' own middle tone

// The Compatibility renderer hands colours over as they are on the screen and
// wants them back so; everything here is mixed as light.
vec3 as_light(vec3 c, bool screen) {
	return screen ? pow(c, vec3(2.2)) : c;
}

vec2 part(sampler2D from, vec2 uv, vec4 rect) {
	vec2 p = (uv - rect.xy) * rect.zw;
	vec2 inside = step(vec2(0.0), p) * step(p, vec2(1.0));
	vec2 t = texture(from, p).rg;
	return vec2(t.r * inside.x * inside.y, t.g);
}

// How light a hair is, from its place among the others.
float strand(float t) {
	return mix(0.35 + 1.5 * t, 0.16 + 1.05 * smoothstep(0.10, 0.62, t), grey);
}

void fragment() {
	vec3 own_tone = as_light(tone, OUTPUT_IS_SRGB);
	vec3 own_hair = as_light(hair, OUTPUT_IS_SRGB);
	vec3 own_iris = as_light(iris, OUTPUT_IS_SRGB);
	if (UV.x > 3.5) {
		ALBEDO = vec3(0.012, 0.004, 0.004);
		ROUGHNESS = 1.0;
		SPECULAR = 0.0;
	} else if (UV.x > 1.9) {
		vec2 p = UV - vec2(2.0, 0.0);
		vec3 e = texture(eyes, p).rgb;
		vec2 q = (p - (p.x > p.y ? EYE_A : EYE_B)) / EYE_R;
		float d = length(q);
		// threads from the pupil out, a paler ring round it, a dark edge, and the
		// shade of the lid and lashes over the upper half
		float a = atan(q.y, q.x);
		float thread = 0.82 + 0.18 * sin(a * 23.0 + 3.0 * sin(a * 7.0)) * sin(a * 41.0 + d * 4.0);
		vec3 ring = own_iris * thread * mix(1.20, 0.72, smoothstep(0.42, 0.85, d));
		ring *= 1.0 - 0.85 * smoothstep(0.76, 1.0, d);
		ring *= smoothstep(0.36, 0.44, d);
		float lid = 1.0 - 0.55 * smoothstep(0.05, -0.95, q.y);
		vec3 white = e.r * e.r * vec3(0.66, 0.60, 0.55) * (1.0 - 0.25 * smoothstep(1.35, 1.0, d));
		ALBEDO = mix(white, ring, e.g) * lid;
		ROUGHNESS = 0.12;
		SPECULAR = 0.5;
	} else {
		vec3 c = as_light(texture(skin, UV).rgb, OUTPUT_IS_SRGB) / MIDDLE * own_tone;
		float shine = texture(rough, UV).r;
		vec2 mp = (UV - mark_rect.xy) * mark_rect.zw;
		vec3 m = texture(marks, mp).rgb * mark_on * step(0.0, mp.x) * step(mp.x, 1.0) * step(0.0, mp.y) * step(mp.y, 1.0);
		c = mix(c, c * vec3(0.52, 0.40, 0.34), m.r);
		float scar = max(m.g, m.b);
		c = mix(c, c * vec3(1.12, 0.78, 0.74) + 0.015, scar);
		vec2 b = part(beard, UV, beard_rect);
		vec2 w = part(brow, UV, brow_rect);
		float bare = 1.0 - m.b;
		vec2 s = texture(scalp, UV).rg;
		float on_skull = s.r * scalp_on;
		c = mix(c, own_hair * strand(s.g) + 0.002, on_skull);
		c = mix(c, own_hair * strand(b.g) + 0.003, b.r * beard_on);
		c = mix(c, own_hair * strand(w.g) * mix(0.9, 0.72, grey) + 0.002, w.r * brow_on * bare);
		float cover = max(on_skull, max(b.r * beard_on, w.r * brow_on * bare));
		ALBEDO = c;
		// the hairs stand a little off the skin and shade each other
		float h = (s.g * on_skull + b.g * b.r * beard_on + 0.6 * w.g * w.r * bare) * 0.0011;
		vec3 dx = dFdx(VERTEX);
		vec3 dy = dFdy(VERTEX);
		vec3 e1 = cross(dy, NORMAL);
		vec3 e2 = cross(NORMAL, dx);
		float det = dot(dx, e1);
		NORMAL = normalize(abs(det) * NORMAL - sign(det) * (dFdx(h) * e1 + dFdy(h) * e2));
		ROUGHNESS = mix(shine - 0.08 * scar, 0.62, cover);
		SPECULAR = mix(0.4, 0.3, cover);
		NORMAL_MAP = texture(relief, UV).rgb;
		NORMAL_MAP_DEPTH = 1.0 - 0.6 * cover;
		SSS_STRENGTH = 0.22 * (1.0 - cover);
	}
	if (OUTPUT_IS_SRGB) {
		ALBEDO = pow(ALBEDO, vec3(0.4545));
	}
}
