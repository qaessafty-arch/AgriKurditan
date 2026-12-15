shader_type spatial;
// Faceted glowing crystal. The facets come from the mesh (flat normals per
// face); the shader adds a fresnel rim that makes the edges catch light,
// a dark core so the body reads as deep rather than painted, and a slow
// flicker of the glow. Each crystal flickers out of step with its
// neighbours, keyed by where it stands in the world.
render_mode blend_mix, cull_back, depth_draw_opaque, specular_schlick_ggx;

uniform vec4 color : source_color = vec4(0.5, 0.7, 1.0, 0.85);
uniform float energy = 1.8;
uniform float flicker = 0.3;

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	// one phase per metre-ish cell: a cluster shares it, the next differs
	float seed = floor(wpos.x * 0.8) * 12.9898 + floor(wpos.z * 0.8) * 78.233;
	float ph = fract(sin(seed) * 43758.5453) * 6.2831;
	float f = 1.0 - flicker * (0.5 + 0.5 * sin(TIME * 1.7 + ph)) * (0.7 + 0.3 * sin(TIME * 6.3 + ph * 2.0));
	float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float rim = pow(1.0 - facing, 2.5);
	ALBEDO = color.rgb * mix(0.35, 1.0, rim);
	ALPHA = clamp(color.a + rim * 0.4, 0.0, 1.0);
	ROUGHNESS = 0.06;
	METALLIC = 0.2;
	SPECULAR = 0.9;
	EMISSION = color.rgb * energy * f * (0.5 + 0.9 * rim);
}
