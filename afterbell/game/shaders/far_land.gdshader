shader_type spatial;
// The other lands of the continent, seen from this one (Continent). A
// coarse terrain in each land's own colours (vertex colours), hazed by
// distance toward the fog colour, which the region updates with the time
// of day. Past the region fog's reach, so it sets its own haze.
render_mode cull_back;

uniform vec3 haze : source_color = vec3(0.74, 0.8, 0.88);
uniform float haze_near = 60.0;
uniform float haze_far = 420.0;
uniform float haze_max = 0.72;

varying float v_dist;

void vertex() {
	v_dist = length((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - CAMERA_POSITION_WORLD);
}

void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	FOG = vec4(haze, haze_max * smoothstep(haze_near, haze_far, v_dist));
}
