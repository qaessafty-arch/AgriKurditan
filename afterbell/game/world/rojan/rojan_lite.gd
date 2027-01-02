class_name RojanLite
extends RefCounted
## Rojan's rocks and props at a distance: light copies of the scans (about
## 280 triangles, coloured by vertex; tools/bake_rojan_lite.gd), merged into
## one mesh, so everything far off in a patch of ground is one draw call.
## The scans take over as soon as the patch is near: each keeps the merged
## copy as its visibility parent, so only one of the two is ever drawn.

## Metres from a patch's centre at which it turns light (low .. ultra).
const SWITCH := [75.0, 115.0, 180.0, 260.0]
const SWITCH_PHONE := 34.0             ## a phone at medium
const PROPS_NEAR := 80.0              ## a jar or a ladder is a few pixels tall beyond this: a town has hundreds (F115)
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
	return Settings.phone_value(SWITCH_PHONE, _switch_for_preset())


static func _switch_for_preset() -> float:
	return Settings.quality_value(SWITCH[0], SWITCH[1], SWITCH[2], SWITCH[3])


## The desert boulders and red stones are photographed bright orange, and
## the painted kit's rocks are mint: most of their colour
## is taken out, toward this country's grey-tan limestone, near and far alike.
const GREY := Vector3(1.04, 0.99, 0.9)   ## what the grey leans to
const PAINTED := 1.0                     ## the painted rocks: as light as the scans
const GREYED := 0.8                      ## how much of the colour goes
const ROCK := """
shader_type spatial;
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rough_tex : filter_linear_mipmap, repeat_enable;
uniform vec3 grey;
uniform float greyed;
%s
void vertex() {
	v_moss = in_woods((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz) * faces(normalize(mat3(MODEL_MATRIX) * NORMAL));
}
void fragment() {
	vec3 c = texture(albedo_tex, UV).rgb;
	ALBEDO = mix(c, vec3(dot(c, vec3(0.3, 0.59, 0.11))) * grey, greyed);
	ALBEDO = mossy(ALBEDO, v_moss);
	NORMAL_MAP = texture(normal_tex, UV).rgb;
	ROUGHNESS = texture(rough_tex, UV).g;
	SPECULAR = 0.3;
}
"""


static func is_desert(path: String) -> bool:
	return path.contains("namaqualand") or path.contains("boulder_01") or path.contains("rock_07") or path.contains("rock_09") or path.contains("painted/boulder") or path.contains("painted/stone") or path.contains("painted/pebble")


## What the grey of this rock leans to, and how dark it is.
static func grey_of(m: Mesh) -> Vector3:
	return GREY * PAINTED if m.resource_path.contains("/painted/") else GREY


## The near scan's own photo and normals, with the orange taken out.
static func grey_rock(m: Mesh) -> void:
	for si in m.get_surface_count():
		var was := m.surface_get_material(si) as BaseMaterial3D
		if was == null:
			continue   # done already: the meshes are shared
		var mat := ShaderMaterial.new()
		mat.shader = Shader.new()
		mat.shader.code = ROCK % (RojanMoss.vertex_code() + RojanMoss.FRAGMENT)
		mat.set_shader_parameter("albedo_tex", was.albedo_texture)
		mat.set_shader_parameter("normal_tex", was.normal_texture)
		mat.set_shader_parameter("rough_tex", was.roughness_texture)
		mat.set_shader_parameter("grey", grey_of(m))
		mat.set_shader_parameter("greyed", 0.96 if m.resource_path.contains("/painted/") else GREYED)
		m.surface_set_material(si, mat)


## The light copy of the same rock, its vertex colours greyed alike.
static func _greyed_lite(m: Mesh) -> Mesh:
	var arr := m.surface_get_arrays(0)
	var cols: PackedColorArray = arr[Mesh.ARRAY_COLOR]
	var grey := grey_of(m)
	var greyed := 0.96 if m.resource_path.contains("/painted/") else GREYED
	for i in cols.size():
		var c := cols[i].srgb_to_linear()      # as the near rock's shader does it: greyed as sRGB the far ones were black
		var l := c.r * 0.3 + c.g * 0.59 + c.b * 0.11
		cols[i] = Color(lerpf(c.r, l * grey.x, greyed), lerpf(c.g, l * grey.y, greyed), lerpf(c.b, l * grey.z, greyed), c.a).linear_to_srgb()
	arr[Mesh.ARRAY_COLOR] = cols
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return out


## The light copy of a baked mesh, or null when it has none.
static func of(mesh: Mesh) -> Mesh:
	if mesh == null or (mesh.resource_path == "" and not mesh.has_meta("baked")):
		return null
	var path := str(mesh.get_meta("baked", mesh.resource_path)).trim_suffix(".res") + "_lite.res"
	if not _meshes.has(path):
		_meshes[path] = load(path) if ResourceLoader.exists(path) else null
		if _meshes[path] and is_desert(path):
			_meshes[path] = _greyed_lite(_meshes[path])
	return _meshes[path]


## The scan drawn from its own quarter-detail level, for a phone at medium.
## The engine never picks these levels itself: the baked files write their
## error as 12, 24, 48 metres, so they would only show kilometres away.
## A light scan (under HEAVY triangles) is returned as it is.
const HEAVY := 2000
const QUARTER := 0.32

static func quarter(mesh: Mesh) -> Mesh:
	if mesh == null or mesh.resource_path == "" or not mesh is ArrayMesh:
		return mesh
	var data: Array[Dictionary] = []
	var tris := 0
	for s in mesh.get_surface_count():
		data.append(RenderingServer.mesh_get_surface(mesh.get_rid(), s))
		tris += int(data[s].get("index_count", 0)) / 3
	if tris < HEAVY:
		return mesh
	var out := ArrayMesh.new()
	for s in data.size():
		var a := mesh.surface_get_arrays(s)
		var full: int = data[s].index_count
		var wide := int(data[s].vertex_count) > 65535
		for lod: Dictionary in data[s].get("lods", []):
			var raw: PackedByteArray = lod.index_data
			var count := raw.size() / (4 if wide else 2)
			if count > full * QUARTER:
				continue
			var idx := PackedInt32Array()
			idx.resize(count)
			for i in count:
				idx[i] = raw.decode_u32(i * 4) if wide else raw.decode_u16(i * 2)
			a[Mesh.ARRAY_INDEX] = idx
			break
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		out.surface_set_material(s, mesh.surface_get_material(s))
	out.set_meta("baked", mesh.resource_path)
	return out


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
		swap(patches[k], far, minf(switch_distance(), PROPS_NEAR) if k.z == 1 else switch_distance(), end, PATCH * 0.75)
		out.append(far)
	return out


## The plants of a kind a phone draws: those of at most LEAN_TRIS triangles.
## One bush of 8,500 made a dozen cells cost more than the market town.
const LEAN_TRIS := 2700
static var _few_of := {}

static func light_ones(kind: String, all: Array) -> Array:
	if not _few_of.has(kind):
		var few: Array = []
		for i in all.size():
			var n := 0
			for s in (all[i] as Mesh).get_surface_count():
				n += (all[i] as ArrayMesh).surface_get_array_index_len(s) / 3 if all[i] is ArrayMesh else 0
			if n <= LEAN_TRIS:
				few.append(i)
		_few_of[kind] = few if not few.is_empty() else range(all.size())
	return _few_of[kind]
