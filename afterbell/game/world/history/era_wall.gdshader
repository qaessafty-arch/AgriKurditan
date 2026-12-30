// Walls, roofs and timber of the history chapters (EraMason). UV is in metres
// along the face. Vertex colour: the building's own tint, and in alpha how
// high above the ground the point is ((metres + 1) / 9), so that a wall is
// dirty at its foot wherever it stands.
shader_type spatial;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D arm_tex : filter_linear_mipmap, repeat_enable;
uniform sampler2D under_tex : source_color, filter_linear_mipmap, repeat_enable;   // the stone behind clay render
uniform sampler2D wear_tex : filter_linear_mipmap, repeat_enable;
uniform vec3 shade = vec3(1.0);
uniform vec3 under_shade = vec3(1.0);
uniform float metres = 2.2;
uniform float grey = 0.0;        // takes the photo's red out, 0 .. 1
uniform float worn = 0.0;        // render that has come away, 0 .. 1
uniform float relief = 1.0;
uniform float snow = 0.0;        // lying on what faces up
uniform bool timber = false;
global uniform float wetness;

varying float up;
varying float high;

vec3 stony(vec3 c, float k) {
	return mix(c, dot(c, vec3(0.33, 0.45, 0.22)) * vec3(1.14, 1.0, 0.82), k);
}

void vertex() {
	up = normalize(mat3(MODEL_MATRIX) * NORMAL).y;
	high = COLOR.a * 9.0 - 1.0;
}

void fragment() {
	// each building's own piece of the photo
	vec2 lay = UV + vec2(COLOR.g * 23.0, COLOR.b * 17.0);
	vec2 uv = lay / metres;
	vec3 arm = texture(arm_tex, uv).rgb;
	vec3 c = stony(texture(albedo_tex, uv).rgb, grey) * shade * COLOR.rgb;
	vec3 wear = texture(wear_tex, lay * vec2(0.11, 0.09)).rgb;
	float ao = arm.r;
	NORMAL_MAP = texture(normal_tex, uv).rgb;
	NORMAL_MAP_DEPTH = relief;
	c *= mix(0.80, 1.16, wear.r);
	if (worn > 0.0 && up < 0.7) {
		float gone = wear.r * 0.75 + worn * 0.4 + 0.22 * smoothstep(0.9, 0.0, high);
		float bare = smoothstep(0.985, 1.01, gone);
		float lip = smoothstep(0.93, 0.985, gone) * (1.0 - bare);
		vec3 stone = stony(texture(under_tex, lay / 2.2).rgb, 0.8) * under_shade * COLOR.rgb;
		c = mix(c * (1.0 - 0.32 * lip), stone, bare);
	}
	if (!timber) {
		// earth thrown up by rain, and damp drawn up out of the ground
		float foot = smoothstep(0.85, 0.05, high + (wear.r - 0.5) * 0.7) * (1.0 - step(0.7, up));
		c *= mix(vec3(1.0), vec3(0.60, 0.52, 0.43), foot);
		// and what runs down from the roof
		c *= mix(1.0, 0.80, smoothstep(0.55, 0.9, wear.g) * (1.0 - step(0.7, up)) * smoothstep(0.4, 1.8, high));
	}
	float lying = snow * smoothstep(0.55, 0.85, up);
	c = mix(c * mix(1.0, 0.66, wetness), vec3(0.74, 0.77, 0.82), lying);
	ALBEDO = c;
	AO = mix(ao, 1.0, lying);
	AO_LIGHT_AFFECT = 0.3;
	ROUGHNESS = clamp(arm.g - wetness * 0.3, 0.05, 1.0);
	SPECULAR = 0.3;
}
