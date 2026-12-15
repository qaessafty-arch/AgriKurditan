class_name ModuleKit
extends RefCounted
## Builds one mesh from many modular glTF pieces (assets/village, the
## Quaternius Medieval Village MegaKit). Every piece is appended into one
## surface per material, so a whole house draws in about eight calls
## however many walls, windows and shutters it has.
##
##   var mk := ModuleKit.new()
##   mk.add("Wall_Plaster_Straight", xform)
##   var mesh := mk.commit()

const DIR := "res://assets/village/%s.gltf"

## piece name -> Array of [Mesh, Transform3D] (the piece's own meshes).
static var _parts := {}
## material name -> the shared Material used for that name.
static var _materials := {}

var _tools := {}     # material name -> SurfaceTool
var pieces := 0


static func has_piece(piece: String) -> bool:
	return ResourceLoader.exists(DIR % piece)


## Meshes of a piece with their transforms inside the piece's scene.
static func parts(piece: String) -> Array:
	if _parts.has(piece):
		return _parts[piece]
	var out := []
	var ps := load(DIR % piece) as PackedScene
	if ps == null:
		push_error("ModuleKit: missing piece %s" % piece)
	else:
		var root := ps.instantiate()
		_collect(root, Transform3D.IDENTITY, out)
		root.free()
		for pm: Array in out:
			var m: Mesh = pm[0]
			for i in m.get_surface_count():
				var mat := m.surface_get_material(i)
				if not _materials.has(_key(mat)):
					_materials[_key(mat)] = mat
	_parts[piece] = out
	return out


static func _collect(n: Node, xf: Transform3D, out: Array) -> void:
	var t := xf
	if n is Node3D:
		t = xf * (n as Node3D).transform
	if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
		out.append([(n as MeshInstance3D).mesh, t])
	for c in n.get_children():
		_collect(c, t, out)


static func _key(mat: Material) -> String:
	if mat == null:
		return "_none"
	var k := mat.resource_name
	if k == "" and mat is BaseMaterial3D and (mat as BaseMaterial3D).albedo_texture:
		k = (mat as BaseMaterial3D).albedo_texture.resource_path.get_file()
	return k if k != "" else str(mat.get_instance_id())


## Append a piece at `xf` (the piece's origin in the target mesh's space).
func add(piece: String, xf: Transform3D) -> void:
	for p: Array in parts(piece):
		var mesh: Mesh = p[0]
		var t: Transform3D = xf * (p[1] as Transform3D)
		for s in mesh.get_surface_count():
			var mat := mesh.surface_get_material(s)
			var k := _key(mat)
			if not _materials.has(k):
				_materials[k] = mat
			var st: SurfaceTool = _tools.get(k)
			if st == null:
				st = SurfaceTool.new()
				_tools[k] = st
			st.append_from(mesh, s, t)
	pieces += 1


## Append any mesh (a BoxMesh post, a generated canopy) under a material,
## shared by name with the kit pieces ("MI_WoodTrim") or new.
## Kit materials are trim sheets: a primitive's 0..1 UVs would stretch the
## whole sheet over one face, so primitives get a copy ("<name>_Prim")
## that shows only a small patch of it.
func add_mesh(mesh: Mesh, xf: Transform3D, mat_name: String, mat: Material = null) -> void:
	if mat != null and not _materials.has(mat_name):
		_materials[mat_name] = mat
	if not _materials.has(mat_name):
		push_error("ModuleKit: no material %s" % mat_name)
		return
	if mat == null and _materials[mat_name] is BaseMaterial3D:
		var prim := mat_name + "_Prim"
		if not _materials.has(prim):
			var m := (_materials[mat_name] as BaseMaterial3D).duplicate() as BaseMaterial3D
			m.uv1_scale = Vector3(0.14, 0.14, 1.0)
			m.uv1_offset = Vector3(0.05, 0.05, 0.0)
			m.resource_name = prim
			_materials[prim] = m
		mat_name = prim
	var st: SurfaceTool = _tools.get(mat_name)
	if st == null:
		st = SurfaceTool.new()
		_tools[mat_name] = st
	for s in mesh.get_surface_count():
		st.append_from(mesh, s, xf)
	pieces += 1


func is_empty() -> bool:
	return _tools.is_empty()


## The merged mesh, one surface per material, in a stable order.
func commit() -> ArrayMesh:
	var mesh := ArrayMesh.new()
	var keys := _tools.keys()
	keys.sort()
	for k: String in keys:
		var st: SurfaceTool = _tools[k]
		st.commit(mesh)
		mesh.surface_set_material(mesh.get_surface_count() - 1, _materials[k])
	_tools.clear()
	return mesh


## Material used for a name (e.g. "MI_WindowGlass"), after any add().
static func material(name: String) -> Material:
	return _materials.get(name)
