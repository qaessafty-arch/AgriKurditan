extends TestCase
## The men's clothes and heads as ClothShape makes them: rounder, folded,
## and still whole.


func _raw(part: String) -> Array:
	var root := (load(RealMen.SCENE) as PackedScene).instantiate()
	var a: Array = (root.find_child(part, true, false) as MeshInstance3D).mesh.surface_get_arrays(0)
	root.free()
	return a


## The edges only one triangle has: [place, place] -> true.
func _open_edges(a: Array) -> Dictionary:
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var seen := {}
	for f in range(0, idx.size(), 3):
		for k in 3:
			var p := ClothShape._place(v[idx[f + k]])
			var q := ClothShape._place(v[idx[f + (k + 1) % 3]])
			var key := [p, q] if p < q else [q, p]
			seen[key] = int(seen.get(key, 0)) + 1
	for key: Array in seen.keys():
		if seen[key] != 1:
			seen.erase(key)
	return seen


## No edge is split on one side of it only (that would leave a slit).
func _whole(before: Array, after: Array) -> bool:
	var was := _open_edges(before)
	var now := _open_edges(after)
	# a border edge stays or becomes two; a slit would add three
	return now.size() >= was.size() and now.size() <= was.size() * 2 and (now.size() - was.size()) == was.keys().filter(func(k: Array) -> bool: return not now.has(k)).size()


func test_a_jacket_is_rounder_and_no_seam_opens() -> void:
	var a := _raw("Jacket")
	var rough := ClothShape.rounder(a, 0.0016)
	var r := ClothShape.rounder(a, 0.0006)
	var tris := func(m: Array) -> int: return (m[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
	assert_true(tris.call(a) < tris.call(rough) and tris.call(rough) < tris.call(r) and tris.call(r) <= tris.call(a) * 4, "%d, a phone %d, a PC %d" % [tris.call(a), tris.call(rough), tris.call(r)])
	assert_true(_whole(a, r) and _whole(a, rough), "no slit at a seam")
	var n := (r[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	assert_eq((r[Mesh.ARRAY_BONES] as PackedInt32Array).size(), n * 4)
	var w: PackedFloat32Array = r[Mesh.ARRAY_WEIGHTS]
	for i in n:
		assert_near(w[i * 4] + w[i * 4 + 1] + w[i * 4 + 2] + w[i * 4 + 3], 1.0, 0.01, "corner %d hangs whole" % i)
		assert_true((r[Mesh.ARRAY_VERTEX] as PackedVector3Array)[i].is_finite())


func test_folds_are_folds_and_keep_the_cloth_together() -> void:
	for part: String in ["Sash", "TrousersL", "TrousersR", "Jacket"]:
		var a := _raw(part)
		var s := ClothShape.shaped(part, a)
		var deep := 0.0
		for p: Vector3 in a[Mesh.ARRAY_VERTEX]:
			deep = maxf(deep, absf(ClothShape.fold(part, p)))
			assert_true(ClothShape.shade(part, p) > 0.2 and ClothShape.shade(part, p) <= 1.2)
		assert_between(deep, 0.003, 0.035, "%s folds %.3f m deep" % [part, deep])
		if part not in ClothShape.ROUND:
			assert_eq(_open_edges(s).size(), _open_edges(a).size(), "%s has no new hole" % part)
		for n: Vector3 in s[Mesh.ARRAY_NORMAL]:
			assert_near(n.length(), 1.0, 0.01)


func test_a_rounded_head_still_blinks_and_talks() -> void:
	for who: String in RealMen.TONES:
		var m := RealMen.head(who)
		var was: ArrayMesh = RealMen._parts["Head_" + who][2]
		assert_eq(m.get_blend_shape_count(), was.get_blend_shape_count(), who)
		assert_between(float(m.surface_get_array_index_len(0)) / was.surface_get_array_index_len(0), 1.05, 3.0, "only where it curves")
		var base: PackedVector3Array = m.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		var shapes := m.surface_get_blend_shape_arrays(0)
		for i in shapes.size():
			assert_eq(m.get_blend_shape_name(i), was.get_blend_shape_name(i))
			var v: PackedVector3Array = shapes[i][Mesh.ARRAY_VERTEX]
			var most := 0.0
			for k in v.size():
				most = maxf(most, v[k].distance_to(base[k]))
			assert_between(most, 0.0005, 0.05, "%s: %s moves the face" % [who, m.get_blend_shape_name(i)])
