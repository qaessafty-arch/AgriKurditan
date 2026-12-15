shader_type spatial;
// Island ground: grass tinted by the vertex colour (green/dry variation),
// rock on steep slopes and grained sand at the shore. The blend weights come
// from the mesh (UV2.x rock, UV2.y sand), so the shader does no height or
// slope work of its own. Sand darkens where it is wet, just above the sea.
render_mode cull_back;

uniform sampler2D grass_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grass_nrm : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D rock_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock_nrm : hint_normal, filter_linear_mipmap, repeat_enable;
uniform vec3 rock_tint : source_color = vec3(0.7, 0.68, 0.64);
uniform vec3 sand_tint : source_color = vec3(0.92, 0.85, 0.66);
uniform float sea_level = 0.0;
uniform float wet_band = 0.55;

varying float v_height;

void vertex() {
	v_height = VERTEX.y;
}

void fragment() {
	float rw = clamp(UV2.x, 0.0, 1.0);
	float sw = clamp(UV2.y, 0.0, 1.0);
	vec3 g = texture(grass_tex, UV).rgb * COLOR.rgb;
	vec3 r = texture(rock_tex, UV * 0.6).rgb * rock_tint * 1.35;
	float grain = dot(texture(rock_tex, UV * 2.7).rgb, vec3(0.333));
	vec3 s = sand_tint * (0.78 + 0.45 * grain);
	float wet = 1.0 - smoothstep(sea_level, sea_level + wet_band, v_height);
	s *= mix(1.0, 0.68, wet);
	ALBEDO = mix(mix(g, r, rw), s, sw);
	vec3 n = mix(texture(grass_nrm, UV).rgb, texture(rock_nrm, UV * 0.6).rgb, rw);
	NORMAL_MAP = mix(n, vec3(0.5, 0.5, 1.0), sw * 0.7);
	ROUGHNESS = mix(0.95, 0.55, wet * sw);
	SPECULAR = mix(0.3, 0.5, wet * sw);
}
