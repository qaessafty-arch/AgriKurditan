extends TestCase
## Transformation milestone B: house details and paths between areas.

var _holder: Node3D


func after_each() -> void:
	if is_instance_valid(_holder):
		_holder.queue_free()
	await frames(1)


func _build(id: String) -> RegionBuilder:
	var b := RegionBuilder.new(RegionData.region(id))
	_holder = Node3D.new()
	add_child(_holder)
	b.build(_holder)
	return b


func test_paths_reach_areas_and_stay_on_land() -> void:
	var b := _build("greece")
	assert_true(b.paths.size() >= 5, "paths built: %d" % b.paths.size())
	for pts: PackedVector2Array in b.paths:
		assert_true(pts.size() >= 3, "path has points")
		for p in pts:
			assert_true(b.height_at(p.x, p.y) >= RegionBuilder.SEA_LEVEL + 0.9, "path on land")
	var grove: Vector2 = b.data.areas.olive_grove.center
	var near := INF
	for pts: PackedVector2Array in b.paths:
		near = minf(near, pts[pts.size() - 1].distance_to(grove))
	assert_true(near < b.area_radius("olive_grove") + 2.0, "a path reaches the grove (%.1f m)" % near)


func test_paths_miss_houses() -> void:
	var b := _build("greece")
	for h: Array in b.data.houses:
		var c: Vector2 = h[0]
		assert_true(b.path_distance(c) > 4.5, "path clear of house at %s (%.1f m)" % [c, b.path_distance(c)])


func test_vegetation_keeps_off_paths() -> void:
	var b := _build("greece")
	for kind: String in b.foliage_xforms:
		if kind.begins_with("Grass"):
			continue
		for t: Transform3D in b.foliage_xforms[kind]:
			var d := b.path_distance(Vector2(t.origin.x, t.origin.z))
			assert_true(d >= 1.8, "%s %.1f m from a path" % [kind, d])


func test_house_details_add_geometry_without_new_materials() -> void:
	var b := _build("greece")
	var mi := b.root.get_node("Structures") as MeshInstance3D
	var names := []
	for i in mi.mesh.get_surface_count():
		names.append(mi.mesh.surface_get_material(i))
	# One surface per material, so details cost no draw calls of their own.
	var unique := {}
	for m in names:
		unique[m] = true
	assert_eq(unique.size(), names.size(), "each material is one surface")
	assert_true(mi.mesh.get_surface_count() <= b.mats.size(), "no surfaces beyond the material set")


func test_echo_paths_too() -> void:
	var b := _build("echo")
	assert_true(b.paths.size() >= 3, "echo paths: %d" % b.paths.size())


func test_terrain_blends_rock_and_sand() -> void:
	var b := _build("greece")
	var t := b.root.get_node("Terrain") as MeshInstance3D
	assert_true(t.material_override is ShaderMaterial, "terrain uses the blend shader")
	var arr := t.mesh.surface_get_arrays(0)
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var uv2: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV2]
	assert_eq(uv2.size(), v.size(), "a weight pair per vertex")
	var shore_sand := 0
	var shore := 0
	var inland_sand := 0
	for i in v.size():
		if v[i].y > 0.0 and v[i].y < 0.5:
			shore += 1
			if uv2[i].y > 0.6:
				shore_sand += 1
		elif v[i].y > 3.0 and uv2[i].y > 0.05:
			inland_sand += 1
	assert_true(shore > 0 and shore_sand > shore * 0.8, "shore is sand (%d / %d)" % [shore_sand, shore])
	assert_eq(inland_sand, 0, "no sand inland")
