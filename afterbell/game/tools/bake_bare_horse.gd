extends SceneTree
## Bakes the horse without its saddle and bridle, for the history chapters'
## mules and for a horse in another age's harness (run:
## godot --headless --path game -s res://tools/bake_bare_horse.gd).
##
## In horse.glb the tack is made of separate closed shapes in the same mesh as
## the body, so the body is simply the largest joined part. Saved with its
## levels of detail as assets/mounts/horse/bare.res; it wears the horse's own
## skin (the MeshInstance3D's), coats and skeleton.

const FROM := "res://assets/mounts/horse/horse.glb"
const TO := "res://assets/mounts/horse/bare.res"

var _up := PackedInt32Array()


func _init() -> void:
	var scene := (load(FROM) as PackedScene).instantiate()
	var arr := (scene.find_child("Horse", true, false) as MeshInstance3D).mesh.surface_get_arrays(0)
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	_up.resize(v.size())
	for i in v.size():
		_up[i] = i
	var at := {}
	for i in v.size():
		var k := Vector3i((v[i] * 20000.0).round())
		if at.has(k):
			_up[_root(i)] = _root(at[k])
		else:
			at[k] = i
	for t in range(0, idx.size(), 3):
		var r := _root(idx[t])
		_up[_root(idx[t + 1])] = r
		_up[_root(idx[t + 2])] = r
	var count := {}
	for t in range(0, idx.size(), 3):
		var r := _root(idx[t])
		count[r] = int(count.get(r, 0)) + 1
	var body: int = count.keys().reduce(func(a: int, b: int) -> int: return a if count[a] > count[b] else b)

	var new_of := {}
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	var keep := PackedInt32Array()
	var new_idx := PackedInt32Array()
	for t in range(0, idx.size(), 3):
		if _root(idx[t]) != body:
			continue
		for k in 3:
			var i := idx[t + k]
			if not new_of.has(i):
				new_of[i] = keep.size()
				keep.append(i)
			new_idx.append(new_of[i])
	for what in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_TANGENT, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2, Mesh.ARRAY_COLOR, Mesh.ARRAY_BONES, Mesh.ARRAY_WEIGHTS]:
		if arr[what] == null:
			continue
		var each: int = arr[what].size() / v.size()
		var part: Variant = arr[what].duplicate()
		part.resize(keep.size() * each)
		for n in keep.size():
			for e in each:
				part[n * each + e] = arr[what][keep[n] * each + e]
		out[what] = part
	out[Mesh.ARRAY_INDEX] = new_idx
	var im := ImporterMesh.new()
	im.add_surface(Mesh.PRIMITIVE_TRIANGLES, out)
	im.generate_lods(60.0, 25.0, [])
	ResourceSaver.save(im.get_mesh(), TO, ResourceSaver.FLAG_COMPRESS)
	print("bare horse: ", new_idx.size() / 3, " triangles, ", im.get_surface_lod_count(0), " levels of detail")
	quit()


func _root(i: int) -> int:
	while _up[i] != i:
		_up[i] = _up[_up[i]]
		i = _up[i]
	return i
