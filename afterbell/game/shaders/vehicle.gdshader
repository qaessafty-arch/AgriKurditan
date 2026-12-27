shader_type spatial;
// The off-roader's surfaces (F47): one flat colour each, the light in
// corners, dust and mud from the model's vertex colours (R light, G where
// dirt gathers, B inside the cabin). `mud` rises as it is driven off the
// road. Rain (`wetness`, shared with the ground and the walls) washes the
// dust thin, darkens what drinks it (cloth, wood, rubber's dirt), and stands
// on paint, glass and steel as a clear film with beads and runs. No textures.
uniform vec3 albedo : source_color = vec3(0.3);
uniform float roughness_base = 0.5;
uniform float metallic_base = 0.0;
uniform float coat = 0.0;
uniform float grain = 0.0;          // fine unevenness: rubber, cloth, plastic
uniform vec3 dust_colour : source_color = vec3(0.46, 0.38, 0.27);
uniform vec3 mud_colour : source_color = vec3(0.20, 0.145, 0.095);
uniform float dust = 0.55;
uniform float mud = 0.0;
uniform float snow = 0.0;          // driven in, it packs where dirt does and lies on what is level
uniform vec3 glow : source_color = vec3(0.0);
uniform float lit = 0.0;
// where the body was struck: the model's own space, and how deep it went in
uniform vec4 dents[8];
uniform int dented = 0;
instance uniform vec3 part = vec3(0.0);      // where this part hangs in the model
global uniform float wetness;
global uniform float rain_now;
varying vec3 at;
varying vec3 facing;
varying float up;          // how much it faces the sky, however the vehicle leans

float hash(vec3 p) { p = fract(p * 0.3183 + 0.1); p *= 17.0; return fract(p.x * p.y * p.z * (p.x + p.y + p.z)); }
float noise(vec3 x) {
	vec3 i = floor(x); vec3 f = fract(x); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1,0,0)), f.x), mix(hash(i + vec3(0,1,0)), hash(i + vec3(1,1,0)), f.x), f.y),
		mix(mix(hash(i + vec3(0,0,1)), hash(i + vec3(1,0,1)), f.x), mix(hash(i + vec3(0,1,1)), hash(i + vec3(1,1,1)), f.x), f.y), f.z);
}

void vertex() {
	at = VERTEX;
	if (dented > 0) {
		vec3 p = VERTEX + part;
		for (int i = 0; i < min(dented, 8); i++) {
			float k = 1.0 - smoothstep(0.05, 0.34 + dents[i].w * 2.2, distance(p, dents[i].xyz));
			if (k > 0.0) {
				vec3 in_way = normalize(vec3(0.0, 0.75, dents[i].z * 0.35) - dents[i].xyz);
				float crease = 0.62 + 0.76 * noise(p * 7.0 + dents[i].xyz * 3.0);
				VERTEX += in_way * dents[i].w * k * crease;
				NORMAL = normalize(NORMAL + (vec3(noise(p * 9.0), noise(p * 9.0 + 7.0), noise(p * 9.0 + 13.0)) - 0.5) * 1.5 * k);
			}
		}
	}
	facing = NORMAL;
	up = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz).y;
}

void fragment() {
	float ao = COLOR.r;
	float place = COLOR.g;
	float cabin = COLOR.b;
	float n = noise(at * 3.1) * 0.55 + noise(at * 11.0) * 0.30 + noise(at * 37.0) * 0.15;
	// dust washed into runs down the sides, and drops thrown up from the wheels
	float side = 1.0 - abs(facing.y);
	float runs = noise(vec3(at.x * 23.0, at.y * 1.3, at.z * 23.0)) * side;
	float drops = smoothstep(0.80, 0.90, noise(at * 58.0)) * smoothstep(0.25, 0.8, place) * (1.0 - cabin);
	n = clamp(n + (runs - 0.5 * side) * 0.45, 0.0, 1.0);
	float wet = wetness * (1.0 - cabin) * mix(0.55, 1.0, smoothstep(-0.4, 0.3, up));   // the underside stays drier
	float d = clamp((1.0 - 0.55 * wet) * place * 1.5 * dust * (0.35 + n * 1.3), 0.0, 0.85) * (1.0 - cabin * 0.8);
	float m = smoothstep(0.95 - mud * 0.95, 1.15 - mud * 0.80, place * 0.85 + n * 0.5) * step(0.01, mud) * (1.0 - cabin);
	m = max(m, drops * 0.7);
	float w = snow * smoothstep(0.35, 0.75, place * 0.75 * snow + max(facing.y, 0.0) * 0.45 + n * 0.45) * (1.0 - cabin);
	vec3 c = albedo * (0.94 + 0.12 * n);
	c = mix(c, c * 1.9 + vec3(0.010), cabin * 0.7);      // cabin plastics are greyer than the bumpers
	c = mix(c, dust_colour * (0.8 + 0.4 * n), d);
	c = mix(c, mud_colour * (0.75 + 0.5 * n), m);
	c = mix(c, vec3(0.80, 0.84, 0.90) * (0.88 + 0.12 * n), w);
	d = max(d, w);
	ALBEDO = c * mix(0.6, 1.0, ao);
	AO = ao;
	AO_LIGHT_AFFECT = 0.35;
	ROUGHNESS = clamp(mix(mix(roughness_base, 0.92, d), 0.62, m) + grain * (n - 0.5) * 0.3, 0.04, 1.0);
	METALLIC = metallic_base * (1.0 - max(d, m));
	CLEARCOAT = coat * (1.0 - max(d, m));
	CLEARCOAT_ROUGHNESS = 0.08;
	SPECULAR = 0.5;
	if (wet > 0.01) {
		float drinks = smoothstep(0.62, 0.95, roughness_base) * (1.0 - metallic_base);   // cloth, wood, rubber
		float soiled = clamp(max(d - w, m), 0.0, 1.0);
		ALBEDO *= 1.0 - wet * mix(0.10, 0.42, max(drinks, soiled));
		ROUGHNESS = mix(ROUGHNESS, mix(0.16, 0.55, max(drinks * 0.9, soiled * 0.45)), wet * (1.0 - w));
		CLEARCOAT = max(CLEARCOAT, wet * (1.0 - drinks) * (1.0 - w) * 0.8);
		float eye = length(VERTEX);
		if (eye < 14.0 && drinks < 0.5) {
			// beads stand while it rains and for a while after, then dry
			float near = (1.0 - smoothstep(7.0, 14.0, eye)) * wet * (1.0 - drinks) * (1.0 - w);
			float b = noise(at * 74.0) + 0.35 * runs * rain_now;
			float bead = smoothstep(0.66, 0.78, b) * near;
			vec3 slope = vec3(dFdx(b), dFdy(b), 0.0) * bead * 1.6;
			NORMAL = normalize(NORMAL - slope);
			ROUGHNESS = mix(ROUGHNESS, 0.06, bead);
		}
	}
	EMISSION = glow * lit;
}
