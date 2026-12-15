shader_type spatial;
// Distant mountains on the horizon (quality milestone F). They sit far past
// the region fog's end, so they set their own haze: lit, flat-shaded rock
// with snow above snow_line, mixed toward the fog colour, which the region
// updates with the time of day.
render_mode cull_back;

uniform vec3 rock : source_color = vec3(0.3, 0.31, 0.3);
uniform vec3 snow : source_color = vec3(0.92, 0.94, 0.97);
uniform float snow_line = 38.0;
uniform vec3 haze : source_color = vec3(0.74, 0.8, 0.88);
uniform float haze_amount = 0.24;

varying float v_y;

void vertex() {
	v_y = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
}

void fragment() {
	float s = smoothstep(snow_line - 4.0, snow_line + 4.0, v_y + 6.0 * sin(v_y * 0.7));
	ALBEDO = mix(rock, snow, s);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	FOG = vec4(haze, haze_amount);
}
