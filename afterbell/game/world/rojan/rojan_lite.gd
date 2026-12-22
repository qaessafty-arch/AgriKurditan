class_name RojanLite
extends RefCounted
## Rojan's rocks and props at a distance: light copies of the scans (about
## 280 triangles, coloured by vertex; tools/bake_rojan_lite.gd), merged into
## one mesh, so everything far off in a patch of ground is one draw call.
## The scans take over as soon as the patch is near: each keeps the merged
## copy as its visibility parent, so only one of the two is ever drawn.

## Metres from a patch's centre at which it turns light (low .. ultra).
const SWITCH := [75.0, 115.0, 180.0, 260.0]
const PATCH := 48.0                   ## props: one merged mesh per this many metres

static var _meshes := {}              # path -> Mesh or null
static var _mat: StandardMaterial3D


static func material() -> StandardMaterial3D:
	if _mat == null:
		_mat = StandardMaterial3D.new()
		_mat.vertex_color_use_as_albedo = true
		_mat.vertex_color_is_srgb = true
		_mat.roughness = 0.92
		_mat.metallic_specular = 0.25
		_mat.albedo_color = Color(0.86, 0.86, 0.86)   # the scans' own shading darkens them
	return _mat


static func switch_distance() -> float:
	return Settings.quality_value(SWITCH[0], SWITCH[1], SWITCH[2], SWITCH[3])


## The desert boulders and red stones are photographed bright orange: most of their colour
## is taken out, toward this country's grey-tan limestone, near and far alike.
const GREY := Vector3(1.04, 0.99, 0.9)   ## what the grey leans to
const GREYED := 0.8                      ## how much of the colour goes
const ROCK := """
shader_type spatial;
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rough_tex : filter_linear_mipmap, repeat_enable;
uniform vec3 grey;
uniform float greyed;
void fragment() {
	vec3 c = texture(albedo_tex, UV).rgb;
	ALBEDO = mix(c, vec3(dot(c, vec3(0.3, 0.59, 0.11))) * grey, greyed);
	NORMAL_MAP = texture(normal_tex, UV).rgb;
	ROUGHNESS = texture(rough_tex, UV).g;
	SPECULAR = 0.3;
}
"""


static func is_desert(path: String) -> bool:
	return path.contains("namaqualand") or path.contains("rock_07") or path.contains("rock_09")


## The near scan's own photo and normals, with the orange taken out.
static func grey_rock(m: Mesh) -> void:
	for si in m.get_surface_count():
		var was := m.surface_get_material(si) as BaseMaterial3D
		if was == null:
			continue   # done already: the meshes are shared
		var mat := ShaderMaterial.new()
		mat.shader = Shader.new()
		mat.shader.code = ROCK
		mat.set_shader_parameter("albedo_tex", was.albedo_texture)
		mat.set_shader_parameter("normal_tex", was.normal_texture)
		mat.set_shader_parameter("rough_tex", was.roughness_texture)
		mat.set_shader_parameter("grey", GREY)
		mat.set_shader_parameter("greyed", GREYED)
		m.surface_set_material(si, mat)


## The light copy of the same rock, its vertex colours greyed alike.
static func _greyed_lite(m: Mesh) -> Mesh:
	var arr := m.surface_get_arrays(0)
	var cols: PackedColorArray = arr[Mesh.ARRAY_COLOR]
	for i in cols.size():
		var c := cols[i]
		var l := c.r * 0.3 + c.g * 0.59 + c.b * 0.11
		cols[i] = Color(lerpf(c.r, l * GREY.x, GREYED), lerpf(c.g, l * GREY.y, GREYED), lerpf(c.b, l * GREY.z, GREYED), c.a)
	arr[Mesh.ARRAY_COLOR] = cols
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return out


## The light copy of a baked mesh, or null when it has none.
static func of(mesh: Mesh) -> Mesh:
	if mesh == null or mesh.resource_path == "":
		return null
	var path := mesh.resource_path.trim_suffix(".res") + "_lite.res"
	if not _meshes.has(path):
		_meshes[path] = load(path) if ResourceLoader.exists(path) else null
		if _meshes[path] and is_desert(path):
			_meshes[path] = _greyed_lite(_meshes[path])
	return _meshes[path]


## One mesh of many: `items` are [light mesh, transform].
static func merge(items: Array) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for it: Array in items:
		st.append_from(it[0], 0, it[1])
	var m := st.commit()
	m.surface_set_material(0, material())
	var mi := MeshInstance3D.new()
	mi.name = "Far"
	mi.mesh = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


## Hands `near` over to the merged copy `far` beyond `at` metres. Both must
## be in the tree. `slack`: how far `near` may be from the patch's centre.
static func swap(near: Array, far: MeshInstance3D, at: float, end: float, slack: float) -> void:
	far.visibility_range_begin = at
	far.visibility_range_end = end
	for g: GeometryInstance3D in near:
		g.visibility_range_end = minf(at + slack, g.visibility_range_end) if g.visibility_range_end > 0.0 else at + slack
		g.visibility_range_end_margin = 0.0
		g.visibility_parent = g.get_path_to(far)


## Merges the far copies of single props (MeshInstance3D children of
## `root`), patch by patch. Returns the merged meshes.
static func patch_props(root: Node3D, props: Array) -> Array[MeshInstance3D]:
	var patches := {}
	for p: Node3D in props:
		var mi := p as MeshInstance3D
		if mi == null or mi.get_parent() != root or of(mi.mesh) == null:
			continue
		# small things are dropped sooner than walls and gates
		var small := mi.visibility_range_end < 400.0
		var k := Vector3i(floori(mi.position.x / PATCH), floori(mi.position.z / PATCH), int(small))
		if not patches.has(k):
			patches[k] = []
		(patches[k] as Array).append(mi)
	var out: Array[MeshInstance3D] = []
	for k: Vector3i in patches:
		var items := []
		var end := 0.0
		for mi: MeshInstance3D in patches[k]:
			items.append([of(mi.mesh), mi.transform])
			end = maxf(end, mi.visibility_range_end)
		var far := merge(items)
		root.add_child(far)
		swap(patches[k], far, switch_distance(), end, PATCH * 0.75)
		out.append(far)
	return out
