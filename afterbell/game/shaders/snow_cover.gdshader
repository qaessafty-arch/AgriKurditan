shader_type spatial;
// A second pass over built geometry (houses, walls, stones) that lays snow
// on whatever faces the sky: roofs, ledges and wall tops turn white while
// walls keep their own material. Used as next_pass on a region's built
// materials when the region lies under snow (global snow_cover). The pass
// draws the same triangles again, so it only needs depth_test with equal
// depth to land on them.
render_mode blend_mix, depth_draw_never, cull_back, diffuse_burley, specular_schlick_ggx;

global uniform float snow_cover;
uniform float threshold = 0.45;    // how flat a face must be to hold snow

varying vec3 w_nrm;
varying vec3 w_pos;

void vertex() {
	w_nrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	w_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float hash12(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	// a ragged edge where the snow thins toward the eaves
	float n = hash12(floor(w_pos.xz * 6.0)) * 0.18;
	float sn = snow_cover * smoothstep(threshold, threshold + 0.25, w_nrm.y + n - 0.09);
	ALBEDO = vec3(0.9, 0.93, 0.98);
	ROUGHNESS = 0.75;
	SPECULAR = 0.4;
	ALPHA = sn;
}
