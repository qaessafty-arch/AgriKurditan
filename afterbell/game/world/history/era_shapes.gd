class_name EraShapes
extends RefCounted
## The shapes EraThings' things are put together from that no engine mesh
## gives: a box with eased edges, something stuffed.


## A box whose edges are eased by `r`, as pressed sheet and worn timber are:
## the light runs round them. 44 triangles.
static func eased(size: Vector3, r: float, shade: float) -> Array:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var uv := PackedVector2Array()
	var c := PackedColorArray()
	var idx := PackedInt32Array()
	var half := size * 0.5
	# a corner has three points, one on each face that meets there
	for i in 8:
		var s := Vector3(1 if i & 1 else -1, 1 if i & 2 else -1, 1 if i & 4 else -1)
		for face in 3:
			var p := s * (half - Vector3.ONE * r)
			p[face] = s[face] * half[face]
			v.append(p)
			var way := Vector3.ZERO
			way[face] = s[face]
			n.append(way)
			uv.append(Vector2(p[(face + 1) % 3], p[(face + 2) % 3]))
			c.append(Color(shade, shade, shade))
	var tri := func(a: int, b: int, d: int) -> void:
		# whichever way round it is given, it faces out
		var flat := (v[b] - v[a]).cross(v[d] - v[a])
		idx.append_array([a, d, b] if flat.dot(n[a] + n[b] + n[d]) > 0.0 else [a, b, d])
	for face in 3:
		var e := 1 << ((face + 1) % 3)
		var f := 1 << ((face + 2) % 3)
		for i in 8:
			if i & e or i & f:
				continue
			tri.call(i * 3 + face, (i | e) * 3 + face, (i | e | f) * 3 + face)
			tri.call(i * 3 + face, (i | e | f) * 3 + face, (i | f) * 3 + face)
		# the four edges that run along this face's own way
		for i in 8:
			if i & (1 << face):
				continue
			var j := i | (1 << face)
			var p := (face + 1) % 3
			var q := (face + 2) % 3
			tri.call(i * 3 + p, j * 3 + p, j * 3 + q)
			tri.call(i * 3 + p, j * 3 + q, i * 3 + q)
	for i in 8:
		tri.call(i * 3, i * 3 + 1, i * 3 + 2)
	return _arrays(v, n, uv, c, idx)


## Something stuffed or folded: full in the middle, drawn in at the edges,
## quilted in rows if `rows` says so. `side` 1 its upper half, -1 its lower.
static func stuffed(size: Vector3, side: float, shade: float, rows: int, fine: int) -> Array:
	var pm := PlaneMesh.new()
	pm.size = Vector2(2, 2)
	pm.subdivide_width = fine
	pm.subdivide_depth = fine / 2
	var arr := pm.get_mesh_arrays()
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var c := PackedColorArray()
	for i in v.size():
		var p := Vector2(v[i].x, v[i].z)
		var full := pow(maxf(0.0, (1.0 - pow(absf(p.x), 6.0)) * (1.0 - pow(absf(p.y), 6.0))), 0.42)
		var seam := absf(sin(p.x * PI * rows * 0.5)) if rows > 0 else 1.0
		var high := full * lerpf(0.80, 1.0, sqrt(seam)) + 0.03 * sin(p.x * 5.0 + size.x * 31.0) * full
		# its corners are pulled in a little
		var way := p * (1.0 - 0.05 * p.x * p.x * p.y * p.y)
		v[i] = Vector3(way.x * size.x, high * size.y * side, way.y * size.z * side) * 0.5
		n[i] = (Vector3(pow(p.x, 7.0) * 1.6, maxf(full, 0.15) * side, pow(p.y, 7.0) * 1.6 * side)).normalized()
		var k := shade * lerpf(0.55, 1.0, full) * lerpf(0.82, 1.0, sqrt(seam)) * (1.0 if side > 0.0 else 0.8)
		c.append(Color(k, k, k))
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_COLOR] = c
	return arr


static func _arrays(v: PackedVector3Array, n: PackedVector3Array, uv: PackedVector2Array, c: PackedColorArray, idx: PackedInt32Array) -> Array:
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_COLOR] = c
	arr[Mesh.ARRAY_INDEX] = idx
	return arr
