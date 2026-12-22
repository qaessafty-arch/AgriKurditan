extends TestCase
## Rojan's people: men with their own heads, women kept, two draws of cloth
## and skin for a man, and distant rocks and props as merged light copies.


func _model(side: String, look: int) -> CharacterModel:
	var m := CharacterModel.new()
	m.outfit = side
	m.outfit_variant = str(look)
	add_child(m)
	return m


func test_every_look_has_a_head_and_both_sexes_are_there() -> void:
	for side: String in FieldClothes.HEADS:
		assert_eq((FieldClothes.HEADS[side] as Array).size(), FieldClothes.LOOKS, side)
	assert_true((FieldClothes.HEADS.peshmerga as Array).has(""), "women fight with the Peshmerga")
	assert_true((FieldClothes.HEADS.villager as Array).has(""), "and live in the villages")
	assert_false((FieldClothes.HEADS.militia as Array).has(""), "the militia are men")


func test_a_man_is_dressed_with_a_mans_head_and_few_draws() -> void:
	var m := _model("militia", 0)
	await frames(2)
	assert_true(m.skeleton.get_node_or_null("Eyes") == null, "no eyes left from the base body")
	var draws := 0
	for mi: MeshInstance3D in m.skeleton.find_children("*", "MeshInstance3D", false, false):
		if mi.mesh:
			draws += mi.mesh.get_surface_count()
	assert_true(draws <= 3, "cloth and skin (%d draws)" % draws)
	m.queue_free()


func test_a_head_is_weighted_to_the_neck() -> void:
	for who: String in RojanMen.NAMES:
		var a := RojanMen._head(who).surface_get_arrays(0)
		var w: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
		var worst := 0.0
		for i in range(0, w.size(), 4):
			worst = maxf(worst, absf(w[i] + w[i + 1] + w[i + 2] + w[i + 3] - 1.0))
		assert_true(worst < 0.01, "%s: weights add up (%.3f)" % [who, worst])


func test_scatter_never_plants_the_light_copies_themselves() -> void:
	for path: String in RojanScatter.all_paths():
		assert_false(path.ends_with("_lite.res"), path)


func test_far_rocks_are_one_draw_and_far_lighter() -> void:
	for p: String in RojanScatter.kind_paths("boulder"):
		var full: Mesh = load(p)
		var lite := RojanLite.of(full)
		assert_true(lite != null, "%s has a light copy" % p.get_file())
		var tris := (lite.surface_get_arrays(0)[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
		assert_true(tris <= 700, "%d triangles" % tris)
		assert_near(lite.get_aabb().size.y, full.get_aabb().size.y, full.get_aabb().size.y * 0.3, "as tall")
		var light := 0
		var col: PackedColorArray = lite.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
		for c in col:
			light += int(c.get_luminance() > 0.9)
		assert_true(light < col.size() * 0.1, "stone coloured, not white")


func test_props_hand_over_to_their_patch() -> void:
	var root := Node3D.new()
	add_child(root)
	var props := []
	for i in 6:
		var mi := MeshInstance3D.new()
		mi.mesh = load("res://assets/rojan/props/Barrel_01/Barrel_01_game.res")
		mi.position = Vector3(i * 3.0, 0, 5)
		mi.visibility_range_end = 220.0
		root.add_child(mi)
		props.append(mi)
	var far := RojanLite.patch_props(root, props)
	assert_eq(far.size(), 1, "one merged mesh for the patch")
	for mi: MeshInstance3D in props:
		assert_eq(mi.get_node(mi.visibility_parent), far[0], "hidden while the merged one is drawn")
		assert_true(mi.visibility_range_end > far[0].visibility_range_begin, "no gap between them")
	root.queue_free()
