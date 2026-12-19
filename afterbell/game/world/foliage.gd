class_name Foliage
extends RefCounted
## Vegetation from the CC0 Quaternius nature kit (assets/nature), drawn as
## MultiMeshes in square cells so each kind costs one draw call per visible
## cell, with the wind shader (shaders/foliage.gdshader). Rocks keep the
## kit's own material and do not sway.

const SHADER := preload("res://shaders/foliage.gdshader")
## Sway in metres at the crown, per kind. 0 = static (rocks, pebbles).
const SWAY := {
	"CommonTree": 0.35, "TwistedTree": 0.45, "DeadTree": 0.15, "Pine": 0.28, "Bush": 0.12, "Fern": 0.1,
	"Flower": 0.08, "Grass": 0.12, "Rock": 0.0, "Pebble": 0.0, "FallenLog": 0.0, "Stump": 0.0,
}

## How far bodies and blasts push a kind aside, in metres at its top
## (world/physics/world_reactions.gd). Grass parts around your legs; a
## tree's crown only answers a big blast.
const BEND := {
	"CommonTree": 0.25, "TwistedTree": 0.3, "DeadTree": 0.1, "Pine": 0.2, "Bush": 0.35, "Fern": 0.45,
	"Flower": 0.4, "Grass": 0.5, "Rock": 0.0, "Pebble": 0.0, "FallenLog": 0.0, "Stump": 0.0,
}

## Kit textures swapped per kind: the kit's bush uses the red autumn leaves
## of the twisted tree, which reads as a fire on a summer island.
## The green woods' twisted tree (TwistedTree_1_Green) is the same model
## with the common tree's green leaves; Ash keeps the red ones.
const TEXTURE_SWAP := {"Bush_Common": {"Leaves_TwistedTree_C": "Leaves_NormalTree_C"},
	"TwistedTree_1_Green": {"Leaves_TwistedTree_C": "Leaves_NormalTree_C"}}
## Kinds that are another kind's model with a variation (TEXTURE_SWAP).
const KIND_FILE := {"TwistedTree_1_Green": "TwistedTree_1"}

## Deadwood modelled for this project in Sculta (tools/models/*.sculta, as
## .glb): untextured, so the kit's bark is wrapped round each piece's long
## axis here. Kind prefix -> that axis in the model.
const BARK_WRAPPED := {"FallenLog": Vector3.RIGHT, "Stump": Vector3.UP}

static var _meshes := {}            # "name|tint" -> Mesh with wind materials
static var _materials: Array[ShaderMaterial] = []
static var _wind := 1.0
static var _wind_dir := Vector2(0.8, 0.6).normalized()
## While set (a snowy region building its vegetation), static kinds such as
## rocks get this as a second pass, so snow lies on their tops.
static var snow_pass: Material


static func bend_for(kind: String) -> float:
	for k: String in BEND:
		if kind.begins_with(k):
			return BEND[k]
	return 0.3


static func sway_for(kind: String) -> float:
	for k: String in SWAY:
		if kind.begins_with(k):
			return SWAY[k]
	return 0.1


## The kit mesh with its materials swapped for the wind shader (cached).
static func mesh(kind: String, tint := Color.WHITE) -> Mesh:
	var key := "%s|%s|%s" % [kind, tint.to_html(), snow_pass != null]
	if _meshes.has(key):
		return _meshes[key]
	var file: String = KIND_FILE.get(kind, kind)
	var path := "res://assets/nature/%s.gltf" % file
	if not ResourceLoader.exists(path):
		path = "res://assets/nature/%s.glb" % file
	if not ResourceLoader.exists(path):
		push_warning("Foliage: no %s" % path)
		return null
	var scene := (load(path) as PackedScene).instantiate()
	var mis := scene.find_children("*", "MeshInstance3D", true, false)
	if mis.is_empty():
		scene.free()
		return null
	var src: Mesh = (mis[0] as MeshInstance3D).mesh
	var m := src.duplicate() as Mesh
	scene.free()
	for prefix: String in BARK_WRAPPED:
		if kind.begins_with(prefix):
			m = bark_wrapped(src, BARK_WRAPPED[prefix])
	var sw := sway_for(kind)
	for i in m.get_surface_count():
		var old := m.surface_get_material(i) as StandardMaterial3D
		if old == null:
			continue
		if sw <= 0.0:
			if tint != Color.WHITE or snow_pass != null:
				var t := old.duplicate() as StandardMaterial3D
				t.albedo_color = t.albedo_color * tint
				t.next_pass = snow_pass
				m.surface_set_material(i, t)
			continue
		var sm := ShaderMaterial.new()
		sm.shader = SHADER
		var tex := old.albedo_texture
		var swap: Dictionary = TEXTURE_SWAP.get(kind, {})
		if tex and swap.has(tex.resource_path.get_file().get_basename()):
			tex = load("res://assets/nature/%s.png" % swap[tex.resource_path.get_file().get_basename()])
		sm.set_shader_parameter("albedo_tex", tex)
		sm.set_shader_parameter("tint", old.albedo_color * tint)
		sm.set_shader_parameter("alpha_cut", 0.5 if old.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED else 0.0)
		# Per-instance colour (autumn crowns) on leaves, needles and grass
		# blades; bark keeps its own colour.
		var tex_name := tex.resource_path.get_file() if tex else ""
		sm.set_shader_parameter("instance_tint", not tex_name.begins_with("Bark"))
		sm.set_shader_parameter("height", maxf(m.get_aabb().end.y, 0.3))
		sm.set_shader_parameter("sway", sw)
		sm.set_shader_parameter("flutter", 0.0 if kind.begins_with("Grass") else 0.035)
		sm.set_shader_parameter("wind", _wind)
		sm.set_shader_parameter("bend", bend_for(kind))
		m.surface_set_material(i, sm)
		_materials.append(sm)
	_meshes[key] = m
	return m


## The mesh again with cylindrical UVs round `axis` (two bark tiles round,
## one every 1.2 m along) and the kit's bark texture and normal map. The
## seam is unwrapped per triangle so no strip smears across it.
static func bark_wrapped(src: Mesh, axis: Vector3) -> ArrayMesh:
	var a := axis.normalized()
	var b1 := (Vector3.UP if absf(a.y) < 0.9 else Vector3.RIGHT).cross(a).normalized()
	var b2 := a.cross(b1)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for s in src.get_surface_count():
		var arr := src.surface_get_arrays(s)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var nrm: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
		var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
		if idx.is_empty():
			idx.resize(v.size())
			for i in v.size():
				idx[i] = i
		for t in range(0, idx.size() - 2, 3):
			var uvs: Array[Vector2] = []
			var fn := (v[idx[t + 1]] - v[idx[t]]).cross(v[idx[t + 2]] - v[idx[t]]).normalized()
			var cap := absf(fn.dot(a)) > 0.7
			for k in 3:
				var p := v[idx[t + k]]
				if cap:   # an end (broken or sawn): flat, across the grain
					uvs.append(Vector2(p.dot(b1), p.dot(b2)) / 0.6)
					continue
				var ang := atan2(p.dot(b2), p.dot(b1)) / TAU + 0.5
				uvs.append(Vector2(ang * 2.0, p.dot(a) / 1.2))
			# a triangle across the seam: lift its low corners by a turn
			var lo := minf(uvs[0].x, minf(uvs[1].x, uvs[2].x))
			var hi := maxf(uvs[0].x, maxf(uvs[1].x, uvs[2].x))
			if not cap and hi - lo > 1.0:
				for k in 3:
					if uvs[k].x < 1.0:
						uvs[k].x += 2.0
			for k in 3:
				st.set_normal(nrm[idx[t + k]])
				st.set_uv(uvs[k])
				st.add_vertex(v[idx[t + k]])
	st.generate_tangents()
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = load("res://assets/nature/Bark_NormalTree.png")
	mat.albedo_color = Color(0.82, 0.76, 0.7)
	mat.normal_enabled = true
	mat.normal_texture = load("res://assets/nature/Bark_NormalTree_Normal.png")
	mat.roughness = 0.95
	st.set_material(mat)
	return st.commit()


## 0 calm, 1 breeze, 2 storm. Applies to every foliage material made so far
## and to those made later.
static func set_wind(strength: float, dir := Vector2(0.8, 0.6)) -> void:
	_wind = strength
	_wind_dir = dir.normalized()
	for sm in _materials:
		sm.set_shader_parameter("wind", strength)
		sm.set_shader_parameter("wind_dir", dir.normalized())


static func wind() -> float:
	return _wind


## Where the wind blows toward (x, z), unit length.
static func wind_dir() -> Vector2:
	return _wind_dir


## Adds MultiMeshInstances for one kind to `parent`, split into cells of
## `cell` metres. Each cell is hidden past `range_end` metres.
##
## `tints`, if given, holds one colour per transform; the shader multiplies
## it in, so tinted variants of a kind still share one draw.
static func scatter(parent: Node3D, kind: String, xforms: Array[Transform3D], tint := Color.WHITE,
		cell := 32.0, range_end := 0.0, shadows := true, tints: Array[Color] = []) -> int:
	var m := mesh(kind, tint)
	if m == null or xforms.is_empty():
		return 0
	var cells := {}
	for i in xforms.size():
		var t := xforms[i]
		var k := Vector2i(floori(t.origin.x / cell + 0.5), floori(t.origin.z / cell + 0.5))
		if not cells.has(k):
			cells[k] = []
		(cells[k] as Array).append([t, tints[i] if i < tints.size() else Color.WHITE])
	for k: Vector2i in cells:
		var list: Array = cells[k]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.mesh = m
		mm.instance_count = list.size()
		for i in list.size():
			mm.set_instance_transform(i, list[i][0])
			mm.set_instance_custom_data(i, list[i][1])
		var mmi := MultiMeshInstance3D.new()
		mmi.name = "%s_%d_%d" % [kind, k.x, k.y]
		mmi.multimesh = mm
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if range_end > 0.0:
			mmi.visibility_range_end = range_end
			mmi.visibility_range_end_margin = 6.0
			mmi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		parent.add_child(mmi)
	return cells.size()
