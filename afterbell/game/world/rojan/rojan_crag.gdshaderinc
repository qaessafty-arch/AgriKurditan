// The ledges of the mountains (RojanCragMesh). Vertex colour: red the
// bed's tone, green how soft it is, blue how open to the sky, alpha 1 on a
// shelf's top and 0 on a face.
#include "res://world/rojan/rojan_rock.gdshaderinc"

uniform sampler2D cliff_alb : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D cliff_nor : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D bare_alb : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
#ifndef PHONE
uniform sampler2D cliff_arm : filter_linear_mipmap, repeat_enable;
#endif
uniform sampler2D noise_map : filter_linear, repeat_enable;
uniform sampler2D relief : filter_linear_mipmap, repeat_disable, hint_default_white;
uniform float map_size = 6144.0;
uniform vec2 sinks = vec2(100000.0, 200000.0);     // metres from the camera: begin to sink, all gone
global uniform float wetness;

varying vec3 wpos;
varying vec3 wnor;
varying float lit;

const vec3 LUM = vec3(0.3, 0.59, 0.11);
const float CLIFF_L = 0.1217;     // the two photos' mean light
const float BARE_L = 0.2110;

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = p - i;
	return textureLod(noise_map, (i + f * f * (3.0 - 2.0 * f) + 0.5) / 256.0, 0.0).r;
}

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnor = NORMAL;
	// towards the edge of the ledges' reach they sink into the slope, or the
	// squares they come in would show (the main camera's place, in the shadow's pass too)
	VERTEX.y -= 14.0 * smoothstep(sinks.x, sinks.y, distance(wpos.xz, MAIN_CAM_INV_VIEW_MATRIX[3].xz));
}

void fragment() {
	vec3 n = normalize(wnor);
	float dist = length(wpos - CAMERA_POSITION_WORLD);
	float far = smoothstep(60.0, 300.0, dist);
	float macro = vnoise(wpos.xz / 420.0);
	vec4 rel = texture(relief, wpos.xz / map_size + 0.5);
	lit = rel.b;

	// a face wears the cliff photo laid on from the side it looks to
	bool from_x = abs(n.x) > abs(n.z);
	vec2 side = from_x ? wpos.zy : wpos.xy;
	vec2 uv = side * 0.115;
	float grain = dot(texture(cliff_alb, uv).rgb, LUM) / CLIFF_L;
	float broad = dot(texture(cliff_alb, side * 0.031 + 0.37).rgb, LUM) / CLIFF_L;
	grain = mix(mix(1.0, grain, 0.85 * (1.0 - far)), broad, 0.22);
	vec3 bed = texture(beds_map, vec2(bed_place(wpos, macro), 0.5)).rgb;
	bed.rg = mix(bed.rg, COLOR.rg, 0.65);
	bed = seen_from(bed, dist, vnoise(wpos.xz / 27.0));
	float streak = vnoise(vec2(side.x * 0.30, wpos.y / 34.0));
	vec2 kind = stone_kind(wpos.xz, macro);
	vec3 face = stone(bed, kind, grain, macro * 0.6 + vnoise(side / 19.0) * 0.4, streak);

	// a shelf holds rubble and dust, and dry turf where it lies level
	float small_n = vnoise(wpos.xz / 1.9);
	float rubble = dot(texture(bare_alb, wpos.xz * 0.21).rgb, LUM) / BARE_L;
	vec3 shelf = mix(mix(mix(LIMESTONE, DOLOMITE, kind.x), SANDSTONE, kind.y), vec3(0.245, 0.210, 0.152), 0.45 + macro * 0.3) * mix(1.0, clamp(rubble, 0.4, 1.6), 0.8 * (1.0 - far * 0.7));
	vec3 turf = mix(vec3(0.150, 0.125, 0.062), vec3(0.098, 0.100, 0.046), small_n) * clamp(rubble, 0.5, 1.4);
	shelf = mix(shelf, turf, smoothstep(0.42, 0.62, vnoise(wpos.xz / 8.0) * 0.6 + small_n * 0.4) * smoothstep(0.86, 0.97, n.y) * 0.85);

	float top = COLOR.a * smoothstep(0.55, 0.8, n.y);
	vec3 alb = mix(face, shelf, top);
	alb *= mix(0.78, 1.10, macro);

	vec3 bump = texture(cliff_nor, uv).rgb * 2.0 - 1.0;
	float deep = 1.15 * (1.0 - far) * (1.0 - top * 0.8);
	vec3 across = from_x ? vec3(0.0, 0.0, 1.0) : vec3(1.0, 0.0, 0.0);
	n = normalize(n + (across * bump.x + vec3(0.0, 1.0, 0.0) * bump.y) * deep);
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);

	float rough = 0.93;
	float shade = COLOR.b;
#ifndef PHONE
	vec3 arm = texture(cliff_arm, uv).rgb;
	rough = mix(rough, clamp(arm.g + 0.12, 0.6, 1.0), (1.0 - top) * (1.0 - far));
	shade *= mix(1.0, arm.r, 0.7 * (1.0 - far) * (1.0 - top));
#endif
	alb *= 1.0 - 0.30 * wetness;
	ROUGHNESS = mix(rough, 0.45, wetness * (1.0 - top * 0.6));
	ALBEDO = alb * mix(0.62, 1.0, shade);
	SPECULAR = 0.28;
	AO = shade * mix(0.45, 1.0, smoothstep(0.35, 0.95, rel.a));
	AO_LIGHT_AFFECT = 0.25;
}

// as the ground is lit: the sun cut by the mountains' baked shadow
void light() {
	float sun = LIGHT_IS_DIRECTIONAL ? lit : 1.0;
	DIFFUSE_LIGHT += clamp(dot(NORMAL, LIGHT), 0.0, 1.0) * ATTENUATION * sun * LIGHT_COLOR / PI;
}
