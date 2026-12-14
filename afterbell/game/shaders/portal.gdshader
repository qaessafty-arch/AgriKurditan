shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_opaque, blend_mix;
// Swirling portal surface. The centre shows the destination reality
// (rendered by PortalView into view_tex, sampled in screen space), the rim
// swirls and distorts what is behind it.

uniform float open_amount : hint_range(0.0, 1.0) = 0.0;
uniform vec3 color_a : source_color = vec3(0.35, 0.85, 1.0);
uniform vec3 color_b : source_color = vec3(0.18, 0.2, 0.95);
uniform vec3 color_c : source_color = vec3(0.75, 0.45, 1.0);
uniform float has_view = 0.0;
uniform sampler2D view_tex : source_color, filter_linear;
uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;

float hash(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), u.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), u.x), u.y);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float radius = open_amount;
	if (r > radius || radius < 0.01) { discard; }
	float a = atan(p.y, p.x);
	float t = TIME;
	float swirl = a + t * 1.3 + 2.6 / (r + 0.25);
	float n1 = noise(vec2(swirl * 2.0, r * 6.0 - t * 2.0));
	float n2 = noise(vec2(swirl * 5.0 + 3.0, r * 14.0 - t * 3.5));
	float bands = smoothstep(0.45, 0.95, n1 * 0.6 + n2 * 0.5);
	float rn = r / max(radius, 0.001);
	float rim = smoothstep(0.72, 1.0, rn);
	float core = 1.0 - smoothstep(0.15, 0.78, rn);
	vec2 distort = vec2(cos(swirl), sin(swirl)) * 0.03 * (1.0 - core) * open_amount;
	vec3 behind = texture(screen_tex, SCREEN_UV + distort).rgb;
	vec3 dest = texture(view_tex, SCREEN_UV + distort * 0.5).rgb;
	vec3 inner = mix(behind * vec3(0.5, 0.7, 1.2), dest, has_view * core);
	vec3 energy = mix(color_b, color_a, bands);
	energy = mix(energy, color_c, n2 * 0.35);
	vec3 col = mix(inner, energy * 1.6, clamp(bands * (1.0 - core * has_view * 0.85) + rim, 0.0, 1.0));
	col += color_a * pow(rim, 3.0) * 3.0;
	ALBEDO = col;
	ALPHA = clamp(0.35 + rim + bands * 0.5 + core * has_view, 0.0, 1.0) * smoothstep(0.0, 0.2, open_amount);
}
