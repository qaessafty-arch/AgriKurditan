class_name RojanRiver
extends Node3D
## Water along Rojan's river (docs/ROJAN.md, Stage 5b). The valley floor
## has no carved channel, so the water is a shallow stream that lies on the
## ground: a ribbon following RojanTerrain.RIVER, each vertex a few
## centimetres over the terrain, broken into pieces of about 256 m so the
## far ones are culled. The water has no collision: it is waded through.

const WIDTH := 16.0          ## metres from bank to bank
const STEP := 4.0            ## metres between cross-sections
const ACROSS := 6            ## vertices across the stream
const LIFT := 0.3            ## the surface above the ground (the far ground is coarser)
const PIECE := 256.0         ## metres of river per mesh
const SHADER := """
shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_opaque, specular_schlick_ggx;
uniform vec4 deep : source_color = vec4(0.07, 0.12, 0.11, 1.0);
uniform vec4 shallow : source_color = vec4(0.20, 0.23, 0.17, 1.0);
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
	NORMAL_MAP_DEPTH = 0.35;
	ALBEDO = mix(shallow.rgb, deep.rgb, smoothstep(0.0, 0.6, bank));
	ROUGHNESS = 0.14;
	SPECULAR = 0.3;
	ALPHA = smoothstep(0.0, 0.25, bank) * 0.82;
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
	var sections: Array = []      # [centre, sideways, metres along]
	var along := 0.0
	var chain: Array = RojanTerrain.RIVER
	for i in chain.size() - 1:
		var a: Vector2 = chain[i]
		var b: Vector2 = chain[i + 1]
		var dir := (b - a).normalized()
		var seg := a.distance_to(b)
		var t0 := 0.0
		while t0 < seg:
			var c := a + dir * t0
			if terrain.inside(c, 40.0):
				sections.append([c, Vector2(-dir.y, dir.x), along])
			t0 += STEP
			along += STEP
	length = float(sections.size()) * STEP
	var start := 0
	while start < sections.size() - 1:
		var end := mini(start + int(PIECE / STEP), sections.size() - 1)
		_piece(sections, start, end, mat)
		start = end
	return self


func _piece(sections: Array, from: int, to: int, mat: Material) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(from, to + 1):
		var c: Vector2 = sections[i][0]
		var side: Vector2 = sections[i][1]
		var along: float = sections[i][2]
		for k in ACROSS:
			var u := float(k) / float(ACROSS - 1)
			var p := c + side * (u - 0.5) * WIDTH
			st.set_uv(Vector2(u, along))
			st.set_normal(Vector3.UP)
			st.add_vertex(Vector3(p.x, terrain.height(p.x, p.y) + LIFT, p.y))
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
	if terrain.river_distance(p) > WIDTH * 0.5:
		return NAN
	return terrain.height(p.x, p.y) + LIFT
