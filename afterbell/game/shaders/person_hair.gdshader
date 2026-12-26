shader_type spatial;
// Hair that stands on a made head (player/face_kit.gd). One grey picture of
// strands in the person's own colour: each strand catches the light by itself,
// and grey hair keeps some of its dark ones.
render_mode cull_disabled, alpha_to_coverage;

uniform sampler2D strands : filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec3 hair : source_color = vec3(0.08, 0.06, 0.05);
uniform float grey = 0.0;
// short hair, in layers (FaceKit._grown): COLOR.r is how high a layer lies, the
// picture holds cover, tone and how high each strand reaches
uniform bool grown = false;

vec3 as_light(vec3 c, bool screen) {
	return screen ? pow(c, vec3(2.2)) : c;
}

void fragment() {
	float facing = abs(dot(normalize(NORMAL), VIEW));
	vec4 s = texture(strands, UV);
	float t = s.g * s.g;      // about 0.30 in the middle
	float k = mix(0.12 + 2.9 * t, 0.16 + 1.10 * smoothstep(0.14, 0.42, t), grey);
	ALBEDO = as_light(hair, OUTPUT_IS_SRGB) * k + 0.0015;
	// the strands' own relief, from how the picture changes across the screen
	float h = t * 0.0011;
	vec3 dx = dFdx(VERTEX);
	vec3 dy = dFdy(VERTEX);
	vec3 a = cross(dy, NORMAL);
	vec3 b = cross(NORMAL, dx);
	float det = dot(dx, a);
	vec3 lean = sign(det) * (dFdx(h) * a + dFdy(h) * b);
	NORMAL = normalize(abs(det) * NORMAL - lean);
	ROUGHNESS = 0.56;
	SPECULAR = 0.34;
	ALPHA = s.a;
	if (grown) {
		// seen from the side the upper layers come apart: the lower ones end the head
		ALPHA = min(1.0, s.r * 1.4) * smoothstep(0.0, 0.12, facing - 0.65 * (COLOR.r - 0.3)) * smoothstep(COLOR.r - 0.12, COLOR.r + 0.06, s.b);
		ALBEDO *= mix(0.55, 1.9, COLOR.r);
		if (!FRONT_FACING) {
			ALPHA = 0.0;      // the far side's layers, seen past the edge of the head
		}
	}
	ALPHA_SCISSOR_THRESHOLD = 0.42;
	ALPHA_ANTIALIASING_EDGE = 0.55;
	ALPHA_TEXTURE_COORDINATE = UV * vec2(textureSize(strands, 0));
	if (OUTPUT_IS_SRGB) {
		ALBEDO = pow(ALBEDO, vec3(0.4545));
	}
}
