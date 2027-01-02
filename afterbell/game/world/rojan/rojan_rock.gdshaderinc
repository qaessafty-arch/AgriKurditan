// The Cliff Country's rock (F117), shared by the ground (rojan_terrain) and the
// ledges over it (rojan_crag): both must be the same stone. RojanBeds.dress()
// fills these in.

// the beds: red pale or dark, green hard or soft, blue the joint under each
uniform sampler2D beds_map : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 crag_at = vec4(0.0, 0.0, -2.0, -1.0);    // its middle, whole within z, gone at w
uniform vec4 beds_lie = vec4(0.16, -0.10, 45.0, 128.0); // how they lean, how far they are bent, their period

const vec3 LIMESTONE = vec3(0.350, 0.312, 0.248);
const vec3 MARL = vec3(0.165, 0.142, 0.108);
const vec3 IRON = vec3(0.255, 0.165, 0.092);

float crag_here(vec2 p) {
	return 1.0 - smoothstep(crag_at.z, crag_at.w, distance(p, crag_at.xy));
}

// Where a point lies among the beds, 0..1 a period; `macro`: vnoise(p / 420).
float bed_place(vec3 p, float macro) {
	return (p.y + dot(p.xz, beds_lie.xy) + macro * beds_lie.z) / beds_lie.w;
}

// From far off the beds are not ruled lines: scree and scrub hide them in
// places, and air and distance take their edges.
vec3 seen_from(vec3 bed, float dist, float patches) {
	float gone = smoothstep(80.0, 700.0, dist) * mix(0.35, 0.95, smoothstep(0.30, 0.70, patches));
	return mix(bed, vec3(0.62, 0.35, 0.10), gone);
}

// The stone's colour from its bed, the photo's grain (1 is its mean) and two
// slow patches, 0..1: where iron has run and where water leaves its dark streaks.
vec3 stone(vec3 bed, float grain, float iron, float streak) {
	vec3 c = mix(MARL, LIMESTONE, bed.r);
	c = mix(c, IRON * (0.7 + bed.r * 0.6), smoothstep(0.60, 0.90, iron) * 0.5);
	c *= clamp(mix(1.0, grain, 0.55), 0.55, 1.4);
	c *= 1.0 - bed.b * 0.30;
	return c * mix(1.0, 0.72, smoothstep(0.62, 0.90, streak));
}

// Black basalt in the same beds, for a history chapter's mountain of lava.
uniform float lava = 0.0;

vec3 as_lava(vec3 c) {
	return mix(c, vec3(0.088, 0.083, 0.080) * (0.35 + dot(c, vec3(0.3, 0.59, 0.11)) * 4.0), lava);
}
