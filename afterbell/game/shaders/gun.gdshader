shader_type spatial;
// A gun held a hand's breadth from the eye: its baked pictures (1k) with
// fine detail laid over them where they run out: pores and grain in wood,
// brush lines, scratches and pits in steel, a film of oil and dust. Reckoned
// in the gun's own space, so it is sharp however near, and faded out with
// distance, where it would only shimmer.
uniform sampler2D colour_map : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D arm_map : filter_linear_mipmap, hint_default_white;
uniform sampler2D normal_map : hint_normal, filter_linear_mipmap_anisotropic;
uniform float detail = 1.0;
uniform float dusty = 0.25;
global uniform float wetness;
varying vec3 at;
varying vec3 facing;

float hash(vec3 p) { p = fract(p * vec3(0.1031, 0.1030, 0.0973)); p += dot(p, p.yxz + 33.33); return fract((p.x + p.y) * p.z); }
float noise(vec3 x) {
	vec3 i = floor(x); vec3 f = fract(x); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1,0,0)), f.x), mix(hash(i + vec3(0,1,0)), hash(i + vec3(1,1,0)), f.x), f.y),
		mix(mix(hash(i + vec3(0,0,1)), hash(i + vec3(1,0,1)), f.x), mix(hash(i + vec3(0,1,1)), hash(i + vec3(1,1,1)), f.x), f.y), f.z);
}

void vertex() {
	at = VERTEX;
	facing = NORMAL;
}

void fragment() {
	vec3 c = texture(colour_map, UV).rgb;
	vec3 arm = texture(arm_map, UV).rgb;
	float rough = arm.g;
	float metal = arm.b;
	NORMAL_MAP = texture(normal_map, UV).rgb;
	NORMAL_MAP_DEPTH = 1.25;
	float near = detail * (1.0 - smoothstep(1.2, 4.0, -VERTEX.z));
	if (near > 0.01) {
		float wood = (1.0 - smoothstep(0.15, 0.4, metal)) * smoothstep(1.35, 1.9, c.r / max(c.b, 0.004)) * smoothstep(0.012, 0.03, c.r);
		// grain runs the length of the stock, wavering round its knots
		vec3 g = at * vec3(14.0, 330.0, 330.0);
		g.yz += 5.0 * (noise(at * vec3(9.0, 28.0, 28.0)) - 0.5);
		float line = noise(g);
		float pore = smoothstep(0.70, 0.86, noise(at * vec3(170.0, 1500.0, 1500.0)));
		float worn = noise(at * 34.0);
		vec3 w = c * (0.70 + 0.62 * line) * (1.0 - 0.45 * pore);
		w = mix(w, w * vec3(1.22, 1.12, 0.98), smoothstep(0.55, 0.8, worn) * 0.6);
		// steel: brushed along the barrel, scratched across, pitted
		float brush = noise(at * vec3(55.0, 2300.0, 2300.0));
		vec3 s = at * vec3(900.0, 120.0, 120.0) + vec3(at.y * 700.0, 0.0, 0.0);
		float scratch = smoothstep(0.80, 0.90, noise(s)) * smoothstep(0.45, 0.7, noise(at * 60.0));
		float pit = smoothstep(0.78, 0.9, noise(at * 1100.0));
		vec3 m = c * (0.86 + 0.28 * brush) + vec3(0.10, 0.098, 0.092) * scratch;
		m *= 1.0 - 0.35 * pit;
		float steel = smoothstep(0.35, 0.7, metal);
		c = mix(c, w, wood * near);
		c = mix(c, m, steel * near);
		rough += near * (wood * (0.16 * pore + 0.14 * (line - 0.5)) + steel * (0.18 * (brush - 0.5) + 0.12 * pit - 0.10 * scratch));
	}
	// dust lies in the corners and on what faces up
	float dirt = dusty * smoothstep(0.35, 0.9, (1.0 - arm.r) * 1.3 + max(facing.y, 0.0) * 0.30 + noise(at * 85.0) * 0.45);
	c = mix(c, vec3(0.30, 0.25, 0.18), dirt * 0.55);
	// rain: the wood goes dark, the steel wears a film
	c *= 1.0 - wetness * mix(0.26, 0.06, metal);
	rough = mix(rough, mix(0.42, 0.20, metal), wetness * 0.75);
	ALBEDO = c;
	AO = arm.r;
	AO_LIGHT_AFFECT = 0.25;
	ROUGHNESS = clamp(mix(rough, 0.95, dirt * 0.8), 0.12, 1.0);
	METALLIC = metal * (1.0 - dirt * 0.7);
	SPECULAR = 0.5;
}
