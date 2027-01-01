// The mountains' rock (F117, F119), shared by the ground (rojan_terrain) and the
// ledges over it (rojan_crag): both must be the same stone. RojanBeds.dress()
// fills these in.

// the beds: red pale or dark, green hard or soft, blue the joint under each
uniform sampler2D beds_map : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 crag_at = vec4(0.0, 0.0, -2.0, -1.0);    // the Cliff Country, driest of all: its middle, whole within z, gone at w
uniform vec4 beds_lie = vec4(0.16, -0.10, 45.0, 128.0); // how they lean, how far they are bent, their period

const vec3 LIMESTONE = vec3(0.350, 0.312, 0.248);
const vec3 MARL = vec3(0.165, 0.142, 0.108);
// the high north: hard grey dolomite, and the slate between its beds
const vec3 DOLOMITE = vec3(0.232, 0.232, 0.222);
const vec3 SLATE = vec3(0.098, 0.100, 0.100);
// the southern hills: sandstone and red silt
const vec3 SANDSTONE = vec3(0.318, 0.232, 0.150);
const vec3 SILT = vec3(0.172, 0.098, 0.062);
const vec3 IRON = vec3(0.255, 0.165, 0.092);

float crag_here(vec2 p) {
	return 1.0 - smoothstep(crag_at.z, crag_at.w, distance(p, crag_at.xy));
}

// How much of the northern (x) and the southern (y) stone a mountain is made of;
// the rest is limestone. `macro` bends the borders. RojanBeds.kind_at() is the same.
vec2 stone_kind(vec2 p, float macro) {
	float z = p.y + (macro - 0.5) * 900.0;
	return vec2(1.0 - smoothstep(-1700.0, -1000.0, z), smoothstep(1250.0, 1900.0, z));
}

// Where a point lies among the beds, 0..1 a period; `macro`: vnoise(p / 420).
float bed_place(vec3 p, float macro) {
	return (p.y + dot(p.xz, beds_lie.xy) + macro * beds_lie.z) / beds_lie.w;
}

// From far off the beds are not ruled lines: scree and scrub hide them in
// places, and air and distance take their edges.
vec3 seen_from(vec3 bed, float dist, float patches) {
	float gone = smoothstep(60.0, 480.0, dist) * mix(0.55, 1.0, smoothstep(0.30, 0.70, patches));
	return mix(bed, vec3(0.52, 0.35, 0.10), gone);
}

// The stone's colour from its bed, the photo's grain (1 is its mean) and two
// slow patches, 0..1: where iron has run and where water leaves its dark streaks.
vec3 stone(vec3 bed, vec2 kind, float grain, float iron, float streak) {
	vec3 pale = mix(mix(LIMESTONE, DOLOMITE, kind.x), SANDSTONE, kind.y);
	vec3 dark = mix(mix(MARL, SLATE, kind.x), SILT, kind.y);
	vec3 c = mix(dark, pale, bed.r);
	c = mix(c, IRON * (0.7 + bed.r * 0.6), smoothstep(0.60, 0.90, iron) * mix(0.5, 0.22, kind.x));
	c *= clamp(mix(1.0, grain, 0.55), 0.55, 1.4);
	c *= 1.0 - bed.b * 0.30;
	return c * mix(1.0, 0.72, smoothstep(0.62, 0.90, streak));
}
