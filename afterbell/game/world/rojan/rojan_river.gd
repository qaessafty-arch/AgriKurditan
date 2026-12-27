class_name RojanRiver
extends Node3D
## Water along Rojan's river (docs/ROJAN.md). RojanTerrain carves the
## river's bed: two streams fall from the mountains at either end of its
## line and meet in a lake in the valley's low basin. The water is a level
## ribbon over that bed (RojanTerrain.water_level), broken into pieces of
## about 256 m so far ones are culled, and a disc for the lake. It has no
## collision: it is waded through.

const WIDTH := 16.0          ## metres from bank to bank
const STEP := 4.0            ## metres between cross-sections
const DRAWN := 23.0          ## the ribbon is wider than the stream: the ground cuts the shore,
## and where the land is flat it thins out past WIDTH
const ACROSS := 13            ## vertices across the stream
const PIECE := 256.0         ## metres of river per mesh
## Where the bed falls more steeply than this the stream is a cascade over
## rock: the bed is drawn wet, but no level water lies on it.
const MAX_FALL := 0.18
const SHORT_STEP := 3            # sections; shorter steps keep their water
const DEEP := 2.5               ## metres of water a vertex colour can say
const SHADER := """
shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_opaque, specular_schlick_ggx;
uniform vec3 deep : source_color = vec3(0.135, 0.205, 0.165);
uniform vec3 shallow : source_color = vec3(0.26, 0.29, 0.21);
uniform vec3 froth : source_color = vec3(0.68, 0.71, 0.70);
uniform sampler2D ripples : hint_normal, filter_linear_mipmap, repeat_enable;
uniform vec3 far_off : source_color = vec3(0.584, 0.627, 0.627);   // what it looks like seen low and far away
uniform float mirror = 1.0;                      // how much of the sky lies in it
uniform float flow = 0.9;
global uniform float rain_now;
global uniform float water_detail;
global uniform vec4 air_colour;
varying vec3 wpos;
varying float depth;
varying float steep;
varying float still;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
// rings where drops fall (as on the ground's puddles)
vec2 rings(vec2 p, float size) {
	vec2 q = p / size;
	vec2 id = floor(q);
	float t = fract(TIME * 1.1 + hash(id) * 7.0);
	vec2 at = fract(q) - 0.5 - (vec2(hash(id + 3.1), hash(id + 9.7)) - 0.5) * 0.45;
	float d = length(at);
	return at / max(d, 0.001) * sin((d - t * 0.42) * 62.0) * smoothstep(0.09, 0.0, abs(d - t * 0.42)) * (1.0 - t);
}
void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	depth = COLOR.r * 2.5;
	steep = COLOR.g;
	still = 1.0 - COLOR.b * 0.75;   // a lake barely runs
}
void fragment() {
	// UV is metres: x across, y down the stream
	float t = TIME * flow * still;
	vec2 n1 = texture(ripples, vec2(UV.x * 0.15, UV.y * 0.10 - t * 0.09)).xy * 2.0 - 1.0;
	vec2 n2 = texture(ripples, vec2(UV.x * 0.38 + 0.37, UV.y * 0.27 - t * 0.27)).xy * 2.0 - 1.0;
	vec2 n3 = texture(ripples, vec2(UV.x * 0.04 + t * 0.004, UV.y * 0.03 - t * 0.012)).xy * 2.0 - 1.0;
	float far = smoothstep(12.0, 110.0, length(VERTEX));
	vec2 n = n1 * 0.55 + n2 * mix(0.6, 0.1, far) + n3 * 0.5;
	float eye = length(VERTEX);
	if (rain_now > 0.01 && water_detail > 1.5 && eye < 26.0) {
		n += (rings(wpos.xz, 0.45) + rings(wpos.xz + 5.3, 0.28)) * 0.55 * rain_now * (1.0 - smoothstep(10.0, 26.0, eye));
	}
	NORMAL_MAP = vec3(clamp(n * 0.5 + 0.5, 0.0, 1.0), 1.0);
	NORMAL_MAP_DEPTH = mix(0.55, 0.3, far) + steep * 0.5;
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
	vec3 body = mix(shallow, deep, smoothstep(0.1, 1.0, depth));
	// white water: along the fall, and a thin broken line at the banks
	float grain = n1.x * 0.6 + n2.y * 0.8 + 0.5;
	float foam = smoothstep(0.7, 1.3, grain + steep * 0.42) * smoothstep(0.05, 0.4, steep);
	foam = max(foam, smoothstep(0.6, 1.0, grain) * smoothstep(0.2, 0.06, depth) * (0.12 + steep));
	// far rapids are white threads in dark water, not one white sheet
	foam *= mix(1.0, 0.4, far);
	ALBEDO = mix(mix(body, mix(far_off, air_colour.rgb * 1.6, air_colour.a), fres * far), froth, foam);
	ROUGHNESS = mix(mix(0.07, 0.4, far), 0.6, foam);
	// seen low, the valley's dark sides lie in it, not the pale sky at the
	// horizon the engine would mirror there: that made it look like tarmac
	SPECULAR = mix(0.35, 0.18, fres) * mix(1.0, 0.75, far) * mirror;
	ALPHA = smoothstep(0.0, 0.14, depth) * mix(mix(0.42, 0.93, smoothstep(0.1, 1.1, depth)), 0.97, max(fres, foam));
}
"""

var terrain: RojanTerrain
var pieces: Array[MeshInstance3D] = []
var length := 0.0            ## metres of river laid


func build(t: RojanTerrain) -> RojanRiver:
	terrain = t
	var mat := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = SHADER
	mat.shader = sh
	var noise := FastNoiseLite.new()
	noise.frequency = 0.02
	var tex := NoiseTexture2D.new()
	tex.noise = noise
	tex.seamless = true
	tex.as_normal_map = true
	tex.bump_strength = 6.0
	tex.width = 256
	tex.height = 256
	mat.set_shader_parameter("ripples", tex)
	# walk the chain, one cross-section every STEP metres
	var all: Array = []           # [centre, sideways, metres along]
	var ok: Array[bool] = []
	var along := 0.0
	var chain: Array = RojanTerrain.river_line()
	for i in chain.size() - 1:
		var a: Vector2 = chain[i]
		var b: Vector2 = chain[i + 1]
		var dir := (b - a).normalized()
		var seg := a.distance_to(b)
		var t0 := 0.0
		while t0 < seg:
			var c := a + dir * t0
			var fall := absf(terrain.water_level(c - dir * 6.0, WIDTH) - terrain.water_level(c + dir * 6.0, WIDTH)) / 12.0
			all.append([c, Vector2(-dir.y, dir.x), along])
			# the lake's own disc covers its water; a cascade breaks the stream
			ok.append(terrain.inside(c, 40.0) and fall <= MAX_FALL
					and not _in_lake(c))
			t0 += STEP
			along += STEP
	# square to the bend, not to the segment, or the ribbon folds over itself
	for i in all.size():
		var on: Vector2 = (all[mini(i + 2, all.size() - 1)][0] as Vector2 - all[maxi(i - 2, 0)][0]).normalized()
		all[i][1] = Vector2(-on.y, on.x)
	# a step of a few sections reads as a dam of dry gravel: keep the water
	# running over it (the lake and the map's edge still break it)
	var k := 0
	while k < ok.size():
		if ok[k]:
			k += 1
			continue
		var e := k
		while e < ok.size() and not ok[e]:
			e += 1
		if k > 0 and e < ok.size() and e - k <= SHORT_STEP:
			var fill := true
			for m in range(k, e):
				var c: Vector2 = all[m][0]
				fill = fill and terrain.inside(c, 40.0) \
						and not _in_lake(c)
			if fill:
				for m in range(k, e):
					ok[m] = true
		k = e
	var sections: Array = []
	for m in all.size():
		if ok[m]:
			sections.append(all[m])
		elif not sections.is_empty() and sections[-1] != null:
			sections.append(null)
	var run: Array = []
	for sec: Variant in sections + [null]:
		if sec != null:
			run.append(sec)
			continue
		if run.size() >= 4:
			length += float(run.size()) * STEP
			var start := 0
			while start < run.size() - 1:
				var end := mini(start + int(PIECE / STEP), run.size() - 1)
				_piece(run, start, end, mat)
				start = end
		run = []
	_lake(mat)
	# the Long Lake: deep blue-green, holding the hills more than the sky
	var wide := mat.duplicate() as ShaderMaterial
	wide.set_shader_parameter("deep", Color("24434a"))
	wide.set_shader_parameter("shallow", Color("667a6b"))
	wide.set_shader_parameter("far_off", Color("5b7480"))
	wide.set_shader_parameter("mirror", 0.42)
	add_child(RojanLake.new().build(terrain, wide))
	return self


## Whether the lake's own water covers the stream here: all of its middle,
## and as far as its shore where the stream leaves level with it.
func _in_lake(c: Vector2) -> bool:
	var d := c.distance_to(terrain.lake_at)
	return d < RojanTerrain.LAKE_RADIUS - 6.0 or (d < RojanTerrain.LAKE_SHORE - 8.0 and terrain.water_level(c, WIDTH) < terrain.lake_level + 0.3)


## The water's depth and fall at a vertex, as the shader reads them.
func _colour(p: Vector2, level: float, fall: float, lake := 0.0) -> Color:
	return Color(clampf((level - terrain.height(p.x, p.y)) / DEEP, 0.0, 1.0), clampf(fall / MAX_FALL, 0.0, 1.0), lake)


## The lake where the two streams meet: level rings out to the shore, which
## is wherever the ground comes up through them.
func _lake(mat: Material) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c := terrain.lake_at
	var y := terrain.lake_level
	var n := 48
	var rings := 12
	for r in rings + 1:
		for i in n + 1:
			var q := c + Vector2.from_angle(TAU * i / n) * RojanTerrain.LAKE_SHORE * float(r) / rings
			st.set_uv(q)
			st.set_normal(Vector3.UP)
			st.set_color(_colour(q, y, 0.0, 1.0))
			st.add_vertex(Vector3(q.x, y, q.y))
	for r in rings:
		for i in n:
			var a := r * (n + 1) + i
			var b := a + n + 1
			for v: int in [a, b, a + 1, a + 1, b, b + 1]:
				st.add_index(v)
	st.generate_tangents()
	var mi := MeshInstance3D.new()
	mi.name = "Lake"
	mi.mesh = st.commit()
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 2000.0
	add_child(mi)
	pieces.append(mi)


func _piece(sections: Array, from: int, to: int, mat: Material) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(from, to + 1):
		var c: Vector2 = sections[i][0]
		var side: Vector2 = sections[i][1]
		var along: float = sections[i][2]
		var level := terrain.water_level(c, WIDTH)
		var next: Vector2 = sections[mini(i + 1, to)][0]
		var last: Vector2 = sections[maxi(i - 1, from)][0]
		var fall := absf(terrain.water_level(next, WIDTH) - terrain.water_level(last, WIDTH)) / maxf(1.0, next.distance_to(last))
		for k in ACROSS:
			var u := float(k) / float(ACROSS - 1)
			var p := c + side * (u - 0.5) * DRAWN
			st.set_uv(Vector2(u * DRAWN, along))
			st.set_normal(Vector3.UP)
			var tint := _colour(p, level, fall)
			tint.r *= smoothstep(DRAWN * 0.5, WIDTH * 0.5, absf(u - 0.5) * DRAWN)
			st.set_color(tint)
			st.add_vertex(Vector3(p.x, level, p.y))
	var rows := to - from + 1
	for r in rows - 1:
		for k in ACROSS - 1:
			var i0 := r * ACROSS + k
			var i1 := i0 + 1
			var i2 := i0 + ACROSS
			var i3 := i2 + 1
			st.add_index(i0); st.add_index(i2); st.add_index(i1)
			st.add_index(i1); st.add_index(i2); st.add_index(i3)
	st.generate_tangents()
	var mi := MeshInstance3D.new()
	mi.name = "River%d" % pieces.size()
	mi.mesh = st.commit()
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 1400.0
	add_child(mi)
	pieces.append(mi)


## The water's surface over p, or NAN when p is not in the stream.
func surface_at(p: Vector2) -> float:
	return terrain.water_level(p, WIDTH * 0.5)
