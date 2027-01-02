class_name RojanGrass
extends Node3D
## Dense grass round the player (docs/ROJAN.md, Stage 5b): tufts of
## painted blades, herbs and flowers (tools/assets/build_painted_growth.py) on
## crossed cards, drawn as one MultiMesh per CELL, only within reach of the
## focus, and sinking away towards the edge so nothing pops. What grows
## where follows the ground: patches of herbs, of seeding grass and, in
## spring, of flowers (TUFTS). The blades of the fields' crops are the older
## SHADER and clump_mesh, used by RojanFields. Meadows only: off the roads, the
## places' levelled ground, the river, the buildings and steep or high
## ground. Placement is seeded per cell, so the same ground grows the same
## grass every time.

## The table the ground and its grass read their patches from (build_noise.py).
const NOISE := "res://assets/rojan/textures/turf/noise.png"
const CELL := 16.0
const RADIUS := 45.0                ## metres of grass round the focus
const CLUMPS := 330                 ## mounds a cell tries to place
const BLADES := 14                  ## blades in a crop's clump
const GROWTH := "res://assets/rojan/leaves/growth_painted.png"
const WALL_GAP := 0.55              ## metres between a wall and the grass at its foot
const MAX_SLOPE := 0.3              ## 1 - normal.y
const MAX_HEIGHT := 470.0
const SHADER := """
shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;
#include "res://shaders/bend.gdshaderinc"
#include "res://shaders/mountain_sun.gdshaderinc"
varying flat float v_sun;
uniform vec3 base_color : source_color = vec3(0.17, 0.23, 0.08);
uniform vec3 tip_color : source_color = vec3(0.33, 0.39, 0.17);
uniform vec3 dry_color : source_color = vec3(0.37, 0.34, 0.2);
uniform float radius = 30.0;
// the ground's own colour, which the far blades take, so the grass has no rim
uniform vec3 far_color : source_color = vec3(0.36, 0.35, 0.18);
varying float away;
// the season (S2)
uniform float season_dry = 0.0;
global uniform float snow_lying;
uniform float height_scale = 1.0;
uniform float bloom = 0.0;
uniform float dormant = 0.0;
// how many tips flower at full bloom, and the third flower colour
uniform float flower_rate = 0.18;
uniform vec3 flower_c : source_color = vec3(0.8, 0.2, 0.25);
varying float tint;
varying float dry;
void vertex() {
	v_sun = sun_lit(MODEL_MATRIX[3].xz);
	float up = UV.y;   // 0 at the root, 1 at the tip
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float d = distance(world.xz, CAMERA_POSITION_WORLD.xz);
	// outward the clumps get fewer and lower, each at its own distance
	away = d / radius;
	float keep = 1.0 - smoothstep(0.3, 0.97, away);
	float own = fract(INSTANCE_CUSTOM.r * 13.7);
	float grow = smoothstep(own - 0.02, own + 0.1, keep) * mix(0.6, 1.0, keep);
	VERTEX *= vec3(step(0.01, grow), grow * height_scale, step(0.01, grow));
	float t = TIME * 1.6 + world.x * 0.21 + world.z * 0.17;
	float sway = (sin(t) * 0.6 + sin(t * 2.3 + 1.7) * 0.25) * up * up * 0.09;
	VERTEX.x += sway;
	VERTEX.z += sway * 0.6;
	VERTEX = pressed(VERTEX, MODEL_MATRIX, up);
	// soft light: the blades are thin, so light them as the ground
	NORMAL = normalize(mix(NORMAL, vec3(0.0, 1.0, 0.0), 0.85));
	tint = INSTANCE_CUSTOM.r;
	dry = INSTANCE_CUSTOM.g;
}
void fragment() {
	if (!FRONT_FACING) { NORMAL = -NORMAL; }   // the engine turns a back face's light upside down
	vec3 c = mix(base_color, tip_color, smoothstep(0.0, 1.0, UV.y));
	c = mix(c, dry_color * mix(0.7, 1.0, UV.y), clamp(dry + season_dry, 0.0, 1.0));
	float lum = dot(c, vec3(0.3, 0.59, 0.11));
	c = mix(c, vec3(lum) * vec3(0.95, 0.85, 0.72), dormant * 0.75);
	// spring: a few blades flower at the tip, white, yellow or red
	float pick = fract(tint * 7.31);
	float fr = bloom * flower_rate;
	if (pick < fr && UV.y > 0.82) {
		c = pick < fr * 0.33 ? vec3(0.95, 0.92, 0.85) : (pick < fr * 0.66 ? vec3(0.95, 0.78, 0.2) : flower_c);
	}
	vec3 ground = mix(far_color, vec3(dot(far_color, vec3(0.3, 0.59, 0.11))) * vec3(0.95, 0.85, 0.72), dormant * 0.75);
	c = mix(c, ground, smoothstep(0.15, 0.85, away) * 0.8);
	// down among the blades little light gets in
	ALBEDO = c * (0.75 + tint * 0.5) * mix(mix(0.45, 1.0, smoothstep(0.0, 0.55, UV.y)), 1.0, smoothstep(0.2, 0.8, away));
	ALBEDO = mix(ALBEDO, vec3(0.62, 0.66, 0.72), snow_lying * mix(0.35, 0.8, UV.y));
	ROUGHNESS = 0.9;
	BACKLIGHT = vec3(0.08, 0.09, 0.03);
}
// as the ground is lit: the sun cut by the mountains' shadow
void light() {
	float nl = clamp(dot(NORMAL, LIGHT), 0.0, 1.0);
	DIFFUSE_LIGHT += (nl + (1.0 - nl) * BACKLIGHT) * ATTENUATION * (LIGHT_IS_DIRECTIONAL ? v_sun : 1.0) * LIGHT_COLOR / PI;
}
"""

## The tufts' own look. growth_painted.png is 4 x 3 tufts: 0-1 turf, 2 tall, 3
## seeding, 4 herbs, 5-7 herbs in yellow, white and red flower, and for a
## wood's floor 8 fern, 9 shade plants, 10 fallen leaves, 11 seedlings.
const TUFTS := """
shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled, alpha_to_coverage;
#include "res://shaders/bend.gdshaderinc"
#include "res://shaders/mountain_sun.gdshaderinc"
varying flat float v_sun;
uniform sampler2D growth : source_color, filter_linear_mipmap, repeat_disable;
uniform float radius = 45.0;
uniform float season_dry = 0.0;
global uniform float snow_lying;
// the turf is olive all year: the least of the gold in any season (crops keep their green)
const float GOLD_LEAST = 0.3;
uniform float height_scale = 1.0;
uniform float bloom = 0.0;
uniform float dormant = 0.0;
// how much of the ground is tall grass, and how much flowers at full bloom
uniform float tall_share = 0.12;
uniform float flower_rate = 0.3;
// a field of one crop: its tuft (2 or 3), green and ripe; -1 for wild ground
uniform float crop = -1.0;
uniform sampler2D noise_map : filter_linear, repeat_enable;
uniform vec3 crop_green = vec3(0.09, 0.12, 0.03);
uniform vec3 crop_ripe = vec3(0.235, 0.150, 0.052);
// the ground's own grass (rojan_terrain.gdshader), which far tufts take
uniform vec3 far_green = vec3(0.064, 0.080, 0.033);
// 1: round cushions (mound_mesh), 0: crossed cards
uniform float mound = 0.0;
varying flat float tile;
varying flat float tint;
varying flat float dry;
varying float away;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
// the ground's own, read from the same table (vnoise in rojan_terrain.gdshaderinc)
float land(vec2 p) {
	vec2 i = floor(p);
	vec2 f = p - i;
	return textureLod(noise_map, (i + f * f * (3.0 - 2.0 * f) + 0.5) / 256.0, 0.0).r;
}
void vertex() {
	v_sun = sun_lit(MODEL_MATRIX[3].xz);
	vec2 at = MODEL_MATRIX[3].xz;
	float roll = INSTANCE_CUSTOM.b;
	tint = INSTANCE_CUSTOM.r;
	// what grows here: drifts of herbs and of flowers, stands of tall grass
	float herb = smoothstep(0.52, 0.8, vnoise(at / 7.0 + 31.0));
	float tall = smoothstep(0.45, 0.75, vnoise(at / 13.0 + 57.0)) * 2.0 * tall_share;
	float drift = smoothstep(0.42, 0.72, vnoise(at / 9.0 + 83.0));
	tile = roll < 0.5 ? 0.0 : 1.0;
	float r2 = fract(roll * 17.3);
	if (r2 < tall) { tile = roll < 0.55 ? 2.0 : 3.0; }
	else if (r2 < tall + 0.05 + herb * 0.4) { tile = 4.0; }
	if (fract(roll * 53.7) < bloom * flower_rate * drift) {
		// one colour leads in each drift
		float lead = floor(vnoise(at / 23.0 + 11.0) * 2.99);
		tile = 5.0 + (tint < 0.75 ? lead : floor(tint * 11.9 - 8.9));
	}
	if (crop >= 0.0) { tile = r2 < 0.8 ? crop : 2.0; }
	// under the canopy: ferns in the damp hollows, shade plants, leaf litter
	float wood = INSTANCE_CUSTOM.a;
	if (wood > 0.0) {
		float damp = vnoise(at / 12.0 + 19.0) * 0.7 + vnoise(at / 3.5) * 0.3;
		tile = damp > 0.6 ? (r2 < 0.65 ? 8.0 : 9.0) : (r2 < 0.5 ? 10.0 : (r2 < 0.86 ? 9.0 : 11.0));
	}
	float up = UV.y;   // 0 at the root, 1 at the tip
	VERTEX.y *= tile > 7.5 ? (tile < 8.5 ? 1.5 : (tile > 10.5 ? 1.7 : 1.1)) : 1.0;
	VERTEX.xz *= tile > 7.5 && tile < 8.5 ? 1.35 : 1.0;
	VERTEX *= mound > 0.5 && (tile > 8.5 || (tile > 3.5 && tile < 7.5)) ? 0.62 : 1.0;   // small plants stay small
	VERTEX.y *= tile > 1.5 && tile < 3.5 ? 1.75 : (tile > 4.5 && tile < 7.5 ? 1.25 : 1.0);
	// the ground's dry patches (the terrain shader's own noise) are the grass's
	float n1 = land(at / 110.0);
	float n2 = land(at / 27.0);
	dry = clamp(INSTANCE_CUSTOM.g * 0.7 + smoothstep(0.45, 0.85, n1 * 0.75 + n2 * 0.3) * 0.45, 0.0, 1.0);
	float d = distance(at, CAMERA_POSITION_WORLD.xz);
	away = d / radius;
	float own = fract(tint * 13.7);
	float keep = 1.0 - smoothstep(0.35, 0.98, away);
	float grow = smoothstep(own - 0.02, own + 0.12, keep) * mix(0.65, 1.0, keep);
	VERTEX *= vec3(step(0.01, grow), grow * (tile > 7.5 ? 1.0 : height_scale), step(0.01, grow));
	// gusts cross the field; the tips lead
	float t = TIME * 1.5 + at.x * 0.11 + at.y * 0.09;
	float gust = 0.5 + 0.5 * sin(TIME * 0.45 + at.x * 0.045 + at.y * 0.03);
	float sway = (sin(t) * 0.6 + sin(t * 2.7 + tint * 6.0) * 0.3) * up * up * (0.03 + gust * 0.07);
	VERTEX.x += sway;
	VERTEX.z += sway * 0.6;
	VERTEX = pressed(VERTEX, MODEL_MATRIX, up);
	// lit as the ground it stands on
	NORMAL = normalize(mix(NORMAL, vec3(0.0, 1.0, 0.0), mix(0.88, 0.3, mound)));
	// fallen leaves are drawn from above: they lie, every card in the same place
	if (tile > 9.5 && tile < 10.5) {
		VERTEX = vec3(UV.x * 0.62 - 0.31, 0.03, UV.y * 0.62 - 0.13) * step(0.01, grow);
		NORMAL = vec3(0.0, 1.0, 0.0);
	}
	// right by the camera nothing grows up into the picture
	float room = max(CAMERA_POSITION_WORLD.y - MODEL_MATRIX[3].y - 0.5, 0.08) / max(length(MODEL_MATRIX[1].xyz), 0.01);
	VERTEX.y = mix(min(VERTEX.y, room), VERTEX.y, smoothstep(1.4, 3.0, d));
	UV = vec2((UV.x + mod(tile, 4.0)) * 0.25, (1.0 - UV.y + floor(tile / 4.0)) / 3.0);
	UV2 = vec2(0.0, up);
}
void fragment() {
	if (!FRONT_FACING) { NORMAL = -NORMAL; }   // the engine turns a back face's light upside down
	vec4 tex = texture(growth, UV);
	// the small mips lose thin blades: cut less there
	float cut = mix(0.78, 0.2, smoothstep(3.0, 26.0, length(VERTEX)));
	ALPHA = tex.a;       // edges smoothed by the multisampling, as the leaves'
	ALPHA_SCISSOR_THRESHOLD = cut * 0.5;
	ALPHA_ANTIALIASING_EDGE = cut * 0.5;
	ALPHA_TEXTURE_COORDINATE = UV * vec2(textureSize(growth, 0));
	vec3 c = tex.rgb;
	float lum = dot(c, vec3(0.3, 0.59, 0.11));
	if (tile > 3.5 && tile < 4.5 || tile > 7.5) {
		// the painted herbs are far brighter and greener than anything round them
		float calm = min(1.0, 0.15 / max(lum, 0.01));
		c = mix(vec3(lum), c, 0.5) * calm;
		lum *= calm;
	}
	// petals keep their colour: they are the only strong ones in the picture
	float petal = tile > 4.5 && tile < 7.5 ? smoothstep(0.06, 0.14, max(max(c.r - c.g * 1.3, c.b - 0.2), min(c.r, c.g) * 1.4 - 0.4)) * smoothstep(0.35, 0.5, UV2.y) : 0.0;
	// the picture gives the light; how green comes from the land
	float l = clamp(lum / (tile > 3.5 && mound < 0.5 ? 0.045 : 0.1), 0.2, 2.2);
	l = mix(1.0, l, 0.75);
	vec3 fresh = mix(vec3(0.098, 0.112, 0.034), c / max(lum, 0.01) * 0.1, 0.25);
	vec3 g = mix(fresh, vec3(0.165, 0.132, 0.06), clamp(dry * 0.45 * tint + max(season_dry, GOLD_LEAST) * (0.7 + tint * 0.35), 0.0, 1.0));
	g = mix(g, vec3(0.105, 0.088, 0.066), dormant * 0.8) * l * (0.50 + tint * 0.22) * mix(0.72, 1.08, UV2.y);
	if (mound > 0.5 && tile < 4.5) {
		// a cushion: shaded at its foot (not black, or the turf lies in scales), pale at the crown
		vec3 crown = mix(vec3(0.098, 0.122, 0.052), vec3(0.165, 0.138, 0.068), clamp(dry * 0.4 * tint + max(season_dry, GOLD_LEAST) * (0.7 + tint * 0.35), 0.0, 1.0));
		crown = mix(crown, vec3(0.150, 0.126, 0.094), dormant * 0.8) * (0.8 + tint * 0.4);
		g = mix(crown * vec3(0.52, 0.55, 0.50), crown, smoothstep(0.02, 0.8, UV2.y)) * mix(1.0, l, 0.2) * (tile > 3.5 ? 0.6 : 1.0);
	}
	if (crop >= 0.0) {
		// the photo's light on the crop's own colour, the ears palest
		g = mix(crop_green, crop_ripe, clamp(season_dry + dry * 0.3, 0.0, 1.0)) * mix(0.55, 1.15, UV2.y) * mix(1.0, l, 0.7) * (0.8 + tint * 0.4);
		g = mix(g, vec3(0.105, 0.088, 0.066), dormant * 0.8);
	}
	if (tile > 7.5) {
		// the floor's plants keep their own colours, in the canopy's shade
		bool litter = tile > 9.5 && tile < 10.5;
		vec3 leaf = litter ? mix(c, vec3(lum) * vec3(1.25, 1.0, 0.68), 0.75) * 3.6 : mix(c, vec3(lum) * vec3(0.94, 1.1, 0.55), 0.7) * 0.5;
		leaf = mix(leaf, vec3(min(lum, 0.3)) * vec3(0.78, 0.56, 0.34), (season_dry * 0.35 + dormant * 0.9) * (0.5 + tint * 0.5));
		g = leaf * (0.75 + tint * 0.5) * (mound > 0.5 ? 0.6 : 1.0);
	}
	// far tufts take the ground's own colour, so the grass has no rim
	vec3 ground = mix(far_green, vec3(dot(far_green, vec3(0.3, 0.59, 0.11))) * vec3(1.62, 1.36, 0.86), clamp(dry * 0.4 + max(season_dry, 0.42) * 0.65, 0.0, 1.0));
	ground = mix(ground, vec3(dot(far_green, vec3(0.3, 0.59, 0.11))) * vec3(0.95, 0.85, 0.72), dormant * 0.75);
	g = mix(g, ground * mix(1.0, l, 0.35), smoothstep(0.15, 0.85, away) * (tile > 7.5 ? 0.25 : 0.8));
	ALBEDO = mix(g, c * 0.72, petal);
	ALBEDO = mix(ALBEDO, vec3(0.62, 0.66, 0.72), snow_lying * mix(0.35, 0.8, UV2.y));
	ROUGHNESS = 0.9;
	BACKLIGHT = vec3(0.03, 0.04, 0.008) * UV2.y * (1.0 - petal) * (1.0 - dormant);
}
// as the ground is lit: the sun cut by the mountains' shadow
void light() {
	float nl = clamp(dot(NORMAL, LIGHT), 0.0, 1.0);
	DIFFUSE_LIGHT += (nl + (1.0 - nl) * BACKLIGHT) * ATTENUATION * (LIGHT_IS_DIRECTIONAL ? v_sun : 1.0) * LIGHT_COLOR / PI;
}
"""

var terrain: RojanTerrain
var focus: Node3D
var keep_clear: Array = []          ## [Vector2 centre, radius]: buildings
var _clear := []                    ## the same as the worker reads it: the list itself may grow meanwhile
var cells := {}                     ## Vector2i -> MultiMeshInstance3D
var _mesh: ArrayMesh
static var _tufts: Shader
var _mat: ShaderMaterial
var _radius := RADIUS
var _density := 1.0
var _cell := CELL
var _clumps := CLUMPS
var _drifts := _drift_noise()
var _job := {}                      ## the cell growing on a worker thread
## the tall-grass meadow layer (RojanMeadow), kept in step with this one
var meadow: RojanGrass


func setup(t: RojanTerrain) -> RojanGrass:
	terrain = t
	RojanForest.plan(t)
	name = "Grass"
	if not Settings.quality_at_least("medium"):
		# the low preset, on any device
		_radius = 22.0
		_density = 0.42
	elif Settings.as_phone:
		# phones: fewer tufts over a shorter reach
		_radius = 30.0
		_density = 0.7
	else:
		_radius = Settings.quality_value(RADIUS, RADIUS, 60.0, 75.0)
		_density = Settings.quality_value(1.0, 1.0, 1.5, 2.0)
	_mesh = sod_mesh(int(Settings.phone_value(6, 8)), int(Settings.phone_value(1, 2)))
	_mat = tuft_material(_radius)
	_mat.set_shader_parameter("mound", 1.0)
	meadow = RojanMeadow.new().setup_meadow(t)
	add_child(meadow)
	return self


## One tuft: `cards` crossed upright cards, `size` metres wide and high,
## each leaning out a little, in `rows` rows so it can bend. UV.y runs 0 at
## the root to 1 at the tip.
static func tuft_mesh(cards: int, rows: int, size: Vector2) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for c in cards:
		var ang := PI * c / cards + 0.3
		var side := Vector3(cos(ang), 0.0, sin(ang)) * size.x * 0.5
		var out := Vector3(-sin(ang), 0.0, cos(ang))
		var foot := out * size.x * 0.1 * (1.0 if c % 2 == 0 else -1.0)
		var lean := out * size.y * 0.32 * (1.0 if c % 2 == 0 else -1.0)
		for k in rows:
			var lo := float(k) / rows
			var hi := float(k + 1) / rows
			var a := foot + Vector3.UP * size.y * lo + lean * lo * lo
			var b := foot + Vector3.UP * size.y * hi + lean * hi * hi
			for v: Array in [[a - side, 0.0, lo], [b - side, 0.0, hi], [b + side, 1.0, hi], [a - side, 0.0, lo], [b + side, 1.0, hi], [a + side, 1.0, lo]]:
				st.set_normal(out)
				st.set_uv(Vector2(v[1], v[2]))
				st.add_vertex(v[0])
	return st.commit()


## One mound: cards round a middle, arching outward like a cushion of grass, a
## few of them standing in the centre. Its normals are a dome's, so that the
## light goes round it softly instead of catching single cards.
static func mound_mesh(cards: int, rows: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for c in cards:
		var inner := c % 2 == 1
		var ang := TAU * c / cards + (0.35 if inner else 0.0)
		var out := Vector3(cos(ang), 0.0, sin(ang))
		# the picture is a fan from one root: every card starts in the middle
		var side := Vector3(-sin(ang), 0.0, cos(ang)) * (0.30 if inner else 0.36)
		var foot := out * 0.02
		var reach := 0.24 if inner else 0.50
		var tall := 0.40 if inner else 0.27
		for k in rows:
			var q: Array = []
			for f: float in [float(k) / rows, float(k + 1) / rows]:
				var at := foot + out * reach * f * f + Vector3.UP * tall * (f if inner else sin(f * PI * 0.5) if rows > 1 else f)
				var n := (at * Vector3(1.0, 0.9, 1.0) + Vector3.UP * 0.12).normalized()
				q.append([at - side, n, 0.0, f])
				q.append([at + side, n, 1.0, f])
			for i: int in [0, 2, 3, 0, 3, 1]:
				st.set_normal(q[i][1])
				st.set_uv(Vector2(q[i][2], q[i][3]))
				st.add_vertex(q[i][0])
	return st.commit()


## One sod: small fans of blades standing every way over half a metre of
## ground, none from the same root, so that from above it is turf and not a
## star (F107). As many triangles as a mound of the same `cards` and `rows`.
static func sod_mesh(cards: int, rows: int) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for c in cards:
		var ang := TAU * (c * 0.382 + rng.randf() * 0.08)          # round by the golden cut: no two the same way
		var foot := Vector3(cos(ang), 0.0, sin(ang)) * 0.40 * sqrt((c + 0.5) / cards)
		var face := ang + rng.randf_range(0.5, 2.6)
		var side := Vector3(cos(face), 0.0, sin(face)) * rng.randf_range(0.27, 0.40)
		var lean := Vector3(-sin(face), 0.0, cos(face)) * rng.randf_range(0.10, 0.24)
		if lean.dot(foot) < 0.0:
			lean = -lean
		var tall := rng.randf_range(0.24, 0.40)
		for k in rows:
			var q: Array = []
			for f: float in [float(k) / rows, float(k + 1) / rows]:
				var at := foot + lean * f * f + Vector3.UP * tall * f
				var n := (Vector3(at.x, 0.0, at.z) * 0.9 + Vector3.UP * 0.75).normalized()
				q.append([at - side, n, 0.0, f])
				q.append([at + side, n, 1.0, f])
			for i: int in [0, 2, 3, 0, 3, 1]:
				st.set_normal(q[i][1])
				st.set_uv(Vector2(q[i][2], q[i][3]))
				st.add_vertex(q[i][0])
	return st.commit()


## The tufts' material for grass reaching `reach` metres.
static func tuft_material(reach: float) -> ShaderMaterial:
	if _tufts == null:
		_tufts = Shader.new()
		_tufts.code = TUFTS
	var m := ShaderMaterial.new()
	m.shader = _tufts
	m.set_shader_parameter("noise_map", load(NOISE))
	m.set_shader_parameter("growth", load(GROWTH))
	m.set_shader_parameter("radius", reach)
	return m


## One crop clump: `blades` tapered blades, each two segments and a tip, leaning
## out from the middle. UV.y runs 0 at the root to 1 at the tip.
static func clump_mesh(blades: int, seed_value: int, h_lo := 0.2, h_hi := 0.55, w_mul := 1.0) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for b in blades:
		var ang := rng.randf() * TAU
		var root := Vector3(cos(ang), 0.0, sin(ang)) * rng.randf_range(0.0, 0.3)
		var h := rng.randf_range(h_lo, h_hi)
		var w := rng.randf_range(0.009, 0.016) * w_mul
		var face := rng.randf() * TAU
		var side := Vector3(cos(face), 0.0, sin(face))
		var lean := Vector3(cos(ang), 0.0, sin(ang)) * rng.randf_range(0.04, 0.16)
		var n := side.cross(Vector3.UP).normalized()
		var pts: Array[Vector3] = []
		var uvs: Array[float] = []
		for k in 3:
			var f := float(k) / 3.0
			var c := root + Vector3.UP * h * f + lean * f * f
			var half := w * (1.0 - f * 0.55)
			pts.append(c - side * half)
			pts.append(c + side * half)
			uvs.append(f)
			uvs.append(f)
		var tip := root + Vector3.UP * h + lean
		for k in 2:
			var i := k * 2
			_tri(st, pts[i], pts[i + 1], pts[i + 2], uvs[i], uvs[i + 1], uvs[i + 2], n)
			_tri(st, pts[i + 1], pts[i + 3], pts[i + 2], uvs[i + 1], uvs[i + 3], uvs[i + 2], n)
		_tri(st, pts[4], pts[5], tip, uvs[4], uvs[5], 1.0, n)
	return st.commit()


static func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, ua: float, ub: float, uc: float, n: Vector3) -> void:
	for v: Array in [[a, ua], [b, ub], [c, uc]]:
		st.set_normal(n)
		st.set_uv(Vector2(0.5, v[1]))
		st.add_vertex(v[0])


func _process(_delta: float) -> void:
	if meadow:
		meadow.focus = focus
		meadow.keep_clear = keep_clear
	if focus and is_instance_valid(focus):
		_refresh(focus.global_position)


## Something was built within `r` of `at` (keep_clear has it): the grass there
## grows again round it, at once.
func clear_again(at: Vector2, r: float) -> void:
	_finish_job()
	_clear = keep_clear.duplicate()
	for c: Vector2i in cells.keys():
		var mid := (Vector2(c) + Vector2(0.5, 0.5)) * _cell
		if mid.distance_to(at) < r + _cell * 0.75:
			(cells[c] as Node).queue_free()
			_show(c, _grow(c, mid.distance_to(Vector2(focus.global_position.x, focus.global_position.z)) if focus else 0.0))
	if meadow:
		meadow.keep_clear = keep_clear
		meadow.clear_again(at, r)


## Grows every cell round `at` now (start, teleports, screenshots, tests).
func build_all_now(at: Vector3) -> void:
	_finish_job()
	_refresh(at, true)
	if meadow:
		meadow.keep_clear = keep_clear
		meadow.build_all_now(at)


static func _drift_noise() -> FastNoiseLite:
	var n := FastNoiseLite.new()
	n.seed = 41
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.frequency = 1.0 / 15.0
	n.fractal_octaves = 2
	return n


## How richly grass grows at p: 0 thin, short turf, 1 the heart of a drift.
func drift(p: Vector2) -> float:
	return smoothstep(-0.38, 0.42, _drifts.get_noise_2d(p.x, p.y))


## Whether a cell (its corner, its size) may hold any grass at all.
func _cell_wanted(_origin: Vector2) -> bool:
	return true


## Whether a clump may grow at p; `roll` is 0..1. Under the closed stand
## (RojanForest.weight) little grass grows: the canopy shades it out, so
## only one clump in five is kept in the deep wood, none thinned in the open.
func _spot_ok(p: Vector2, roll: float) -> bool:
	return roll >= RojanForest.weight(p) * 0.5


## How much of a wood's floor (ferns, shade plants, litter) grows at p, where
## the turf does not; 0 for none. Only in the slice's own stands so far
## (docs/claude/REALISM_AUDIT.md): the rest waits for the owner's word.
func _floor_at(p: Vector2, roll: float) -> float:
	if roll > 0.62 or not RojanForest.in_slice(p):
		return 0.0
	return RojanForest.weight(p)


## Keeps the cells round `at`: far ones go, the nearest missing one grows
## on a worker thread, one at a time (a cell reads the ground's height some
## 2,000 times, 10 ms and more on the main thread); `now` grows all at once.
func _refresh(at: Vector3, now := false) -> void:
	if not _job.is_empty() and BackWork.done(_job.task):
		_finish_job()
	var c0 := Vector2i(floori(at.x / _cell), floori(at.z / _cell))
	var reach := int(ceil(_radius / _cell)) + 1
	var want := {}
	var todo: Array = []
	for dz in range(-reach, reach + 1):
		for dx in range(-reach, reach + 1):
			var c := c0 + Vector2i(dx, dz)
			var mid := (Vector2(c) + Vector2(0.5, 0.5)) * _cell
			if mid.distance_to(Vector2(at.x, at.z)) > _radius + _cell * 0.75:
				continue
			if not _cell_wanted(Vector2(c) * _cell):
				continue
			want[c] = true
			if not cells.has(c):
				todo.append([mid.distance_squared_to(Vector2(at.x, at.z)), c])
	for c: Vector2i in cells.keys():
		if not want.has(c):
			var mi: Node = cells[c]
			if is_instance_valid(mi):
				mi.queue_free()
			cells.erase(c)
	if todo.is_empty() or (not now and not _job.is_empty()):
		return
	_clear = keep_clear.duplicate()
	todo.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	if now:
		for w: Array in todo:
			_show(w[1], _grow(w[1], sqrt(w[0])))
		return
	var c: Vector2i = todo[0][1]
	var away := sqrt(todo[0][0])
	var job := {"cell": c, "result": {}}
	job.task = BackWork.add(func() -> void: job.result = _grow(c, away))
	_job = job


func _finish_job() -> void:
	if _job.is_empty():
		return
	BackWork.finish(_job.task)
	if not cells.has(_job.cell):
		_show(_job.cell, _job.result)   # if it is far by now, the next pass drops it
	_job = {}


func _exit_tree() -> void:
	if not _job.is_empty():
		BackWork.drop(_job.task)
		_job = {}


## `away` is the cell's distance from the focus: far cells, which the
## shader shrinks anyway, get fewer clumps.
## Returns {buffer: the MultiMesh's floats, roots: each clump's root}. Reads
## the terrain and the rules only, so it may run on a worker thread.
func _grow(c: Vector2i, away := 0.0) -> Dictionary:
	var origin := Vector2(c) * _cell
	var mid := origin + Vector2.ONE * _cell * 0.5
	# what the whole cell is near decides which checks each clump needs
	var half_diag := _cell * 0.75
	var near_road := terrain.road_distance(mid) < RojanTerrain.ROAD_HALF + 2.0 + half_diag
	var near_trail := RojanTrails.distance(mid) < 1.0 + half_diag
	var near_river := terrain.river_distance(mid) < 10.0 + half_diag
	var near_place := false
	# the villages' own fields are green from the medium preset up; a weak
	# phone keeps its triangles for the houses
	var fields := Settings.quality_at_least("medium")
	for id: String in RojanTerrain.PLACES:
		if mid.distance_to(RojanTerrain.PLACES[id].at) < float(RojanTerrain.PLACES[id].radius) + half_diag:
			near_place = true
	var clear_here: Array = []
	for k: Array in _clear:
		if mid.distance_to(k[0]) < float(k[1]) + half_diag:
			clear_here.append(k)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(c) ^ 0x6a55
	var buf := PackedFloat32Array()
	# the roots, kept on the CPU side for checks (a headless renderer keeps
	# no MultiMesh buffer to read back)
	var roots := PackedVector3Array()
	var n := int(_clumps * _density * lerpf(1.0, 0.45, clampf((away - _cell) / _radius, 0.0, 1.0)))
	for i in n:
		var p := origin + Vector2(rng.randf(), rng.randf()) * _cell
		# of two spots the richer: the same number of tufts, but in drifts
		var other := origin + Vector2(rng.randf(), rng.randf()) * _cell
		var rich := drift(p)
		var rich2 := drift(other)
		# round the houses it is walked on and grazed: low and even, no drifts
		var share := terrain.turf_share(p) if near_place else 1.0
		if share < 1.0:
			rich *= share * 0.6
		elif rich2 > rich:
			p = other
			rich = rich2
		var yaw := rng.randf() * TAU
		var s := rng.randf_range(0.75, 1.3)
		var tint := rng.randf()
		var wood := 0.0
		if not _spot_ok(p, tint):
			# where the canopy shades the turf out, the wood's own floor grows
			wood = _floor_at(p, tint)
			if wood <= 0.0:
				continue
		if near_road and terrain.road_distance(p) < RojanTerrain.ROAD_HALF + 1.5:
			continue
		if near_trail and RojanTrails.distance(p) < (1.9 if wood > 0.0 else 0.6) + tint * 0.8:
			continue
		if near_river and terrain.river_distance(p) < 9.0:
			continue
		if near_place and (terrain.turf_share(p) <= tint * 0.3 if fields else terrain.place_at(p) != ""):
			continue
		var blocked := false
		for k: Array in clear_here:
			if on_ground_of(k, p):
				blocked = true
				break
		if blocked:
			continue
		var h := terrain.height(p.x, p.y)
		if h > MAX_HEIGHT:
			continue
		var nrm := terrain.normal(p.x, p.y, 1.5)
		var slope := 1.0 - nrm.y
		if slope > MAX_SLOPE:
			continue
		# a drift stands tall; between them low turf spreads wide
		var wide := s * (1.0 if wood > 0.0 else lerpf(1.25, 1.0, rich))
		var high := s * rng.randf_range(0.8, 1.25) * (1.0 if wood > 0.0 else lerpf(0.75, 1.25, rich))
		var b := Basis(Vector3.UP, yaw).scaled(Vector3(wide, high, wide))
		# upright, but its foot runs along the slope: no edge in the air
		b.x.y = -(nrm.x * b.x.x + nrm.z * b.x.z) / nrm.y
		b.z.y = -(nrm.x * b.z.x + nrm.z * b.z.z) / nrm.y
		var o := Vector3(p.x - origin.x, h - 0.02, p.y - origin.y)
		roots.append(o + Vector3(origin.x, 0.0, origin.y))
		# drier on slopes and higher up
		var dry := clampf(slope * 3.0 + (h - 300.0) / 300.0, 0.0, 0.8) * rng.randf_range(0.6, 1.0)
		buf.append_array([b.x.x, b.y.x, b.z.x, o.x, b.x.y, b.y.y, b.z.y, o.y, b.x.z, b.y.z, b.z.z, o.z, tint, dry, rng.randf(), wood])
	return {"buffer": buf, "roots": roots}


## Whether p is on what the keep-clear entry `k` stands on. A house says its
## real outline (RojanSettlements.clear), so grass grows up to its walls; the
## circle round it is only for trees and rocks, which need the room.
static func on_ground_of(k: Array, p: Vector2) -> bool:
	if p.distance_to(k[0]) >= float(k[1]):
		return false
	if k.size() < 4:
		return true
	var q := (p - (k[0] as Vector2)).rotated(float(k[3])).abs()
	var half: Vector2 = k[2]
	return q.x < half.x + WALL_GAP and q.y < half.y + WALL_GAP


## Puts cell c's grass (from _grow) in the scene.
func _show(c: Vector2i, data: Dictionary) -> void:
	var roots: PackedVector3Array = data.roots
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = _mesh
	mm.instance_count = roots.size()
	if not roots.is_empty():
		mm.buffer = data.buffer
	var mi := MultiMeshInstance3D.new()
	mi.name = "Grass_%d_%d" % [c.x, c.y]
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.material_override = _mat
	mi.multimesh = mm
	mi.position = Vector3(c.x * _cell, 0.0, c.y * _cell)
	mi.set_meta("roots", roots)
	add_child(mi)
	cells[c] = mi


func clump_count() -> int:
	var t := 0
	for mi: MultiMeshInstance3D in cells.values():
		if is_instance_valid(mi) and mi.multimesh:
			t += mi.multimesh.instance_count
	return t


## The season's look on the blades (S2): how dry they are, how tall they
## stand and how many flower. Only shader values change; nothing is rebuilt.
func set_season(dryness: float, height: float, bloom: float, dormant := 0.0) -> void:
	if _mat == null:
		return
	_mat.set_shader_parameter("season_dry", dryness)
	_mat.set_shader_parameter("height_scale", height)
	_mat.set_shader_parameter("bloom", bloom)
	_mat.set_shader_parameter("dormant", dormant)
	if meadow:
		meadow.set_season(dryness, height, bloom, dormant)
