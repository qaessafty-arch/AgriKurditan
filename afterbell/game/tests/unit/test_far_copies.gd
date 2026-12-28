extends TestCase
## What is drawn a long way off costs little: a house's far copy and a
## phone's grass tufts.


func _lods(m: ArrayMesh) -> Array:
	var out := []
	for i in m.get_surface_count():
		var d := RenderingServer.mesh_get_surface(m.get_rid(), i)
		var wide := m.surface_get_array_len(i) > 65535
		var least := m.surface_get_array_index_len(i) / 3
		for l: Dictionary in d.get("lods", []):
			least = mini(least, l.index_data.size() / (12 if wide else 6))
		out.append([m.surface_get_array_index_len(i) / 3, least])
	return out


func test_a_far_house_is_a_shell_with_its_own_outline() -> void:
	for spec: Array in [["stone", 6.2, 5.2, "hall"], ["plaster", 7.0, 6.0, "two_room"], ["stone", 6.0, 5.0, "yard"]]:
		var n := RojanHouse.build(spec[0], spec[1], spec[2], 2.7, 77, spec[3])
		var m := (n.get_node("Mesh") as MeshInstance3D).mesh as ArrayMesh
		var full := 0
		var far := 0
		for pair: Array in _lods(m):
			full += pair[0]
			far += pair[1]
		assert_true(full > 3000, "all of it near (%d)" % full)
		assert_true(far < 900 and far > 40, "%s: a few hundred far off (%d of %d)" % [spec[3], far, full])
		n.free()


func test_the_shell_is_not_drawn_near() -> void:
	var g := MeshGather.new()
	g.box(Transform3D.IDENTITY, Vector3(2, 2, 0.2))
	var near := g.indices.size()
	g.shell = true
	g.box(Transform3D(Basis.IDENTITY, Vector3(5, 0, 0)), Vector3.ONE)
	g.shell = false
	g.hidden = true
	g.box(Transform3D(Basis.IDENTITY, Vector3(9, 0, 0)), Vector3.ONE)
	assert_eq(g.indices.size(), near + 36, "near: the wall and what is indoors")
	for i in g.indices:
		assert_true(absf(g.verts[i].x - 5.0) > 1.0, "not the shell")
	assert_eq(g.far.size(), 72, "far: the wall and the shell")
	for i in g.far:
		assert_true(g.verts[i].x < 7.0, "not what is indoors")


func test_a_phones_tuft_keeps_its_shape_with_half_the_blades() -> void:
	for of: Array in [["tussock", 0], ["tussock", 1], ["straw", 0]]:
		var path := "%s %d" % of
		var m := RojanTussock.grown(of[0], of[1])
		var few := RojanTussock.grown(of[0], of[1], true)
		assert_true(m.surface_get_array_index_len(0) / 3 <= 300, "%s is cheap" % path)
		var share := float(few.surface_get_array_index_len(0)) / m.surface_get_array_index_len(0)
		assert_between(share, 0.35, 0.65, "%s keeps %.2f" % [path.get_file(), share])
		var a := m.get_aabb().size
		var b := few.get_aabb().size
		assert_true(b.y > a.y * 0.8 and b.y <= a.y * 1.01, "as high")
		assert_between(b.x / a.x, 0.7, 1.4, "as wide")
