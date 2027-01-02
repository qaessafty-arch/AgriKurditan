// The Rojan map's ground: Poly Haven photo textures blended by height,
// slope and the road mask (layer -> texture in scenes/rojan/rojan.gd):
//   meadow  green grass with pebbles, the valleys and gentle slopes
//   dry     brown, sparse grass in patches, more of it higher up
//   high    withered grass on the high pastures, below the snow
//   bare    stony dry ground on the slopes
//   cliff   layered rock on steep faces, projected from the sides
//   snow    on the peaks
//   road    packed dirt on the roads
//   yard    beaten earth on the levelled places, stonier in patches
// Far away each layer is also read at a quarter of its scale and a broad
// tint varies it, so the repeat of a texture does not show across a valley.

#include "res://world/rojan/rojan_rock.gdshaderinc"
#include "res://shaders/mountain_sun.gdshaderinc"

uniform sampler2D meadow_alb : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D meadow_nor : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D dry_alb : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
#ifndef PHONE
uniform sampler2D dry_nor : hint_normal, filter_linear_mipmap, repeat_enable;
#endif
#ifndef PHONE
uniform sampler2D high_alb : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
#endif
uniform sampler2D bare_alb : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D bare_nor : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D cliff_alb : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D cliff_nor : hint_normal, filter_linear_mipmap, repeat_enable;
#ifndef PHONE
uniform sampler2D snow_alb : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
#endif
uniform sampler2D road_alb : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D road_nor : hint_normal, filter_linear_mipmap, repeat_enable;
// beaten earth: the levelled places' trodden ground
uniform sampler2D yard_alb : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D road_mask : filter_linear;
uniform sampler2D noise_map : filter_linear, repeat_enable;
// short blades seen from above, light and dark round 0.5 (build_turf.py)
uniform sampler2D turf_map : filter_linear_mipmap_anisotropic, repeat_enable;
// metres to the nearest footpath / 12 (RojanTrails.mask), and where it lies:
// its corner and its size
uniform sampler2D trail_mask : filter_linear, repeat_disable, hint_default_white;
uniform vec4 trail_rect = vec4(0.0, 0.0, 1.0, 1.0);
// the forest slice (RojanForest.mask): R the stand, G the meadow
uniform sampler2D forest_mask : filter_linear;
uniform sampler2D litter_alb : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
// spring flowers in the meadow, 0..1 (the season's bloom)
uniform float bloom = 0.0;
// past this distance (m) the stands' trees are out of reach (RojanTrees'
// far crowns end): the ground under a stand takes the canopy's colour, so a
// distant wood reads as a wood, not as bare brown ground
uniform float canopy_from = 1000.0;
uniform float map_size = 6144.0;
// how far the photos are flattened to painted colour, 0..1 (F63)
uniform float painted = 0.34;
// what is left of that right by the player, where the turf's blades must show
uniform float near_grain = 0.15;
uniform float tile = 0.25;          // texture repeats per metre, near
uniform float snow_line = 820.0;
uniform float high_line = 330.0;
// the season (S2): 0 green .. 1 dry gold grass; the snow line above moves too
uniform float dryness = 0.0;
// the least of that gold in any season, colour only
uniform float gold_least = 0.42;
// the cold season: grass gone dull brown-grey
uniform float dormant = 0.0;

// the ground's fine slope, the mountains' shadows and the open sky, 4 m a
// pixel (tools/assets/build_relief.py): far off, the mesh is 16-32 m coarse
// and the sun's own shadows end a few hundred metres out
uniform sampler2D relief : filter_linear_mipmap, repeat_disable, hint_default_white;
uniform float relief_on = 0.0;
// passing clouds darken the far land, 0..1
uniform float clouds = 0.0;

// rain (Weather): the ground's wetness, how full its hollows are, how hard it
// rains; what the covered sky looks like; and how much of this is drawn:
// 0 the ground only darkens, 1 puddles, 2 puddles with rings from the drops
global uniform float wetness;
global uniform float puddles;
global uniform float rain_now;
global uniform vec4 air_colour;
global uniform float water_detail;

varying vec3 wpos;
varying vec3 wnor;
varying float lit;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
// Smooth random patches, from a table (build_noise.py). It was worked out with
// four sin() a call, forty calls a pixel, and a real phone's graphics driver
// gave out: squares of garbage all over the ground (B44).
float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = p - i;
	return textureLod(noise_map, (i + f * f * (3.0 - 2.0 * f) + 0.5) / 256.0, 0.0).r;
}
// P(place, shared): a patch of its own on a computer; on a phone the nearest in
// size of the six that are read once a pixel.
#ifdef PHONE
#define P(at, shared) (shared)
#else
#define P(at, shared) vnoise(at)
#endif

#ifndef PHONE
// Rings where drops fall, as a slope of the surface: one drop to a square of
// ground at a time, each square on its own clock.
vec2 rings(vec2 p, float size) {
	vec2 q = p / size;
	vec2 id = floor(q);
	float r = hash(id);
	float t = fract(TIME * 1.1 + r * 7.0);
	vec2 at = fract(q) - 0.5 - (vec2(hash(id + 3.1), hash(id + 9.7)) - 0.5) * 0.45;
	float d = length(at);
	float ring = sin((d - t * 0.42) * 62.0) * smoothstep(0.09, 0.0, abs(d - t * 0.42)) * (1.0 - t);
	return at / max(d, 0.001) * ring;
}
#endif

// Each photo's mean colour, linear (tests/unit/test_zz_phone_ground.gd holds
// them to the pictures): what a layer is seen as from far off.
const vec3 meadow_mean = vec3(0.0829, 0.0783, 0.0137);
const vec3 dry_mean = vec3(0.0816, 0.0491, 0.0087);
const vec3 high_mean = vec3(0.4256, 0.3040, 0.2016);
const vec3 bare_mean = vec3(0.3128, 0.1829, 0.0843);
const vec3 cliff_mean = vec3(0.2127, 0.0917, 0.0341);
const vec3 snow_mean = vec3(0.3790, 0.3786, 0.3886);
const vec3 road_mean = vec3(0.0797, 0.0484, 0.0270);
const vec3 litter_mean = vec3(0.1733, 0.0766, 0.0355);
const vec3 yard_mean = vec3(0.4735, 0.2635, 0.1291);

// A layer read near and far, blended by distance; very far it is its mean
// colour, so a texture's grain does not shimmer on a ridge 2 km off.
// Near too most of the photo's grain is taken out (`painted`), so the ground
// lies quiet under the painted plants; right by the player it stays.
vec3 layer(sampler2D t, vec3 mean, vec2 uv, float far, float quiet) {
#ifdef PHONE
	return mix(texture(t, uv).rgb, mean, max(quiet, far * 0.75));
#else
	return mix(mix(texture(t, uv).rgb, texture(t, uv * 0.25).rgb, far), mean, quiet);
#endif
}

void vertex() {
	wpos = VERTEX;
	wnor = NORMAL;
}

void fragment() {
	vec2 uv = wpos.xz * tile;
	float dist = length(wpos - CAMERA_POSITION_WORLD);
	float far = smoothstep(25.0, 160.0, dist);
	float vfar = smoothstep(350.0, 1400.0, dist);
	float flat_here = painted * mix(near_grain, 1.0, smoothstep(6.0, 45.0, dist));
	float quiet = max(vfar, flat_here);
	vec3 n = normalize(wnor);
	vec4 rel = mix(vec4(0.5, 0.5, 1.0, 1.0), texture(relief, wpos.xz / map_size + 0.5), relief_on);
	vec2 fine = rel.rg * 2.0 - 1.0;
	float use_fine = relief_on * smoothstep(90.0, 260.0, dist);
	n = normalize(mix(n, vec3(fine.x, sqrt(max(0.02, 1.0 - dot(fine, fine))), fine.y), use_fine));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	lit = sun_lit(wpos.xz);
	if (clouds > 0.01) {
		vec2 drift = wpos.xz + vec2(TIME * 7.0, TIME * 3.0);
#ifdef PHONE
		float cl = vnoise(drift / 480.0);
#else
		float cl = vnoise(drift / 620.0) * 0.65 + vnoise(drift / 210.0 + 7.3) * 0.35;
#endif
		lit *= 1.0 - clouds * smoothstep(0.52, 0.68, cl) * smoothstep(150.0, 500.0, dist);
	}
	// gullies see less sky than ridges
	float open = rel.a;
	float slope = 1.0 - clamp(n.y, 0.0, 1.0);
	float n1 = vnoise(wpos.xz / 110.0);
	float n2 = vnoise(wpos.xz / 27.0);
	float macro = vnoise(wpos.xz / 420.0);
#ifdef PHONE
	float mid_p = vnoise(wpos.xz / 8.0);
	float small_p = vnoise(wpos.xz / 2.6);
	float fine_p = vnoise(wpos.xz * 1.5);
#endif

	float crag = crag_here(wpos.xz);     // the Cliff Country (F117)

	// weights
	float w_dry = smoothstep(0.45, 0.8, n1 * 0.75 + n2 * 0.3 + smoothstep(120.0, 360.0, wpos.y) * 0.25);
	w_dry = clamp(w_dry + dryness * 0.5, 0.0, 1.0);
	float w_high = smoothstep(high_line - 50.0, high_line + 60.0, wpos.y + (n1 - 0.5) * 90.0);
	float w_bare = smoothstep(0.19, 0.34, slope + (n2 - 0.5) * 0.14);
	float w_cliff = smoothstep(mix(0.38, 0.27, crag), mix(0.56, 0.42, crag), slope + (n1 - 0.5) * 0.08);
	float w_snow = smoothstep(snow_line - 40.0, snow_line + 40.0, wpos.y + (n1 - 0.5) * 140.0) * (1.0 - smoothstep(0.32, 0.5, slope));
	vec3 mask = texture(road_mask, wpos.xz / map_size + 0.5).rgb;
	// a place's trodden ground breaks into patches of grass toward its edge
	float trod = smoothstep(0.42, 0.62, mask.g + (P(wpos.xz / 9.0, mid_p) - 0.5) * 0.55 + (P(wpos.xz / 3.0, small_p) - 0.5) * 0.3) * 0.9;
	float w_bed = mask.b;

	vec3 alb = mix(layer(meadow_alb, meadow_mean, uv, far, quiet), layer(dry_alb, dry_mean, uv * 0.9, far, quiet), w_dry);
#ifdef PHONE
	vec3 nrm = texture(meadow_nor, uv).rgb;
#else
	vec3 nrm = mix(texture(meadow_nor, uv).rgb, texture(dry_nor, uv * 0.9).rgb, w_dry);
#endif
#ifdef PHONE
	alb = mix(alb, high_mean * mix(0.8, 1.2, small_p), w_high * 0.85);
#else
	alb = mix(alb, layer(high_alb, high_mean, uv * 0.8, far, quiet), w_high * 0.85);
#endif
	// summer: the grass turns gold, the valleys most (the high pastures are
	// already withered)
	// the two grass photos are of yellow-green turf: a little greyer
	alb = mix(vec3(dot(alb, vec3(0.3, 0.59, 0.11))), alb, 0.6) * vec3(0.95, 1.02, 0.84);
	// one dark olive, moss-dark in soft patches: the tufts stand out on it
	float gl = dot(alb, vec3(0.3, 0.59, 0.11));
	float moss_at = smoothstep(0.35, 0.7, P(wpos.xz / 8.0, mid_p) * 0.6 + P(wpos.xz / 2.6, small_p) * 0.4);
	vec3 olive = mix(vec3(0.066, 0.098, 0.036), vec3(0.041, 0.063, 0.025), moss_at * (1.0 - far * 0.6));
	alb = mix(alb, olive * (0.45 + gl * 5.0), 0.72);
	vec3 straw = vec3(dot(alb, vec3(0.3, 0.59, 0.11))) * vec3(1.62, 1.36, 0.86);
	// (some of it even in spring: the turf is olive all year, F66)
	alb = mix(alb, straw, max(dryness, gold_least) * (0.45 + n2 * 0.4) * (1.0 - w_high * 0.7));
	// thin, dry pasture on the limestone benches, not a lawn
	alb = mix(alb, vec3(dot(alb, vec3(0.3, 0.59, 0.11))) * vec3(1.42, 1.22, 0.80), crag * 0.55);
	// winter: the grass goes dull brown-grey
	float lum = dot(alb, vec3(0.3, 0.59, 0.11));
	alb = mix(alb, vec3(lum) * vec3(0.95, 0.85, 0.72), dormant * 0.75);

	// the forest floor: leaf litter under the stand, its edge broken up,
	// and less sky light under the canopy
	vec2 fm = texture(forest_mask, wpos.xz / map_size + 0.5).rg;
	float w_lit = smoothstep(0.25, 0.75, fm.r + (n2 - 0.5) * 0.35);
	// the photo is of bright orange fresh leaves, 2 m across: greyed to a
	// weathered brown, with grass and moss coming through in patches
	vec3 litter = layer(litter_alb, litter_mean, uv * 2.0, far, quiet);
	litter = mix(vec3(dot(litter, vec3(0.3, 0.59, 0.11))) * vec3(1.06, 0.97, 0.76), litter, 0.14) * 0.86;
	float moss = smoothstep(0.36, 0.66, P(wpos.xz / 5.5, mid_p) * 0.65 + P(wpos.xz / 1.7, small_p) * 0.35);
	litter = mix(litter, alb * vec3(0.78, 0.95, 0.72), moss * 0.85);
	alb = mix(alb, litter * mix(1.0, 0.85, dormant), w_lit);
	alb *= mix(1.0, 1.15, smoothstep(0.5, 1.0, fm.r));
	vec3 canopy = vec3(0.1, 0.15, 0.06) * (0.8 + n2 * 0.4);
	canopy = mix(canopy, canopy * vec3(1.35, 1.1, 0.7), dryness * 0.5);
	float w_can = smoothstep(canopy_from - 150.0, canopy_from, dist) * smoothstep(0.35, 0.8, fm.r + (n2 - 0.5) * 0.3) * (1.0 - dormant);
	alb = mix(alb, canopy, w_can);
	// the meadow: lusher grass; in spring, seen from afar, a faint purple
	// cast where its tall grass flowers (the flowers themselves are the
	// grass tips, RojanMeadow; dots on the ground read as squares up close)
	alb = mix(alb, alb * vec3(0.92, 1.08, 0.8), fm.g * 0.5 * (1.0 - dormant) * (1.0 - dryness * 0.5));
	float patch = smoothstep(0.5, 0.8, P(wpos.xz / 14.0, n2)) * fm.g * bloom;
	alb = mix(alb, alb * vec3(1.0, 0.9, 1.15), patch * smoothstep(60.0, 200.0, dist) * 0.6);

	// tufts: past the drawn blades the turf keeps its dark and light clumps,
	// fading out where they would shimmer
	float tuft = P(wpos.xz * 1.9, fine_p) * 0.55 + P(wpos.xz * 0.6, small_p) * 0.45;
	alb *= mix(1.0, 0.55 + tuft * 0.9, (1.0 - smoothstep(60.0, 260.0, dist)) * (1.0 - w_lit));

	// from where the drawn blades end to the far ridges a hillside has its
	// low scrub and its worn, dry places: dark cushions in drifts, pale
	// scrapes between them (F107)
	float mid = smoothstep(28.0, 80.0, dist) * (1.0 - smoothstep(500.0, 1100.0, dist)) * (1.0 - w_lit);
	if (mid > 0.01) {
		float drifts = P(wpos.xz / 34.0 + 5.0, n2) * 0.6 + P(wpos.xz / 12.5, mid_p) * 0.4;
		float cushion = smoothstep(0.56, 0.74, P(wpos.xz / 2.7 + 17.0, small_p) * 0.72 + P(wpos.xz / 7.3, mid_p) * 0.28 + (drifts - 0.5) * 0.55);
#ifdef PHONE
		float scrape = smoothstep(0.56, 0.80, (1.0 - macro) * 0.35 + (1.0 - n2) * 0.35 + (1.0 - mid_p) * 0.30);
#else
		float scrape = smoothstep(0.60, 0.78, P(wpos.xz / 21.0 + 41.0, n2) * 0.6 + P(wpos.xz / 5.1 + 3.0, mid_p) * 0.4 - (drifts - 0.5) * 0.4);
#endif
		// a cushion too small to be told apart melts into its drift
		cushion = mix(cushion, smoothstep(0.45, 0.72, drifts) * 0.5, smoothstep(200.0, 480.0, dist));
		alb = mix(alb, alb * vec3(0.50, 0.58, 0.50), cushion * mid * 0.85);
		alb = mix(alb, vec3(dot(alb, vec3(0.3, 0.59, 0.11))) * vec3(1.75, 1.50, 1.08), scrape * mid * 0.55 * (1.0 - cushion));
	}

	// right by the player the turf is made of blades, read at two sizes so
	// that the repeat does not show
	if (dist < 60.0) {
		float blades = texture(turf_map, wpos.xz * 0.7).r * 0.62 + texture(turf_map, wpos.zx * 0.23 + 0.37).r * 0.38;
		alb *= mix(1.0, 0.12 + blades * 2.05, (1.0 - smoothstep(18.0, 60.0, dist)) * (1.0 - w_lit * 0.6) * 0.9);
	}

	vec2 buv = uv * 0.8;
	// the photo is of sunlit sand-coloured ground: greyed and darkened a
	// little toward weathered limestone
	vec3 bare = layer(bare_alb, bare_mean, buv, far, quiet);
	// far off, the photo again at the size of gullies and scree fans, so a
	// mountainside keeps its grain instead of going smooth
	if (vfar > 0.01) {
#ifdef PHONE
		vec3 big = texture(bare_alb, wpos.xz * 0.0042).rgb / bare_mean;
#else
		// laid on from the side where the ground is steep, or it smears downhill
		vec2 side = abs(n.x) > abs(n.z) ? wpos.zy : wpos.xy;
		vec3 big = mix(texture(bare_alb, wpos.xz * 0.0042).rgb, texture(bare_alb, side * 0.0042).rgb, smoothstep(0.2, 0.45, slope)) / max(bare_mean, vec3(0.02));
#endif
		bare *= mix(1.0, clamp(dot(big, vec3(0.33)), 0.45, 1.6), vfar * 0.85);
	}
	// limestone country: grey-buff, not the photo's orange
	bare = mix(vec3(dot(bare, vec3(0.3, 0.59, 0.11))) * vec3(1.10, 1.0, 0.82), bare, 0.25) * 0.70;
	// turf and scrub hold on in patches, thickest where the ground is hollow
	// and least on the steepest; between them the soil shows
	// (worked out only where bare ground shows: five noises a pixel)
	if (w_bare > 0.01) {
		// ledges: the turf lies along the slope, not in round spots
#ifdef PHONE
		float ledge = vnoise(vec2(wpos.y / 7.0, (wpos.x + wpos.z) / 90.0));
#else
		float ledge = vnoise(vec2(wpos.y / 7.0 + vnoise(wpos.xz / 60.0) * 3.0, (wpos.x + wpos.z) / 90.0));
#endif
		float hold = mix(P(wpos.xz / 38.0, n2), ledge, 0.6) * 0.45 + P(wpos.xz / 11.0, mid_p) * 0.35 + P(wpos.xz / 3.7, small_p) * 0.2;
		float turf = smoothstep(0.33, 0.5, hold + (0.75 - open) * 0.5 - max(0.0, slope - 0.28) * 0.9) * (1.0 - w_high * 0.4);
		bare = mix(bare, alb * vec3(0.92, 0.95, 0.88), turf * 0.8);
		// darker crumbs of rock and shade, so a slope is never one flat colour
		bare *= mix(0.78, 1.08, smoothstep(0.3, 0.7, P(wpos.xz / 6.3, mid_p) * 0.6 + P(wpos.xz / 2.1, small_p) * 0.4) + vfar * 0.3);
	}
	bare *= mix(1.0, 0.8, far);      // pale spots on a far hillside read as snow
	alb = mix(alb, bare, w_bare);
	nrm = mix(nrm, texture(bare_nor, buv).rgb, w_bare);

	// cliffs: projected on the two vertical planes, blended by the facing,
	// at a large scale so the layered rock reads as strata, not a pattern
	vec2 wxz = normalize(abs(n.xz) + 0.001);
	float bx = smoothstep(0.3, 0.7, wxz.x);
	// the beds of these mountains were folded: they dip, bend and break off
	// at a fault, and are nowhere level for long
	float fold = dot(wpos.xz, vec2(0.17, -0.11)) + P(wpos.xz / 150.0, macro) * 70.0;
	float wob = P(wpos.xz / 70.0, n1) * 9.0 + fold;
	vec2 cuv_x = vec2(wpos.z, wpos.y + wob) * 0.04;
	vec2 cuv_z = vec2(wpos.x, wpos.y + wob) * 0.04;
	vec3 calb = mix(texture(cliff_alb, cuv_z).rgb, texture(cliff_alb, cuv_x).rgb, bx);
	// the photo is of red sandstone strata: greyed toward the region's
	// limestone, and read far away at the size of whole beds
	float cfar = smoothstep(90.0, 420.0, dist);   // the photo is 25 m high: soon a pattern
	if (cfar > 0.01) {
#ifdef PHONE
		calb = mix(calb, cliff_mean, cfar * 0.75);
#else
		vec3 strata = mix(texture(cliff_alb, cuv_z * 0.13).rgb, texture(cliff_alb, cuv_x * 0.13).rgb, bx);
		calb = mix(calb, mix(cliff_mean, strata, 0.8), cfar * 0.9);
#endif
	}
	float grain = dot(calb, vec3(0.3, 0.59, 0.11)) / dot(cliff_mean, vec3(0.3, 0.59, 0.11));
	calb = mix(vec3(dot(calb, vec3(0.3, 0.59, 0.11))) * vec3(1.03, 1.0, 0.92), calb, 0.22) * 0.76;
	vec3 cnor = mix(texture(cliff_nor, cuv_z).rgb, texture(cliff_nor, cuv_x).rgb, bx);
	calb *= mix(0.75, 1.0, P(wpos.xz / 18.0 + wpos.y / 31.0, n2));   // weathering
	// whole faces are paler or darker than the next, and water stains them downwards
	calb *= mix(0.74, 1.16, clamp(macro * 0.75 + n1 * 0.35, 0.0, 1.0));
	if (crag > 0.0) {
		vec3 bed = texture(beds_map, vec2(bed_place(wpos, macro) + (n2 - 0.5) * 0.02, 0.5)).rgb;
		bed = seen_from(bed, dist, n1 * 0.4 + n2 * 0.6);
		// water runs down a wall, not across a slope
		float streak = vnoise(vec2(mix(wpos.x, wpos.z, bx) * 0.30, wpos.y / 34.0)) * smoothstep(0.42, 0.68, slope) * (1.0 - vfar);
		calb = mix(calb, stone(bed, grain, macro * 0.6 + n2 * 0.4, streak) * mix(0.78, 1.10, macro), crag);
	}
	alb = mix(alb, calb, w_cliff);
	nrm = mix(nrm, cnor, w_cliff);

	// height blending: the pale stones of a photo keep to the top, so a
	// border is broken by stones and tufts, not a soft smear
	vec3 road = layer(road_alb, road_mean, uv * 1.1, far, quiet);
	// the photo is of red gravel: greyed toward the limestone round it
	road = mix(vec3(dot(road, vec3(0.3, 0.59, 0.11))) * vec3(1.06, 1.0, 0.9), road, 0.5);
	// earth beaten flat by feet, not a ploughed field (owner, 2027-01-02: "bad graphics")
	vec3 yard = layer(yard_alb, yard_mean, uv * 0.75, far, quiet) * 0.56;
	// tan, as trodden earth on limestone is, not the photo's red
	yard = mix(vec3(dot(yard, vec3(0.3, 0.59, 0.11))) * vec3(1.10, 1.0, 0.82), yard, 0.35) * mix(0.90, 1.16, n2);
	// on the limestone the ways are pale and grey, not red earth
	yard = mix(yard, vec3(dot(yard, vec3(0.3, 0.59, 0.11))) * vec3(1.12, 1.0, 0.82), crag * 0.8);
	road = mix(road, vec3(dot(road, vec3(0.3, 0.59, 0.11))) * vec3(1.10, 1.0, 0.84) * 1.25, crag * 0.85);
	float under = dot(alb, vec3(0.33)) * 1.6;
	float stones = smoothstep(0.58, 0.92, P(wpos.xz / 6.0, mid_p) * 0.7 + n2 * 0.4) * 0.45;
	vec3 ground = mix(yard, road * 1.35, stones);
	float w_yard = smoothstep(0.3, 0.7, trod + (dot(yard, vec3(0.33)) - under) * 0.8 * (1.0 - vfar));
	alb = mix(alb, ground, w_yard);
	nrm = mix(nrm, mix(vec3(0.5, 0.5, 1.0), texture(road_nor, uv * 1.1).rgb, 0.12 + stones * 0.75), w_yard);
	// a road: stony, with pale dust trodden into it
	float w_road = smoothstep(0.3, 0.75, mask.r + (dot(road, vec3(0.33)) - under) * 0.9 * (1.0 - vfar));
	alb = mix(alb, mix(road * 1.5, yard, 0.45), w_road);
	nrm = mix(nrm, texture(road_nor, uv * 1.1).rgb, w_road);

	// a footpath: beaten earth about two metres wide, its edge worn unevenly
	float trail_d = texture(trail_mask, (wpos.xz - trail_rect.xy) / trail_rect.zw).r * 12.0 + (P(wpos.xz * 1.3, fine_p) - 0.5) * 0.9;
	float w_trail = (1.0 - smoothstep(0.7, 1.7, trail_d)) * 0.9;
	alb = mix(alb, mix(mix(yard, road, stones * 0.6) * 1.15, vec3(0.36, 0.29, 0.2) * (0.8 + 0.4 * P(wpos.xz * 5.0, fine_p)), 0.55), w_trail);

	// the river's bed: the gravel, darkened where it is wet
	vec3 gravel = mix(texture(bare_alb, uv * 1.6).rgb, bare_mean * mix(0.82, 1.14, P(wpos.xz / 7.0, mid_p) * 0.6 + P(wpos.xz / 2.3, small_p) * 0.4), max(vfar, smoothstep(18.0, 75.0, dist) * 0.92)) * mix(0.55, 0.9, smoothstep(0.12, 0.3, slope));
	gravel = mix(vec3(dot(gravel, vec3(0.3, 0.59, 0.11))) * vec3(1.05, 1.0, 0.92), gravel, 0.3);
	alb = mix(alb, gravel, w_bed);
	nrm = mix(nrm, mix(texture(bare_nor, uv * 1.6).rgb, vec3(0.5, 0.5, 1.0), smoothstep(18.0, 75.0, dist) * 0.9), w_bed);

#ifdef PHONE
	alb = mix(alb, snow_mean * mix(0.9, 0.96, small_p), w_snow);
#else
	alb = mix(alb, mix(texture(snow_alb, uv * 0.8).rgb, snow_mean, max(far, vfar)) * 0.92, w_snow);
#endif
	nrm = mix(nrm, vec3(0.5, 0.5, 1.0), max(max(w_snow * 0.6, far * 0.5), vfar));
	float rough = mix(mix(0.95, 0.72, w_snow), 0.45, w_bed);

	// broad variation, so the tiling does not show from afar; far off it
	// is stronger, standing in for the scrub, scree and shadowed gullies a
	// texture cannot show at that distance
	float blotch = P(wpos.xz / 60.0, n1) * 0.6 + P(wpos.xz / 17.0, n2) * 0.4;
	if (vfar > 0.01 && slope > 0.12) {
		// on a mountainside the light and dark lie in beds of rock
#ifdef PHONE
		float beds = vnoise(vec2((wpos.y + fold) / 12.0, (wpos.x - wpos.z) / 300.0));
#else
		float bed = wpos.y + fold;
		float beds = vnoise(vec2(bed / 17.0, (wpos.x - wpos.z) / 420.0)) * 0.62 + vnoise(vec2(bed / 5.5, (wpos.x + wpos.z) / 160.0)) * 0.38;
#endif
		blotch = mix(blotch, beds, smoothstep(0.12, 0.34, slope) * 0.6);
	}
	alb *= mix(mix(0.82, 1.06, macro), mix(0.62, 1.08, blotch * 0.6 + macro * 0.4), vfar * (1.0 - w_snow));

	float spec = 0.25;
	float deep = 1.0 - flat_here * 0.6;
	float damp = wetness * (1.0 - w_snow);
	if (damp > 0.003) {
		// earth and dust drink the rain and go dark; rock less, and it shines
		float drinks = mix(0.50, 0.28, w_cliff);
		alb *= 1.0 - drinks * damp;
		rough = mix(rough, mix(0.72, 0.42, max(w_cliff, max(w_road, w_yard) * 0.5)), damp);
	}
	float trodden = max(max(w_road, w_yard * 0.9), w_trail * 0.8) * (1.0 - w_bed);
	if (water_detail > 0.5 && puddles > 0.01 && trodden > 0.05 && slope < 0.09 && dist < 140.0) {
		// water stands in the hollows of trodden ground: broad ones and the
		// small ones wheels and feet have worn, more of them as they fill
		float hollow = P(wpos.xz / 3.4 + 11.0, small_p) * 0.56 + P(wpos.xz / 1.15, fine_p) * 0.30 + P(wpos.xz * 2.9, fine_p) * 0.14;
		float level = mix(0.92, 0.53, puddles) + slope * 1.2 + (1.0 - trodden) * 0.3;
		float water = smoothstep(level, level + 0.045, hollow);
		float rim = smoothstep(level - 0.10, level, hollow);
		alb *= mix(1.0, 0.62, rim * puddles);
		rough = mix(rough, 0.35, rim * puddles * 0.7);
		water *= 1.0 - smoothstep(95.0, 140.0, dist);
		if (water > 0.01) {
			vec2 tilt = vec2(0.0);
#ifndef PHONE
			if (water_detail > 1.5 && rain_now > 0.01 && dist < 22.0) {
				tilt = (rings(wpos.xz, 0.34) + rings(wpos.xz + 5.3, 0.21) * 0.7) * rain_now * (1.0 - smoothstep(9.0, 22.0, dist));
			}
#endif
			// lying level whatever the ground does, tilted a little by the rings
			vec3 flat_up = normalize(vec3(tilt.x * 0.22, 1.0, tilt.y * 0.22));
			NORMAL = normalize(mix(NORMAL, normalize((VIEW_MATRIX * vec4(flat_up, 0.0)).xyz), water));
			nrm = mix(nrm, vec3(0.5, 0.5, 1.0), water);
			alb = mix(alb, alb * 0.45, water);
			rough = mix(rough, 0.05, water);
			// at a low look it mirrors the air the haze has put before the sky
			float low = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
			spec = mix(spec, mix(0.5, 0.12, air_colour.a), water);
			EMISSION = air_colour.rgb * air_colour.a * (0.03 + low * 0.85) * water;
		}
	}
	ALBEDO = alb;
	NORMAL_MAP = nrm;
	NORMAL_MAP_DEPTH = deep;
	ROUGHNESS = rough;
	SPECULAR = spec;
	AO = mix(0.35, 1.0, smoothstep(0.35, 0.95, open));
	AO_LIGHT_AFFECT = 0.25;
}

// as the engine lights it (Lambert), with the sun also cut by the baked
// shadow of the mountains
void light() {
	float sun = LIGHT_IS_DIRECTIONAL ? lit : 1.0;
	DIFFUSE_LIGHT += clamp(dot(NORMAL, LIGHT), 0.0, 1.0) * ATTENUATION * sun * LIGHT_COLOR / PI;
}
