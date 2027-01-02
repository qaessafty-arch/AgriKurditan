shader_type spatial;
render_mode cull_back;
// Rojan's built surfaces: stone, clay render, blocks, earth roofs, timber.
//
// Shapes come from RojanHouse's builder. A vertex's alpha says what it is:
//   walls   above 0.75 left as it is; below, a wall that may be bent out of
//           true, and twice the alpha is how near it is to the eaves
//   timber  1 grain runs up, 0.9 grain runs across; below 0.75 a window's
//           pane, and twice the alpha is how bright its room is at night
// The texture is laid along each face, so it costs one read where the old
// world-space mapping took three.

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D arm_tex : filter_linear_mipmap, repeat_enable;
uniform sampler2D under_tex : source_color, filter_linear_mipmap, repeat_enable;   // the stone beneath render
uniform sampler2D wear_tex : filter_linear_mipmap, repeat_enable;                  // build_wall_wear.py
uniform vec3 shade = vec3(1.0);
uniform vec3 under_shade = vec3(1.0);
uniform float metres = 2.2;         // one tile
uniform float bend = 0.03;          // how far walls stray from true, m
uniform float worn = 0.0;           // clay render that has come away, 0 .. 1
uniform float even = 0.0;           // evens the photo's own colours out, 0 .. 1
uniform vec3 mean = vec3(0.3);      // the photo's mean colour, for `even`
uniform float relief = 1.0;
uniform float grey = 0.0;           // takes the photo's red out of the stone, 0 .. 1
uniform float smooth_sides = 0.0;   // earth packed and rendered at a roof's edge, 0 .. 1
uniform bool lined = false;         // `under_tex` is the clay the inside is rendered in
uniform vec3 lining = vec3(1.0);
uniform bool timber = false;
uniform float night = 0.0;
global uniform float wetness;
// half the house's width and depth, its wall height, the corners' radius
instance uniform vec4 house = vec4(0.0);

#include "res://shaders/mountain_sun.gdshaderinc"

varying vec3 at;
varying vec2 lay;
varying float face_up;
varying vec3 flat_n;                 // the wall's own way out, before a corner rounds it
varying vec3 flat_t;
varying float v_sun;                 // 0 while a mountain stands before the sun
varying float outside;               // a ledge outside the walls: the lamp indoors does not reach it

vec2 stray(vec3 p) {
	return vec2(sin(p.y * 1.9 + p.z * 1.3 + p.x * 0.35) + 0.6 * sin(p.z * 2.9 - p.y * 1.1),
		sin(p.y * 1.7 + p.x * 1.4 + p.z * 0.3) + 0.6 * sin(p.x * 3.1 + p.y * 0.9));
}

// limestone: its own light and dark, most of the red gone
vec3 stony(vec3 c, float k) {
	return mix(c, dot(c, vec3(0.33, 0.45, 0.22)) * vec3(1.13, 1.0, 0.83), k);
}

void vertex() {
	v_sun = sun_lit((MODEL_MATRIX * vec4(VERTEX, 1.0)).xz);
	at = VERTEX;
	vec3 n = NORMAL;
	face_up = abs(n.y);
	vec2 beyond = abs(VERTEX.xz) - house.xy;
	outside = house.z > 0.0 && (timber || face_up > 0.7) && max(beyond.x, beyond.y) > (timber ? 0.005 : -0.12) ? 1.0 : 0.0;
	vec3 side = face_up > 0.7 ? vec3(1.0, 0.0, 0.0) : normalize(vec3(n.z, 0.0, -n.x));
	vec3 up = face_up > 0.7 ? vec3(0.0, 0.0, -1.0) : vec3(0.0, 1.0, 0.0);
	lay = vec2(dot(VERTEX, side), -dot(VERTEX, up)) + fract(NODE_POSITION_WORLD.xz * 0.137) * 7.0;
	TANGENT = side;
	BINORMAL = up;
	flat_n = MODELVIEW_NORMAL_MATRIX * n;
	flat_t = MODELVIEW_NORMAL_MATRIX * side;
	if (timber) {
		if (COLOR.a > 0.75 && COLOR.a < 0.95) {      // grain across
			lay = lay.yx;
			TANGENT = -up;
			BINORMAL = side;
		}
	} else if (COLOR.a < 0.75) {
		if (house.w > 0.0) {
			vec2 q = abs(VERTEX.xz) - (house.xy - house.w);
			float reach = max(q.x, q.y);
			if (q.x > 0.0 && q.y > 0.0 && reach < house.w + 0.36) {
				vec2 r = normalize(q);
				vec2 s = sign(VERTEX.xz);
				VERTEX.xz = (house.xy - house.w + r * reach) * s;
				if (face_up < 0.7) {
					NORMAL = normalize(vec3(r.x * s.x, 0.0, r.y * s.y));
					TANGENT = normalize(vec3(NORMAL.z, 0.0, -NORMAL.x));
				}
			}
		}
		// none at a corner, where two walls are joined
		vec2 in_from = house.xy - abs(at.xz);
		float free = house.z > 0.0 ? smoothstep(0.5, 1.5, max(in_from.x, in_from.y)) : 1.0;
		VERTEX.xz += stray(at) * bend * 0.6 * free;
		// wall tops, roofs and parapets sag; doors and windows stay true
		float top = smoothstep(house.z - 0.05, house.z + 0.35, at.y);
		VERTEX.y += (sin(at.x * 1.3 + at.z * 0.9) + 0.7 * sin(at.x * 0.6 - at.z * 2.1 + 1.0)) * bend * 0.75 * top;
	}
}

void fragment() {
	if (!timber && house.w > 0.0 && face_up < 0.7) {
		// seen from afar a wall is one panel from corner to corner, and the
		// corners' round light would lie over all of it, like a barrel
		vec2 q = abs(at.xz) - (house.xy - house.w);
		if (min(q.x, q.y) < 0.0) {
			NORMAL = normalize(flat_n);
			TANGENT = normalize(flat_t);
		}
	}
	vec2 uv = lay / metres;
	bool indoors = house.z > 0.0 && at.y < house.z + 0.05 && all(lessThan(abs(at.xz), house.xy - 0.3));
	bool clay = lined && indoors;      // a stone house is rendered in clay inside
	vec3 alb = clay ? texture(under_tex, uv * 0.8).rgb * lining : texture(albedo_tex, uv).rgb;
	vec3 arm = texture(arm_tex, uv).rgb;
	NORMAL_MAP = texture(normal_tex, uv).rgb;
	float side = smooth_sides * (indoors ? 0.9 : step(face_up, 0.7));      // floors are beaten earth, swept
	alb = mix(clay ? alb : stony(alb, grey), textureLod(albedo_tex, uv, 4.5).rgb, side);
	NORMAL_MAP_DEPTH = clay ? 0.22 : relief * (1.0 - side * 0.8);      // the stones still show a little through
	float rough = clay ? 0.95 : arm.g;
	float ao = clay ? 1.0 : arm.r;
	if (timber) {
		if (COLOR.a < 0.75) {
			// a small pane in a deep opening: nearly black by day, lamplight by night
			float lit = COLOR.a * 2.0;
			alb = vec3(0.035, 0.040, 0.045);
			rough = 0.22;
			NORMAL_MAP = vec3(0.5, 0.5, 1.0);
			EMISSION = vec3(1.0, 0.56, 0.24) * lit * night * 1.5;
		}
		ALBEDO = alb * shade * mix(1.0, 0.72, wetness);
	} else {
		vec3 wear = texture(wear_tex, lay * 0.19).rgb;
		alb = mix(alb, alb * mean / max(textureLod(albedo_tex, uv, 5.0).rgb, vec3(0.02)), even);
		vec3 c = alb * (clay ? vec3(1.0) : shade) * COLOR.rgb * mix(0.80, 1.16, wear.r);
		float eaves = COLOR.a < 0.75 && !indoors ? COLOR.a * 2.0 : 0.0;
		if (worn > 0.0 && face_up < 0.7 && !indoors) {
			// the foot dirt darkens COLOR, reddens it, which says how near the ground is
			float foot = clamp((COLOR.r / max(COLOR.b, 0.05) - 1.13) * 1.5, 0.0, 0.5);
			float gone = wear.r + foot * 0.34 + worn * 0.22 - eaves * 0.10;
			float bare = smoothstep(0.985, 1.005, gone);
			float lip = smoothstep(0.93, 0.985, gone) * (1.0 - bare);
			vec3 stone = stony(texture(under_tex, uv * metres / 2.2).rgb, 0.6) * under_shade * COLOR.rgb;
			c = mix(c * (1.0 - 0.30 * lip), stone * 0.86, bare);
			c *= 1.0 - 0.45 * wear.b * (1.0 - bare);
			ao = mix(ao, 0.85, bare);
		}
		// rain off the roof draws the earth down the wall
		float run = eaves * smoothstep(0.42, 0.85, texture(wear_tex, lay * vec2(0.31, 0.07)).g + eaves * 0.22);
		c *= mix(vec3(1.0), vec3(0.62, 0.56, 0.50), run * 0.75);
		ALBEDO = c * mix(1.0, 0.72, wetness);
	}
	AO = ao;
	AO_LIGHT_AFFECT = 0.3;
	ROUGHNESS = clamp(rough - wetness * 0.35 * (timber ? 0.5 : 1.0), 0.05, 1.0);
	SPECULAR = 0.35;
}

void light() {
	float reach = LIGHT_IS_DIRECTIONAL ? v_sun : 1.0 - outside;
	DIFFUSE_LIGHT += clamp(dot(NORMAL, LIGHT), 0.0, 1.0) * reach * ATTENUATION * LIGHT_COLOR / PI;
}
