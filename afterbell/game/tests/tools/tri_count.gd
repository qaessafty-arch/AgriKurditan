extends RefCounted
## Triangles under a node by child mesh, largest first (tools only).


static func list(root: Node) -> Array:
	var out := []
	for n in root.find_children("*", "GeometryInstance3D", true, false):
		var m: Mesh = n.mesh if n is MeshInstance3D else (n.multimesh.mesh if n is MultiMeshInstance3D and n.multimesh else null)
		if m == null:
			continue
		var tris := 0
		for s in m.get_surface_count():
			var a := m.surface_get_arrays(s)
			tris += ((a[Mesh.ARRAY_INDEX] as PackedInt32Array).size() if a[Mesh.ARRAY_INDEX] else (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()) / 3
		if n is MultiMeshInstance3D:
			tris *= maxi(n.multimesh.instance_count, 0)
		out.append([tris, n.name, n.visibility_range_begin, n.visibility_range_end, n.cast_shadow])
	out.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	return out


## What a camera sees under `root`: triangles by the path of names (numbers
## dropped), largest first. LODs are not known here, so it is the most.
static func seen(root: Node, cam: Camera3D) -> Array:
	var planes := cam.get_frustum()
	var by := {}
	for n in root.find_children("*", "GeometryInstance3D", true, false):
		if not n.is_visible_in_tree():
			continue
		var box: AABB = n.global_transform * n.get_aabb()
		var d := cam.global_position.distance_to(n.global_position if n.get_aabb().size == Vector3.ZERO else box.get_center())
		if n.visibility_range_end > 0.0 and d > n.visibility_range_end or d < n.visibility_range_begin:
			continue
		if planes.any(func(p: Plane) -> bool:
				return p.is_point_over(box.get_support(-p.normal))):
			continue
		var m: Mesh = n.mesh if n is MeshInstance3D else (n.multimesh.mesh if n is MultiMeshInstance3D and n.multimesh else null)
		if m == null:
			continue
		var tris := 0
		for s in m.get_surface_count():
			tris += (m.surface_get_array_index_len(s) if m is ArrayMesh and m.surface_get_array_index_len(s) > 0 else (m.surface_get_array_len(s) if m is ArrayMesh else 0)) / 3
		if n is MultiMeshInstance3D:
			tris *= maxi(n.multimesh.instance_count if n.multimesh.visible_instance_count < 0 else n.multimesh.visible_instance_count, 0)
		var key := ""
		var at: Node = n
		while at != root:
			key = str(at.name).rstrip("0123456789").trim_prefix("@") + "/" + key
			at = at.get_parent()
		var e: Array = by.get_or_add(key, [0, 0, INF])
		e[0] += tris
		e[1] += 1
		e[2] = minf(e[2], d)
	var out := []
	for k: String in by:
		out.append([by[k][0], by[k][1], roundi(by[k][2]), k])
	out.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	return out
