// A gorge's ledges from afar (EraLedges past NEAR, and all of them on a
// phone). The Cliff Country's own shader lets go of its grain by 300 metres,
// for walls seen across a valley; a gorge is looked down into from half that,
// and was left with smooth grey slabs. This keeps the large things an eye
// still finds there: the joints between beds, cracks, and a broad grain.
// Vertex colour as in rojan_crag.gdshaderinc.
shader_type spatial;

#include "res://world/rojan/rojan_rock.gdshaderinc"

uniform sampler2D cliff_alb : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D noise_map : filter_linear, repeat_enable;
global uniform float wetness;

varying vec3 wpos;
varying vec3 wnor;

const vec3 LUM = vec3(0.3, 0.59, 0.11);
const float CLIFF_L = 0.1217;

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = p - i;
	return textureLod(noise_map, (i + f * f * (3.0 - 2.0 * f) + 0.5) / 256.0, 0.0).r;
}

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnor = NORMAL;
}

void fragment() {
	vec3 n = normalize(wnor);
	float dist = length(wpos - CAMERA_POSITION_WORLD);
	float macro = vnoise(wpos.xz / 420.0);
	vec2 side = abs(n.x) > abs(n.z) ? wpos.zy : wpos.xy;
	float broad = dot(texture(cliff_alb, side * 0.031 + 0.37).rgb, LUM) / CLIFF_L;
	float fine = dot(texture(cliff_alb, side * 0.09).rgb, LUM) / CLIFF_L;
	float grain = mix(1.0, broad, 0.55) * mix(1.0, fine, 0.45);

	vec3 bed = texture(beds_map, vec2(bed_place(wpos, macro), 0.5)).rgb;
	bed.rg = mix(bed.rg, COLOR.rg, 0.5);
	bed = seen_from(bed, dist * 0.35, vnoise(wpos.xz / 27.0));
	vec3 face = stone(bed, grain, macro * 0.6 + vnoise(side / 19.0) * 0.4, vnoise(vec2(side.x * 0.30, wpos.y / 34.0)));

	// joints: dark lines along the beds, a few metres apart and never quite level
	float high = wpos.y + (vnoise(side / 23.0) - 0.5) * 3.0;
	float soft = clamp(fwidth(high) * 1.2, 0.0, 1.2);
	float a = abs(fract(high / 2.7) - 0.5) * 2.7;
	float b = abs(fract(high / 7.3 + 0.3) - 0.5) * 7.3;
	float joint = (1.0 - smoothstep(0.10, 0.34 + soft, a)) * 0.42 * vnoise(vec2(side.x / 9.0, floor(high / 2.7 + 0.5)));
	joint = max(joint, (1.0 - smoothstep(0.16, 0.60 + soft, b)) * 0.48);
	float crack = smoothstep(0.66, 0.80, vnoise(vec2(side.x / 1.7, wpos.y / 15.0))) * 0.24;
	face *= (1.0 - joint) * (1.0 - crack);

	vec3 shelf = mix(LIMESTONE, vec3(0.245, 0.210, 0.152), 0.45 + macro * 0.3);
	vec3 turf = mix(vec3(0.150, 0.125, 0.062), vec3(0.098, 0.100, 0.046), vnoise(wpos.xz / 1.9));
	shelf = mix(shelf, turf, smoothstep(0.40, 0.60, vnoise(wpos.xz / 8.0)) * smoothstep(0.86, 0.97, n.y) * 0.85);

	vec3 alb = mix(face, shelf, COLOR.a * smoothstep(0.55, 0.8, n.y)) * mix(0.78, 1.10, macro);
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	alb *= 1.0 - 0.30 * wetness;
	ROUGHNESS = mix(0.93, 0.45, wetness * 0.5);
	// the open sky turns a shaded wall blue; the slopes about it throw back brown
	ALBEDO = as_lava(alb * vec3(1.14, 1.0, 0.80)) * mix(0.62, 1.0, COLOR.b);
	SPECULAR = 0.2;
	AO = COLOR.b;
	AO_LIGHT_AFFECT = 0.25;
}
