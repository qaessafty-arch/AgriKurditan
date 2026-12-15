shader_type spatial;
// The sea around an island (quality milestone F). The island's heights are
// baked into height_map, so the water knows its own depth: clear and
// turquoise over the shallows, deep blue and opaque further out (which also
// hides the edge of the terrain mesh), with a foam line that laps the
// shore. Two scrolling noise normals make the small waves; there is no
// vertex displacement and no depth texture read, to keep it mobile-cheap.
render_mode blend_mix, cull_back, depth_draw_opaque, specular_schlick_ggx, shadows_disabled;

uniform sampler2D height_map : filter_linear, repeat_disable;
uniform float map_size = 160.0;
uniform float floor_depth = -7.0;
uniform vec3 shallow : source_color = vec3(0.16, 0.6, 0.62);
uniform vec3 deep : source_color = vec3(0.04, 0.2, 0.36);
uniform sampler2D wave_nrm : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D foam_noise : filter_linear_mipmap, repeat_enable;
uniform float foam_width = 1.1;
global uniform float wetness;

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 uv = wpos.xz / map_size + 0.5;
	float g = floor_depth;
	if (uv.x > 0.0 && uv.y > 0.0 && uv.x < 1.0 && uv.y < 1.0) {
		g = texture(height_map, uv).r;
	}
	float depth = max(wpos.y - g, 0.0);
	float t = TIME * 0.025;
	vec3 n1 = texture(wave_nrm, wpos.xz * 0.035 + vec2(t, t * 0.6)).rgb;
	vec3 n2 = texture(wave_nrm, wpos.xz * 0.09 + vec2(-t * 0.8, t * 1.3)).rgb;
	NORMAL_MAP = normalize(n1 + n2 - 1.0) * 0.5 + 0.5;
	NORMAL_MAP_DEPTH = 0.7 + 0.5 * wetness;
	ALBEDO = mix(shallow, deep, smoothstep(0.0, 5.5, depth));
	// Foam: a band on the shore that breathes in and out like small waves.
	float lap = 0.18 * sin(TIME * 1.1 + wpos.x * 0.21 + wpos.z * 0.17);
	float band = 1.0 - smoothstep(0.0, foam_width, depth + lap);
	float fn = texture(foam_noise, wpos.xz * 0.12 + vec2(t * 2.0, 0.0)).r;
	float foam = band * smoothstep(0.3, 0.55, fn + band * 0.5);
	ALBEDO = mix(ALBEDO, vec3(0.92, 0.95, 0.95), foam * 0.85);
	ALPHA = max(mix(0.5, 1.0, smoothstep(0.0, 3.5, depth)), foam);
	ROUGHNESS = mix(0.05, 0.6, foam);
	SPECULAR = 0.55;
	METALLIC = 0.0;
}
