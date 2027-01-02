shader_type spatial;
// A wood fire and its smoke (RojanFire). One upright quad each, turned to the
// camera about the up axis; the fire's place in the world is its phase, so no
// two flicker together. Unlit: fire is its own light, and smoke is given the
// sky's light by `lit`.
render_mode unshaded, cull_disabled, depth_draw_never, blend_premul_alpha, shadows_disabled;

uniform bool smoke = false;
uniform float strength = 1.0;       // rain and wind beat a fire down
uniform vec3 lit : source_color = vec3(0.6);
uniform vec2 blow = vec2(0.6, 0.2); // metres the top of the plume leans, x and z
uniform float reach = 300.0;        // where the plume is thinnest, m
varying flat float phase;
varying float far;

#include "res://world/rojan/fire.gdshaderinc"

void vertex() {
	vec3 origin = MODEL_MATRIX[3].xyz;
	phase = fract(origin.x * 0.137 + origin.z * 0.219);
	vec3 to_cam = CAMERA_POSITION_WORLD - origin;
	far = length(to_cam);
	vec3 side = normalize(cross(vec3(0.0, 1.0, 0.0), vec3(to_cam.x, 0.0, to_cam.z) + vec3(0.0001, 0.0, 0.0)));
	vec3 at = origin + side * VERTEX.x + vec3(0.0, VERTEX.y, 0.0);
	if (smoke) {
		float up = 1.0 - UV.y;
		at.xz += blow * up * up;
		at += side * (noise(vec2(TIME * 0.22 + phase * 9.0, up * 2.0 - TIME * 0.3)) - 0.5) * 1.6 * up;
	}
	VERTEX = (inverse(MODEL_MATRIX) * vec4(at, 1.0)).xyz;
}

void fragment() {
	float y = 1.0 - UV.y;
	float x = (UV.x - 0.5) * 2.0;
	if (smoke) {
		// a thin stem that widens and breaks up as it climbs
		float wide = mix(0.1, 0.92, pow(y, 0.7));
		float curl = fbm(vec2(x * 1.6 + phase * 13.0, y * 5.0 - TIME * 0.42));
		float puff = fbm(vec2(x * 3.4 - phase * 5.0, y * 10.0 - TIME * 0.62));
		float body = 1.0 - smoothstep(wide * 0.15, wide, abs(x + (curl - 0.5) * 0.7 * y));
		float a = body * smoothstep(0.2, 0.72, curl * 0.6 + puff * 0.4 + 0.12 * (1.0 - y));
		a *= smoothstep(0.0, 0.05, y) * pow(1.0 - y, 1.25);
		ALPHA = clamp(a * 0.62 * strength, 0.0, 1.0) * (1.0 - smoothstep(reach * 0.6, reach, far)) * smoothstep(0.6, 2.6, far);
		ALBEDO = lit * mix(0.78, 1.08, puff) * ALPHA;
	} else {
		vec4 f = flame(x, y, phase, strength, TIME);
		ALBEDO = f.rgb * 1.6;
		ALPHA = f.a;
	}
}
