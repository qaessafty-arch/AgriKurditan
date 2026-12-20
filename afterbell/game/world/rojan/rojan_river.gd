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
const ACROSS := 6            ## vertices across the stream
const PIECE := 256.0         ## metres of river per mesh
## Where the bed falls more steeply than this the stream is a cascade over
## rock: the bed is drawn wet, but no level water lies on it.
const MAX_FALL := 0.18
const SHORT_STEP := 3            # sections; shorter steps keep their water
const SHADER := """
shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_opaque, specular_schlick_ggx;
uniform vec4 deep : source_color = vec4(0.05, 0.09, 0.09, 1.0);
uniform vec4 shallow : source_color = vec4(0.2, 0.22, 0.18, 1.0);
uniform sampler2D ripples : hint_normal, filter_linear_mipmap, repeat_enable;
uniform float flow = 0.35;
varying float edge;
void vertex() {
	edge = UV.x;
}
void fragment() {
	// UV.x runs bank to bank (0..1), UV.y down the stream in metres
	float bank = 1.0 - abs(edge * 2.0 - 1.0);
	vec2 a = vec2(UV.x * 3.0, UV.y * 0.12 - TIME * flow * 0.12);
	vec2 b = vec2(UV.x * 5.0 + 0.37, UV.y * 0.21 - TIME * flow * 0.2);
	vec3 n = normalize(texture(ripples, a).xyz * 2.0 - 1.0 + texture(ripples, b).xyz * 2.0 - 1.0);
	NORMAL_MAP = n * 0.5 + 0.5;
	NORMAL_MAP_DEPTH = 0.25;
	// clear water: looked into from above it shows its dark bed, at a low
	// angle it is a mirror of the sky (the reflection comes from the sky's
	// radiance through the specular term)
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
	ALBEDO = mix(shallow.rgb, deep.rgb, smoothstep(0.0, 0.6, bank)) * (1.0 - fres * 0.8);
	ROUGHNESS = 0.04;
	SPECULAR = 0.5;
	ALPHA = smoothstep(0.0, 0.3, bank) * mix(0.45 + 0.35 * bank, 0.97, fres);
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
					and c.distance_to(terrain.lake_at) > RojanTerrain.LAKE_RADIUS - 6.0)
			t0 += STEP
			along += STEP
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
						and c.distance_to(terrain.lake_at) > RojanTerrain.LAKE_RADIUS - 6.0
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
	return self


## The lake where the two streams meet: a level disc, its rim tucked under
## the banks.
func _lake(mat: Material) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c := terrain.lake_at
	var y := terrain.lake_level
	var n := 48
	var r := RojanTerrain.LAKE_RADIUS + 6.0
	for i in n:
		var a0 := TAU * i / n
		var a1 := TAU * (i + 1) / n
		for v: Array in [[Vector2.ZERO, 1.0], [Vector2(cos(a1), sin(a1)) * r, 0.0], [Vector2(cos(a0), sin(a0)) * r, 0.0]]:
			var q: Vector2 = c + v[0]
			# UV.x as the stream's banks: 0.5 in the middle, 0 at the rim
			st.set_uv(Vector2(0.5 - (1.0 - float(v[1])) * 0.5, q.y))
			st.set_normal(Vector3.UP)
			st.add_vertex(Vector3(q.x, y, q.y))
	st.generate_tangents()
	var mi := MeshInstance3D.new()
	mi.name = "Lake"
	mi.mesh = st.commit()
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 2000.0
	add_child(mi)
	pieces.append(mi)
	length += 0.0


func _piece(sections: Array, from: int, to: int, mat: Material) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(from, to + 1):
		var c: Vector2 = sections[i][0]
		var side: Vector2 = sections[i][1]
		var along: float = sections[i][2]
		var level := terrain.water_level(c, WIDTH)
		for k in ACROSS:
			var u := float(k) / float(ACROSS - 1)
			var p := c + side * (u - 0.5) * WIDTH
			st.set_uv(Vector2(u, along))
			st.set_normal(Vector3.UP)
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
