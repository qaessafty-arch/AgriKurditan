class_name RojanMoss
extends RefCounted
## Moss, on the bark, stones and dead wood of the slice's woods
## (RojanForest.STANDS) and nowhere else: on faces turned up or north, low on
## the trunks, and thickest where the photo is light, so it sits in patches.
## Worked out per corner; a pixel pays one mix. Which woods really carry moss
## is not reviewed (docs/claude/REALISM_AUDIT.md).

## The vertex half: `in_woods(world position)`, 0 outside, and
## `faces(world normal)`, 1 where moss likes to sit.
const VERTEX := """
varying float v_moss;
const vec3 WOODS[%d] = { %s };
float in_woods(vec3 p) {
	float here = 0.0;
	for (int i = 0; i < %d; i++) {
		here = max(here, 1.0 - smoothstep(WOODS[i].z * 0.9, WOODS[i].z * 1.1, distance(p.xz, WOODS[i].xy)));
	}
	return here;
}
float faces(vec3 n) {
	return clamp(n.y * 0.75 - n.z * 0.35 + 0.1, 0.0, 1.0);
}
"""
## The pixel half: colour `c` with moss over it.
const FRAGMENT := """
vec3 mossy(vec3 c, float amount) {
	float l = dot(c, vec3(0.3, 0.59, 0.11));
	return mix(c, vec3(0.115, 0.14, 0.05) * (0.45 + l * 2.2), smoothstep(0.42, 0.72, amount + (l - 0.2) * 0.6) * 0.85);
}
"""
## A photographed model as it was, with moss.
const MODEL := """
shader_type spatial;
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 tint : source_color = vec4(1.0);
uniform float trunk = 0.0;   // 1: a standing tree, green at the foot
// light trees this near are drawn in full by RojanNearTrees instead
uniform vec2 near_at = vec2(0.0);
uniform float near_r = 0.0;
%s
void vertex() {
	float f = faces(normalize(mat3(MODEL_MATRIX) * NORMAL));
	float foot = 1.0 - smoothstep(0.1, 1.9, VERTEX.y);
	v_moss = in_woods((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz) * mix(f, (0.38 + f * 0.6) * foot, trunk);
	if (near_r > 0.0 && distance(MODEL_MATRIX[3].xz, near_at) < near_r) { VERTEX = vec3(0.0); }
}
void fragment() {
	ALBEDO = mossy(texture(albedo_tex, UV).rgb * tint.rgb, v_moss);
	NORMAL_MAP = texture(normal_tex, UV).rgb;
	ROUGHNESS = 0.95;
}
"""


static func vertex_code() -> String:
	var list := PackedStringArray()
	for s: Array in RojanForest.STANDS:
		var c: Vector2 = s[0]
		list.append("vec3(%.1f, %.1f, %.1f)" % [c.x, c.y, s[1]])
	return VERTEX % [list.size(), ", ".join(list), list.size()]


static func model(albedo: Texture2D, normal: Texture2D, tint: Color, trunk := false) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = Shader.new()
	m.shader.code = MODEL % (vertex_code() + FRAGMENT)
	m.set_shader_parameter("albedo_tex", albedo)
	m.set_shader_parameter("normal_tex", normal)
	m.set_shader_parameter("tint", tint)
	m.set_shader_parameter("trunk", 1.0 if trunk else 0.0)
	return m
