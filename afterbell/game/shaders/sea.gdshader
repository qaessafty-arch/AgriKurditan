shader_type spatial;
// The sea around an island (milestone F, rebuilt for P1 "ocean and
// coastline"). The island's heights are baked into height_map, so the water
// knows its own depth everywhere:
//  - a slow swell: three long sine waves move the surface; they flatten in
//    the shallows so the water never climbs the beach. world/ocean/
//    sea_waves.gd computes the same height on the CPU (shared sea_time), so
//    a swimmer bobs with the drawn surface;
//  - colour in three bands (turquoise shallows, green-blue shelf, dark deep)
//    that is opaque far out and hides the square edge of the terrain mesh;
//  - wave lines that roll toward the shore and break into foam on the sand;
//  - a sky-tinted Fresnel sheen (reflections that read on a phone without a
//    reflection probe or screen texture read);
//  - weather: rain darkens and roughens the water and raises the swell;
//  - from below (a diver looking up) the surface is a bright rippled sheet.
// No screen or depth texture reads: still mobile-cheap.
render_mode blend_mix, cull_disabled, depth_draw_opaque, specular_schlick_ggx, shadows_disabled;

uniform sampler2D height_map : filter_linear, repeat_disable;
uniform float map_size = 160.0;
uniform float floor_depth = -7.0;
uniform vec3 shallow : source_color = vec3(0.16, 0.6, 0.62);
uniform vec3 shelf : source_color = vec3(0.08, 0.38, 0.46);
uniform vec3 deep : source_color = vec3(0.04, 0.2, 0.36);
uniform vec3 sky_tint : source_color = vec3(0.6, 0.72, 0.82);
uniform sampler2D wave_nrm : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D foam_noise : filter_linear_mipmap, repeat_enable;
uniform float foam_width = 1.1;
uniform float swell = 0.22;
global uniform float wetness;
global uniform float sea_time;

varying vec3 wpos;
varying float vdepth;

float ground_at(vec2 xz) {
	vec2 uv = xz / map_size + 0.5;
	if (uv.x > 0.0 && uv.y > 0.0 && uv.x < 1.0 && uv.y < 1.0) {
		return textureLod(height_map, uv, 0.0).r;
	}
	return floor_depth;
}

// Keep in step with SeaWaves.height() (world/ocean/sea_waves.gd).
vec3 swell_at(vec2 p, float t, float amp) {
	// returns (height, d/dx, d/dz)
	vec2 d1 = normalize(vec2(0.8, 0.6));
	vec2 d2 = normalize(vec2(-0.5, 0.85));
	vec2 d3 = normalize(vec2(0.2, -1.0));
	float k1 = 6.2831 / 22.0;
	float k2 = 6.2831 / 13.0;
	float k3 = 6.2831 / 31.0;
	float p1 = k1 * dot(d1, p) + sqrt(9.8 * k1) * t;
	float p2 = k2 * dot(d2, p) + sqrt(9.8 * k2) * t;
	float p3 = k3 * dot(d3, p) + sqrt(9.8 * k3) * t;
	float h = (sin(p1) + 0.55 * sin(p2) + 0.7 * sin(p3)) / 2.25;
	vec2 g = (d1 * k1 * cos(p1) + d2 * k2 * 0.55 * cos(p2) + d3 * k3 * 0.7 * cos(p3)) / 2.25;
	return vec3(h, g) * amp;
}

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float depth = max(-ground_at(w.xz), 0.0);
	float amp = swell * (1.0 + 1.3 * wetness) * smoothstep(0.4, 4.0, depth);
	vec3 s = swell_at(w.xz, sea_time, amp);
	VERTEX.y += s.x;
	NORMAL = normalize(vec3(-s.y, 1.0, -s.z));
	wpos = w + vec3(0.0, s.x, 0.0);
	vdepth = depth;
}

void fragment() {
	float g = ground_at(wpos.xz);
	float depth = max(wpos.y - g, 0.0);
	float t = sea_time * 0.025;
	vec3 n1 = texture(wave_nrm, wpos.xz * 0.035 + vec2(t, t * 0.6)).rgb;
	vec3 n2 = texture(wave_nrm, wpos.xz * 0.09 + vec2(-t * 0.8, t * 1.3)).rgb;
	NORMAL_MAP = normalize(n1 + n2 - 1.0) * 0.5 + 0.5;
	NORMAL_MAP_DEPTH = 0.7 + 0.6 * wetness;
	vec3 water = mix(shallow, shelf, smoothstep(0.0, 2.5, depth));
	water = mix(water, deep, smoothstep(2.5, 6.5, depth));
	// rain: a greyer, darker sea
	water = mix(water, water * 0.62 + vec3(0.05, 0.06, 0.07), wetness * 0.5);
	float fn = texture(foam_noise, wpos.xz * 0.12 + vec2(t * 2.0, 0.0)).r;
	// Wave lines roll in from the deep and break on the shelf.
	float roll = sin(depth * 2.1 - sea_time * 1.35 + fn * 2.2);
	float lines = smoothstep(0.82, 0.97, roll) * smoothstep(3.2, 1.0, depth) * smoothstep(0.1, 0.6, depth);
	// Foam: a band on the shore that breathes in and out like small waves.
	float lap = 0.18 * sin(sea_time * 1.1 + wpos.x * 0.21 + wpos.z * 0.17);
	float band = 1.0 - smoothstep(0.0, foam_width, depth + lap);
	float foam = band * smoothstep(0.3, 0.55, fn + band * 0.5);
	foam = max(foam, lines * smoothstep(0.35, 0.7, fn + 0.25));
	// crests far out catch a little white in rough weather
	foam = max(foam, smoothstep(0.75, 0.95, fn) * wetness * 0.35 * smoothstep(3.0, 6.0, depth));
	if (FRONT_FACING) {
		float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
		vec3 col = mix(water, sky_tint * (1.0 - 0.35 * wetness), fres * 0.55);
		ALBEDO = mix(col, vec3(0.92, 0.95, 0.95), foam * 0.85);
		ALPHA = max(mix(0.5, 1.0, smoothstep(0.0, 3.5, depth)), foam);
		ROUGHNESS = mix(0.05 + 0.25 * wetness, 0.6, foam);
		SPECULAR = 0.55;
	} else {
		// seen from under the water: the bright, rippled underside
		NORMAL = -NORMAL;
		ALBEDO = mix(shallow * 1.25, sky_tint, 0.45) + foam * 0.3;
		EMISSION = sky_tint * 0.18;
		ALPHA = 0.82;
		ROUGHNESS = 0.2;
		SPECULAR = 0.3;
	}
	METALLIC = 0.0;
}
