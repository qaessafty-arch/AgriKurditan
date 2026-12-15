shader_type spatial;
render_mode cull_back;
// The Hollows over their own outfit texture, in one pass: the outfit is
// darkened and cooled (`tint`) so faces, hoods and gear stay readable, with
// a coloured rim and slow veins on top. `charge` is the attack telegraph: it
// turns the rim to the charge colour and pulses faster toward the strike,
// instead of filling the whole body. `flash` is the hit flash; `dissolve`
// the death and cloak cut-out with glowing edges. Same parameter names as
// hollow.gdshader, which constructs still use.

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform bool has_tex = true;
uniform vec3 tint : source_color = vec3(0.3, 0.27, 0.4);
uniform vec3 base : source_color = vec3(0.015, 0.012, 0.03);
uniform vec3 rim : source_color = vec3(0.62, 0.36, 1.0);
uniform vec3 charge_color : source_color = vec3(1.0, 0.42, 0.25);
uniform float flash = 0.0;
uniform float charge = 0.0;
uniform float dissolve = 0.0;
uniform float guard = 0.0;                     // raised guard: steady ice-blue rim
uniform vec3 guard_color : source_color = vec3(0.55, 0.85, 1.0);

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
	float nv = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float fres = pow(1.0 - nv, 2.2);
	float vein = smoothstep(0.62, 0.7, noise(obj_pos * 4.0 - vec3(0.0, TIME * 0.25, 0.0)));
	ALBEDO = has_tex ? texture(albedo_tex, UV).rgb * tint : base;
	ROUGHNESS = 0.8;
	SPECULAR = 0.2;
	vec3 e = rim * (fres * 1.35 + vein * 0.3 + 0.03);
	float pulse = 0.65 + 0.35 * sin(TIME * (7.0 + charge * 16.0));
	float rim_c = pow(1.0 - nv, mix(2.6, 1.9, charge));
	e = mix(e, charge_color * rim_c * (1.4 + 2.2 * charge) * pulse, smoothstep(0.0, 0.25, charge));
	e = mix(e, guard_color * (fres * 2.0 + 0.05), guard);
	e += vec3(flash) * 2.0 + rim * edge * 4.0;
	EMISSION = e;
}
