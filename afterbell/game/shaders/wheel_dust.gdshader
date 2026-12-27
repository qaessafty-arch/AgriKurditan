shader_type spatial;
// Dust, powder snow and spray behind a wheel: soft lumpy puffs that face
// the camera and are lit like the ground (dark at night, warm at dusk).
render_mode blend_mix, depth_draw_never, cull_disabled, shadows_disabled, specular_disabled, diffuse_lambert_wrap;
uniform sampler2D puff : source_color, filter_linear_mipmap, repeat_disable;
uniform float lift = 0.0;
uniform float thick = 1.0;
varying float near;

void vertex() {
	float a = INSTANCE_CUSTOM.x;
	mat4 face = mat4(normalize(INV_VIEW_MATRIX[0]), normalize(INV_VIEW_MATRIX[1]), normalize(INV_VIEW_MATRIX[2]), MODEL_MATRIX[3]);
	face = face * mat4(vec4(cos(a), -sin(a), 0.0, 0.0), vec4(sin(a), cos(a), 0.0, 0.0), vec4(0.0, 0.0, 1.0, 0.0), vec4(0.0, 0.0, 0.0, 1.0));
	face = face * mat4(vec4(length(MODEL_MATRIX[0].xyz), 0.0, 0.0, 0.0), vec4(0.0, length(MODEL_MATRIX[1].xyz), 0.0, 0.0), vec4(0.0, 0.0, 1.0, 0.0), vec4(0.0, 0.0, 0.0, 1.0));
	// it rests on the ground rather than being cut in two by it
	face[3].y += length(MODEL_MATRIX[1].xyz) * lift;
	MODELVIEW_MATRIX = VIEW_MATRIX * face;
	near = -(MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).z;
}

void fragment() {
	vec4 t = texture(puff, UV);
	vec2 d = UV * 2.0 - 1.0;
	// rounded towards the sky, so the top of a cloud is the bright side
	vec3 round_to = normalize(vec3(d.x * 0.7, -d.y * 0.7, 0.6));
	vec3 up = (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz;
	NORMAL = normalize(round_to * 0.5 + up);
	ALBEDO = COLOR.rgb * (0.80 + 0.35 * t.r);
	ALPHA = COLOR.a * t.a * thick * smoothstep(0.8, 3.5, near);
	ROUGHNESS = 1.0;
}
