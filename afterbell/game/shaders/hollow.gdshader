shader_type spatial;
render_mode cull_back;
// The Hollows: obsidian-dark bodies with a violet rim and drifting veins.
// flash: white hit flash. charge: telegraph glow before an attack.
// dissolve: 0..1 death dissolve (cut-out with glowing edges).

uniform vec3 base : source_color = vec3(0.015, 0.012, 0.03);
uniform vec3 rim : source_color = vec3(0.62, 0.36, 1.0);
uniform vec3 charge_color : source_color = vec3(1.0, 0.42, 0.25);
uniform float flash = 0.0;
uniform float charge = 0.0;
uniform float dissolve = 0.0;

float hash(vec3 p) { return fract(sin(dot(p, vec3(12.9898, 78.233, 37.719))) * 43758.5453); }
float noise(vec3 p) {
	vec3 i = floor(p), f = fract(p);
	vec3 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1,0,0)), u.x), mix(hash(i + vec3(0,1,0)), hash(i + vec3(1,1,0)), u.x), u.y),
		mix(mix(hash(i + vec3(0,0,1)), hash(i + vec3(1,0,1)), u.x), mix(hash(i + vec3(0,1,1)), hash(i + vec3(1,1,1)), u.x), u.y), u.z);
}

varying vec3 obj_pos;
void vertex() { obj_pos = VERTEX; }

void fragment() {
	float n = noise(obj_pos * 7.0 + vec3(0.0, TIME * 0.4, 0.0));
	if (dissolve > 0.0 && n < dissolve) { discard; }
	float edge = dissolve > 0.0 ? smoothstep(dissolve + 0.08, dissolve, n) : 0.0;
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.5);
	float vein = smoothstep(0.62, 0.7, noise(obj_pos * 4.0 - vec3(0.0, TIME * 0.25, 0.0)));
	ALBEDO = base;
	ROUGHNESS = 0.75;
	METALLIC = 0.0;
	SPECULAR = 0.12;
	vec3 e = rim * (fres * 1.3 + vein * 0.35);
	e = mix(e, charge_color * (0.8 + fres * 2.0), charge);
	e += vec3(flash) * 2.5 + rim * edge * 4.0;
	EMISSION = e;
}
