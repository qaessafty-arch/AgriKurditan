class_name MeshGather
extends RefCounted
## Joins many shapes into one mesh on the processor alone.
##
## `SurfaceTool.append_from` takes a Mesh and reads it back from the
## graphics chip, and a new BoxMesh is sent there first: a house of a
## hundred boxes stalled the game a hundred times while Rojan loaded (B19).
## Here a box is one unit shape, stretched; other shapes come as arrays.

## Unit boxes by how often they are cut across, read once each.
static var _units := {}

var verts := PackedVector3Array()
var normals := PackedVector3Array()
var uvs := PackedVector2Array()
var tangents := PackedFloat32Array()
var colors := PackedColorArray()     ## empty until something with colours is added
var indices := PackedInt32Array()


## The arrays of a 1 m box cut across `cuts` times: only vertices, normals,
## UVs and indices are read by `add`.
static func unit_box(cuts := 0) -> Array:
	if not _units.has(cuts):
		var bm := BoxMesh.new()
		bm.size = Vector3.ONE
		bm.subdivide_height = cuts
		_units[cuts] = bm.get_mesh_arrays()
	return _units[cuts]


## The corners of a box of `size`, in the order `box` adds them.
static func box_points(size: Vector3, cuts := 0) -> PackedVector3Array:
	return Transform3D(Basis.from_scale(size), Vector3.ZERO) * (unit_box(cuts)[Mesh.ARRAY_VERTEX] as PackedVector3Array)


func box(xf: Transform3D, size: Vector3, cuts := 0, cols := PackedColorArray()) -> void:
	_join(xf * box_points(size, cuts), xf, unit_box(cuts), cols)


## Any indexed triangle arrays (a mesh's `get_mesh_arrays()`, kept by the caller).
func add(arr: Array, xf: Transform3D) -> void:
	var cols := PackedColorArray()
	if arr[Mesh.ARRAY_COLOR] != null:
		cols = arr[Mesh.ARRAY_COLOR]
	_join(xf * (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array), xf, arr, cols)


func _join(v: PackedVector3Array, xf: Transform3D, arr: Array, cols: PackedColorArray) -> void:
	var base := verts.size()
	verts.append_array(v)
	normals.append_array(Transform3D(xf.basis, Vector3.ZERO) * (arr[Mesh.ARRAY_NORMAL] as PackedVector3Array))
	if arr[Mesh.ARRAY_TEX_UV] != null:
		uvs.append_array(arr[Mesh.ARRAY_TEX_UV])
	if arr[Mesh.ARRAY_TANGENT] != null:
		tangents.append_array(arr[Mesh.ARRAY_TANGENT])
	if not cols.is_empty() or not colors.is_empty():
		var had := colors.size()
		colors.resize(base)
		for i in range(had, base):
			colors[i] = Color.WHITE
		if cols.is_empty():
			cols = PackedColorArray()
			cols.resize(v.size())
			cols.fill(Color.WHITE)
		colors.append_array(cols)
	for i: int in arr[Mesh.ARRAY_INDEX]:
		indices.append(base + i)


func _arrays() -> Array:
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = normals
	if not uvs.is_empty():
		arr[Mesh.ARRAY_TEX_UV] = uvs
	if not tangents.is_empty():
		arr[Mesh.ARRAY_TANGENT] = tangents
	if not colors.is_empty():
		arr[Mesh.ARRAY_COLOR] = colors
	arr[Mesh.ARRAY_INDEX] = indices
	return arr


## Everything gathered as one surface of `out`, with tangents worked out.
func commit(out: ArrayMesh = null) -> ArrayMesh:
	tangents.clear()
	var st := SurfaceTool.new()
	st.create_from_arrays(_arrays())
	st.generate_tangents()
	return st.commit(out)


## The same as it was given: shapes that brought their own tangents (none
## of them turned) and perhaps no UVs, like the ground.
func plain() -> ArrayMesh:
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, _arrays())
	return out
