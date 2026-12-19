// The Rojan map's ground: Poly Haven photo textures blended by height,
// slope and the road mask (layer -> texture in scenes/rojan/rojan.gd):
//   meadow  green grass with pebbles, the valleys and gentle slopes
//   dry     brown, sparse grass in patches, more of it higher up
//   high    withered grass on the high pastures, below the snow
//   bare    stony dry ground on the slopes
//   cliff   layered rock on steep faces, projected from the sides
//   snow    on the peaks
//   road    packed dirt on the roads and levelled places
// Far away each layer is also read at a quarter of its scale and a broad
// tint varies it, so the repeat of a texture does not show across a valley.
shader_type spatial;
render_mode world_vertex_coords;

uniform sampler2D meadow_alb : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D meadow_nor : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D dry_alb : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D dry_nor : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D high_alb : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D bare_alb : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D bare_nor : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D cliff_alb : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D cliff_nor : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D snow_alb : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D road_alb : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D road_nor : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D road_mask : filter_linear;
uniform float map_size = 4096.0;
uniform float tile = 0.25;          // texture repeats per metre, near
uniform float snow_line = 600.0;
uniform float high_line = 330.0;

varying vec3 wpos;
varying vec3 wnor;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

// A layer read near and far, blended by distance.
vec3 layer(sampler2D t, vec2 uv, float far) {
	return mix(texture(t, uv).rgb, texture(t, uv * 0.25).rgb, far);
}

void vertex() {
	wpos = VERTEX;
	wnor = NORMAL;
}

void fragment() {
	vec2 uv = wpos.xz * tile;
	float dist = length(wpos - CAMERA_POSITION_WORLD);
	float far = smoothstep(25.0, 160.0, dist);
	vec3 n = normalize(wnor);
	float slope = 1.0 - clamp(n.y, 0.0, 1.0);
	float n1 = vnoise(wpos.xz / 110.0);
	float n2 = vnoise(wpos.xz / 27.0);
	float macro = vnoise(wpos.xz / 420.0);

	// weights
	float w_dry = smoothstep(0.45, 0.8, n1 * 0.75 + n2 * 0.3 + smoothstep(120.0, 360.0, wpos.y) * 0.25);
	float w_high = smoothstep(high_line - 50.0, high_line + 60.0, wpos.y + (n1 - 0.5) * 90.0);
	float w_bare = smoothstep(0.14, 0.3, slope + (n2 - 0.5) * 0.14);
	float w_cliff = smoothstep(0.38, 0.56, slope + (n1 - 0.5) * 0.08);
	float w_snow = smoothstep(snow_line - 40.0, snow_line + 40.0, wpos.y + (n1 - 0.5) * 140.0) * (1.0 - smoothstep(0.5, 0.72, slope));
	float w_road = texture(road_mask, wpos.xz / map_size + 0.5).r;

	vec3 alb = mix(layer(meadow_alb, uv, far), layer(dry_alb, uv * 0.9, far), w_dry);
	vec3 nrm = mix(texture(meadow_nor, uv).rgb, texture(dry_nor, uv * 0.9).rgb, w_dry);
	alb = mix(alb, layer(high_alb, uv * 0.8, far), w_high * 0.85);

	vec2 buv = uv * 0.8;
	// the photo is of sunlit sand-coloured ground: greyed and darkened a
	// little toward weathered limestone
	vec3 bare = layer(bare_alb, buv, far);
	bare = mix(vec3(dot(bare, vec3(0.3, 0.59, 0.11))), bare, 0.7) * 0.82;
	alb = mix(alb, bare, w_bare);
	nrm = mix(nrm, texture(bare_nor, buv).rgb, w_bare);

	// cliffs: projected on the two vertical planes, blended by the facing,
	// at a large scale so the layered rock reads as strata, not a pattern
	vec2 wxz = normalize(abs(n.xz) + 0.001);
	float bx = smoothstep(0.3, 0.7, wxz.x);
	float wob = vnoise(wpos.xz / 70.0) * 9.0;   // strata that wander, not ruled lines
	vec2 cuv_x = vec2(wpos.z, wpos.y + wob) * 0.04;
	vec2 cuv_z = vec2(wpos.x, wpos.y + wob) * 0.04;
	vec3 calb = mix(texture(cliff_alb, cuv_z).rgb, texture(cliff_alb, cuv_x).rgb, bx);
	vec3 cnor = mix(texture(cliff_nor, cuv_z).rgb, texture(cliff_nor, cuv_x).rgb, bx);
	calb *= mix(0.75, 1.0, vnoise(wpos.xz / 18.0 + wpos.y / 31.0));   // weathering
	alb = mix(alb, calb, w_cliff);
	nrm = mix(nrm, cnor, w_cliff);

	alb = mix(alb, texture(road_alb, uv * 1.1).rgb, w_road);
	nrm = mix(nrm, texture(road_nor, uv * 1.1).rgb, w_road);

	alb = mix(alb, texture(snow_alb, uv * 0.8).rgb, w_snow);
	nrm = mix(nrm, vec3(0.5, 0.5, 1.0), max(w_snow * 0.6, far * 0.5));
	float rough = mix(0.95, 0.72, w_snow);

	// broad variation, so the tiling does not show from afar
	alb *= mix(0.82, 1.06, macro);

	ALBEDO = alb;
	NORMAL_MAP = nrm;
	NORMAL_MAP_DEPTH = 1.0;
	ROUGHNESS = rough;
	SPECULAR = 0.25;
}
