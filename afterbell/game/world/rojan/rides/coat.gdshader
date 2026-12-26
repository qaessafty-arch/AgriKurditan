shader_type spatial;
// A horse's coat: the painted hide with short hair laid over it. The strands
// fade into the hide with distance (their small mips are flat), so from far
// off nothing is there to shimmer.
render_mode diffuse_burley;

uniform sampler2D hide : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D orm : filter_linear_mipmap;
uniform sampler2D shape : hint_normal, filter_linear_mipmap;
uniform sampler2D strands : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 tint = vec3(1.0);
uniform float tiles = 14.0;          // of a quarter metre, across the picture

void fragment() {
	vec3 o = texture(orm, UV).rgb;
	vec3 s = texture(strands, UV * tiles).rgb;
	vec3 wide = texture(strands, UV * tiles * 0.27).rgb;
	float hair = 1.0 - o.b;           // not on the buckles
	vec3 c = texture(hide, UV).rgb * tint;
	float light = 1.0 + ((s.b - 0.5) * 2.8 + (wide.b - 0.5) * 2.0) * hair;
	ALBEDO = c * light;
	vec3 n = texture(shape, UV).rgb;
	n.xy += (s.xy - 0.5) * 0.9 * hair;
	NORMAL_MAP = n;
	NORMAL_MAP_DEPTH = 1.35;
	AO = o.r;
	ROUGHNESS = clamp(o.g - (s.b - 0.5) * 0.35 * hair, 0.3, 1.0);
	METALLIC = o.b;
	SPECULAR = 0.2;
	// light caught in the tips where the hide turns away
	RIM = 0.22 * hair;
	RIM_TINT = 0.75;
}
