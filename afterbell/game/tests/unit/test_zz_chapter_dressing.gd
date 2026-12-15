extends TestCase
## Milestone J: the chapters dressed to the slice standard. Trees are
## batched MultiMeshes with wind, every living dimension has ground cover
## kept off the fighting floors and out of the paths, and crystals use the
## faceted, flickering crystal shader.

var holder: Node3D


func before_each() -> void:
	holder = Node3D.new()
	add_child(holder)


func after_each() -> void:
	holder.queue_free()
	await frames(2)


func _build(n: int) -> DimensionBuilder:
	var b := DimensionBuilder.new(ChapterData.dimension_of(n), n)
	b.build(holder)
	return b


func test_trees_are_batched_not_one_scene_each() -> void:
	for n in range(ChapterData.FIRST_GENERATED, ChapterData.COUNT + 1):
		var b := _build(n)
		var scenes := 0
		for c in b.root.get_children():
			# a kit tree used to arrive as its own glTF scene root
			if c is Node3D and c.scene_file_path != "":
				scenes += 1
		assert_eq(scenes, 0, "ch%d: no tree scenes" % n)
		var trees := b.root.get_node_or_null("Trees")
		if trees:
			for mmi in trees.get_children():
				assert_true(mmi is MultiMeshInstance3D, "ch%d: trees are MultiMeshes" % n)
				var m := (mmi as MultiMeshInstance3D).multimesh.mesh
				assert_true(m.surface_get_material(0) is ShaderMaterial, "ch%d: trees use the wind shader" % n)
		b.root.queue_free()
	await frames(1)


func test_ground_cover_round_arenas_and_off_the_floor() -> void:
	var dressed := 0
	for n in range(ChapterData.FIRST_GENERATED, ChapterData.COUNT + 1):
		var b := _build(n)
		var kinds := DimensionStyles.scatter_of(b.dim)
		var cover := b.root.get_node_or_null("GroundCover")
		if kinds.is_empty():
			assert_true(cover == null, "ch%d (%s) has none" % [n, b.dim])
			b.root.queue_free()
			continue
		dressed += 1
		assert_true(cover != null and cover.get_child_count() > 0, "ch%d: ground cover drawn" % n)
		var pts := b.scatter_points
		assert_true(pts.size() > 80, "ch%d: %d pieces of ground cover" % [n, pts.size()])
		var bad := 0
		var rings: Array = [[Vector3.ZERO, DimensionBuilder.SPAWN_R]]
		for a in b.arenas:
			rings.append([a.center, a.radius])
		for p in pts:
			var on_rim := false
			for rr: Array in rings:
				var c: Vector3 = rr[0]
				var r: float = rr[1]
				var d := Vector2(p.x - c.x, p.z - c.z).length()
				if not b.islands() and d < r + 0.2:
					bad += 1      # on a fighting floor
				if b.islands() and d > r - 2.7 and d < r - 0.4:
					on_rim = true
			if b.islands() and not on_rim:
				bad += 1          # off the floors' rims (in the void or mid-floor)
			for i in b.arenas.size():
				var a: Dictionary = b.arenas[i]
				var f: Vector3 = a.from
				var t: Vector3 = a.to
				var ab := Vector2(t.x - f.x, t.z - f.z)
				var ap := Vector2(p.x - f.x, p.z - f.z)
				var u := clampf(ap.dot(ab) / ab.length_squared(), 0.0, 1.0)
				if (ap - ab * u).length() < DimensionBuilder.PATH_W * 0.5 + 0.2 and u > 0.02 and u < 0.98:
					bad += 1
		assert_eq(bad, 0, "ch%d: nothing on a fighting floor or in a path" % n)
		b.root.queue_free()
	assert_eq(dressed, 10, "ten living dimensions are dressed")
	await frames(1)


func test_crystals_are_faceted_and_flicker() -> void:
	var b := _build(3)
	var m: Material = b.mats[&"crystal"]
	assert_true(m is ShaderMaterial and (m as ShaderMaterial).shader.resource_path.ends_with("crystal.gdshader"), "chapter crystals use the crystal shader")
	assert_true((m as ShaderMaterial).shader.code.contains("uniform float flicker = 0.3"), "they flicker")
	# a shard: flat facets (one normal per face) and a point
	var kit := MeshKit.new()
	kit.shard(&"s", Vector3.ZERO, 0.3, 2.0)
	var mesh := kit.commit({})
	var arr := mesh.surface_get_arrays(0)
	var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var norms: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	assert_eq(verts.size(), 6 * 9, "six sides: a quad and a tip triangle each")
	var top := 0.0
	for v in verts:
		top = maxf(top, v.y)
	assert_near(top, 2.0, 0.001, "it ends in a point at its height")
	for i in range(0, verts.size(), 3):
		assert_true(norms[i].is_equal_approx(norms[i + 1]) and norms[i].is_equal_approx(norms[i + 2]), "facet %d is flat" % (i / 3))
	b.root.queue_free()
	await frames(1)


func test_echo_realm_crystals_are_clusters() -> void:
	Region.region_override = "echo"
	var rg: Region = (load(Region.SCENE_PATH) as PackedScene).instantiate()
	add_child(rg)
	await physics_frames(4)
	var m: Material = rg.builder.mats[&"shard"]
	assert_true(m is ShaderMaterial, "the Echo crystals use the crystal shader")
	rg.queue_free()
	Region.region_override = ""
	await frames(2)
