extends TestCase
## A phone's bushes: only the light ones are given out (RojanLite.light_ones).


func _mesh(tris: int) -> ArrayMesh:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3.ZERO, Vector3.RIGHT, Vector3.UP])
	var idx := PackedInt32Array()
	for i in tris:
		idx.append_array([0, 1, 2])
	a[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m


func test_the_heavy_bush_is_left_to_computers() -> void:
	assert_eq(RojanLite.light_ones("test_a", [_mesh(100), _mesh(8000), _mesh(2000)]), [0, 2])


func test_a_kind_with_only_heavy_plants_still_grows() -> void:
	assert_eq(RojanLite.light_ones("test_b", [_mesh(4000), _mesh(8000)]), [0, 1])
