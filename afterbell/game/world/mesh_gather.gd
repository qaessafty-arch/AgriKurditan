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
static var _lights := {}

## A box whose second longest side is shorter than this (m) is left out of
## the far copy: beam ends, sills, shutters, tools.
const FAR_SIDE := 0.5
const FAR_ERROR := 0.4     ## what the far copy may be wrong by, m

var verts := PackedVector3Array()
var normals := PackedVector3Array()
var uvs := PackedVector2Array()
var tangents := PackedFloat32Array()
var colors := PackedColorArray()     ## empty until something with colours is added
var indices := PackedInt32Array()
var far := PackedInt32Array()        ## and for a long way off: only what is large enough to be seen there
var hidden := false                  ## what is added now stands indoors: not in the far copy
var shell := false                   ## what is added now is in the far copy alone
var light := PackedInt32Array()      ## the same shapes for a distance: boxes without their cuts along x and z


## The arrays of a 1 m box cut `cuts` times along each side: only vertices, normals,
## UVs and indices are read by `add`.
static func unit_box(cuts := Vector3i.ZERO) -> Array:
	if not _units.has(cuts):
		var bm := BoxMesh.new()
		bm.size = Vector3.ONE
		bm.subdivide_width = cuts.x
		bm.subdivide_height = cuts.y
		bm.subdivide_depth = cuts.z
		_units[cuts] = bm.get_mesh_arrays()
	return _units[cuts]


## The corners of a box of `size`, in the order `box` adds them.
static func box_points(size: Vector3, cuts := Vector3i.ZERO) -> PackedVector3Array:
	return Transform3D(Basis.from_scale(size), Vector3.ZERO) * (unit_box(cuts)[Mesh.ARRAY_VERTEX] as PackedVector3Array)


func box(xf: Transform3D, size: Vector3, cuts := Vector3i.ZERO, cols := PackedColorArray()) -> void:
	var base := verts.size()
	if shell:
		for i: int in _light_box(cuts):
			far.append(base + i)
		var near := indices
		indices = PackedInt32Array()
		_join(xf * box_points(size, cuts), xf, unit_box(cuts), cols)
		indices = near
		return
	for i: int in _light_box(cuts):
		light.append(base + i)
	if not hidden and size.x + size.y + size.z - size[size.min_axis_index()] - size[size.max_axis_index()] >= FAR_SIDE:
		for i: int in _light_box(cuts):
			far.append(base + i)
	_join(xf * box_points(size, cuts), xf, unit_box(cuts), cols)


## The indices, among a cut box's own points, of the same box cut only across.
static func _light_box(cuts: Vector3i) -> PackedInt32Array:
	if cuts.x == 0 and cuts.z == 0:
		return unit_box(cuts)[Mesh.ARRAY_INDEX]
	if _lights.has(cuts):
		return _lights[cuts]
	var full := unit_box(cuts)
	var at := {}
	for i in (full[Mesh.ARRAY_VERTEX] as PackedVector3Array).size():
		at[_key(full, i)] = i
	var few := unit_box(Vector3i(0, cuts.y, 0))
	var out := PackedInt32Array()
	for i: int in few[Mesh.ARRAY_INDEX]:
		out.append(int(at[_key(few, i)]))
	_lights[cuts] = out
	return out


static func _key(arr: Array, i: int) -> Vector3i:
	var p := (arr[Mesh.ARRAY_VERTEX][i] as Vector3) + (arr[Mesh.ARRAY_NORMAL][i] as Vector3) * 4.0
	return Vector3i((p * 1000.0).round())


## Any indexed triangle arrays (a mesh's `get_mesh_arrays()`, kept by the caller).
func add(arr: Array, xf: Transform3D) -> void:
	for i: int in arr[Mesh.ARRAY_INDEX]:
		light.append(verts.size() + i)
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
## `error`: how far off the light copy may be (m), 0 for none.
func commit(out: ArrayMesh = null, error := 0.0) -> ArrayMesh:
	tangents.clear()
	var st := SurfaceTool.new()
	st.create_from_arrays(_arrays())
	st.generate_tangents()
	var lods := {}
	if error > 0.0 and light.size() < indices.size():
		lods[error] = light
	var few := far if not far.is_empty() else light.slice(0, 36)     # an empty copy is not allowed: one box stands for all
	if error > 0.0 and few.size() < light.size() * 0.7:
		lods[FAR_ERROR] = few
	if lods.is_empty():
		return st.commit(out)
	out = out if out else ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, st.commit_to_arrays(), [], lods)
	return out


## The same as it was given: shapes that brought their own tangents (none
## of them turned) and perhaps no UVs, like the ground.
func plain() -> ArrayMesh:
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, _arrays())
	return out
