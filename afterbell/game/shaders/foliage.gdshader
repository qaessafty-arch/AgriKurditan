shader_type spatial;
// Vegetation with wind. One shader for trees, bushes, ferns, flowers and
// grass from the CC0 nature kit: the texture and alpha come from the kit's
// own material, and every vertex sways by its height above the mesh base,
// so a trunk's foot stays planted while the crown moves. Bark and leaves of
// the same tree get the same offset, so they never tear apart.
render_mode cull_disabled, depth_draw_opaque;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform vec4 tint : source_color = vec4(1.0);
uniform float alpha_cut = 0.5;
uniform float height = 6.0;          // mesh height, for the sway weight
uniform float sway = 0.25;           // metres of crown movement at full wind
uniform float flutter = 0.04;        // fast leaf shiver
uniform float wind = 1.0;            // 0 calm .. 1 breeze .. 2 storm
uniform vec2 wind_dir = vec2(0.8, 0.6);
uniform float roughness_v = 0.92;
uniform bool instance_tint = true;   // false on bark: per-tree colour is for leaves
uniform float bend = 0.0;            // metres a body or blast pushes the top aside
global uniform float wetness;
global uniform float snow_cover;   // snow settles on what faces the sky
// Bodies and blasts that push plants aside (world/physics/world_reactions.gd):
// xyz position, w radius; strengths in bend_s0 (bodies) and bend_s1 (blasts).
global uniform vec4 bend_p0;
global uniform vec4 bend_p1;
global uniform vec4 bend_p2;
global uniform vec4 bend_p3;
global uniform vec4 bend_p4;
global uniform vec4 bend_p5;
global uniform vec4 bend_p6;
global uniform vec4 bend_p7;
global uniform vec4 bend_s0;
global uniform vec4 bend_s1;

// Push away from one source, strongest inside half its radius, fading to
// nothing at the edge and for vertices well above or below it.
vec3 bend_from(vec4 src, float str, vec3 wp) {
	vec2 d = wp.xz - src.xz;
	float dist = length(d);
	float r = max(src.w, 0.1);
	float k = str * (1.0 - smoothstep(r * 0.45, r, dist));
	k *= 1.0 - smoothstep(r * 0.5 + 1.0, r + 2.0, abs(wp.y - src.y));
	vec2 dir = dist > 0.001 ? d / dist : vec2(0.0);
	return vec3(dir.x, -0.55, dir.y) * k;
}

// Per-instance tint (MultiMesh custom data), so variants share one draw.
varying vec3 v_tint;

void vertex() {
	v_tint = (instance_tint && INSTANCE_CUSTOM.a > 0.0) ? INSTANCE_CUSTOM.rgb : vec3(1.0);
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float h = clamp(VERTEX.y / max(height, 0.01), 0.0, 1.4);
	float w = h * h * sway * wind;
	float t = TIME * (0.9 + 0.5 * wind) + wp.x * 0.13 + wp.z * 0.11;
	float gust = sin(t) * 0.55 + sin(t * 2.31 + 1.7) * 0.2 + 0.45;
	vec3 off = vec3(wind_dir.x, 0.0, wind_dir.y) * gust * w;
	float sh = sin(TIME * 7.0 + wp.x * 2.7 + wp.z * 3.1 + VERTEX.x * 4.0) * flutter * h * wind;
	off += vec3(sh, sh * 0.5, -sh);
	// Bodies and blasts. The strengths are uniforms, so the branch is the
	// same for every vertex and skips all of it when nothing is near.
	if (bend > 0.0 && dot(bend_s0, vec4(1.0)) + dot(bend_s1, vec4(1.0)) > 0.001) {
		vec3 bd = bend_from(bend_p0, bend_s0.x, wp) + bend_from(bend_p1, bend_s0.y, wp)
			+ bend_from(bend_p2, bend_s0.z, wp) + bend_from(bend_p3, bend_s0.w, wp)
			+ bend_from(bend_p4, bend_s1.x, wp) + bend_from(bend_p5, bend_s1.y, wp)
			+ bend_from(bend_p6, bend_s1.z, wp) + bend_from(bend_p7, bend_s1.w, wp);
		float bl = length(bd.xz);
		if (bl > 1.0) { bd /= bl; }     // overlapping sources do not add up past full
		off += bd * bend * clamp(VERTEX.y / max(height, 0.01), 0.0, 1.2);
	}
	// World offset to local space: the instance basis is a rotation times a
	// uniform scale, so its inverse is the transpose over the scale squared.
	mat3 b = mat3(MODEL_MATRIX);
	float s2 = max(dot(b[0], b[0]), 1e-4);
	VERTEX += transpose(b) * off / s2;
}

void fragment() {
	vec4 c = texture(albedo_tex, UV);
	// Rain (milestone F) darkens leaves and bark and makes them glisten.
	ALBEDO = c.rgb * tint.rgb * v_tint * mix(1.0, 0.72, wetness);
	if (snow_cover > 0.001) {
		// Snow on needles, leaves and rocks: on the parts that face up.
		float up = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y;
		float sn = snow_cover * smoothstep(0.05, 0.55, up) * 0.85;
		ALBEDO = mix(ALBEDO, vec3(0.9, 0.93, 0.98), sn);
	}
	ALPHA = c.a;
	ALPHA_SCISSOR_THRESHOLD = alpha_cut;
	ROUGHNESS = mix(roughness_v, 0.42, wetness);
	SPECULAR = mix(0.25, 0.5, wetness);
	// Leaves lit from behind glow a little instead of going black.
	BACKLIGHT = vec3(0.18, 0.2, 0.1) * tint.rgb;
}
