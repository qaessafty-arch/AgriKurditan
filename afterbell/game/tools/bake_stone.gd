extends SceneTree
## Makes RojanStones' small stone from the scanned rock_07 (Poly Haven, CC0):
## its own detail level of about 150 triangles, its photo and normals kept.
## Needs a renderer (the level is read back from it):
##   xvfb-run godot --path game --rendering-method mobile -s res://tools/bake_stone.gd
const SRC := "res://assets/rojan/rocks/rock_07/rock_07_game.res"
const OUT := "res://assets/rojan/rocks/rock_07/rock_07_stone.res"
const MOST := 170


func _init() -> void:
	var m: ArrayMesh = load(SRC)
	var data := RenderingServer.mesh_get_surface(m.get_rid(), 0)
	var a := m.surface_get_arrays(0)
	var best := PackedInt32Array()
	for lod: Dictionary in data.get("lods", []):
		var raw: PackedByteArray = lod.index_data
		var idx := PackedInt32Array()
		var wide := int(data.vertex_count) > 65535
		for i in raw.size() / (4 if wide else 2):
			idx.append(raw.decode_u32(i * 4) if wide else raw.decode_u16(i * 2))
		print("level ", idx.size() / 3)
		if best.is_empty() or idx.size() / 3 >= MOST or best.size() / 3 > MOST:
			best = idx
	# only the points it uses, middle at the origin, one unit long
	var box := m.get_aabb()
	var k := 1.0 / box.get_longest_axis_size()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in best:
		st.set_normal(a[Mesh.ARRAY_NORMAL][i])
		st.set_uv(a[Mesh.ARRAY_TEX_UV][i])
		st.add_vertex(((a[Mesh.ARRAY_VERTEX][i] as Vector3) - box.get_center()) * k)
	st.index()
	st.generate_tangents()
	print("stone ", best.size() / 3, " triangles, ", ResourceSaver.save(st.commit(), OUT, ResourceSaver.FLAG_COMPRESS))
	quit()
