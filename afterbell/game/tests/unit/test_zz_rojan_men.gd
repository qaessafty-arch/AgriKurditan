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


## A village was four people over and over (owner, 2027-01-02: "fake
## maniquies").
func test_a_village_is_eight_different_people() -> void:
	for side: String in FieldClothes.MORE_HEADS:
		var met := {}
		for look in FieldClothes.MANY:
			var who := FieldClothes.head_of(side, look)
			assert_true(RealMen.has(who), "%s %d: %s" % [side, look, who])
			met["%s %s" % [who, FieldClothes.dye_of(side, look)[0]]] = true
			assert_eq(FieldClothes.dye_of(side, look).size(), 6)
		assert_eq(met.size(), FieldClothes.MANY, "%s: nobody is seen twice" % side)
		assert_false(range(FieldClothes.LOOKS, FieldClothes.MANY).any(func(l: int) -> bool: return FieldClothes.man_of(side, l) == "hero"), "the player's face stays the player's")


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
	for who: String in RealMen.TONES.keys() + RojanMen.WOMEN:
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


## A man had the library woman's arms, trunk and shoulders until 2026-12-26.
func test_men_and_women_have_real_peoples_lengths() -> void:
	var between := func(m: CharacterModel, a: String, b: String) -> float:
		var sk := m.skeleton
		return sk.get_bone_global_rest(sk.find_bone(a)).origin.distance_to(sk.get_bone_global_rest(sk.find_bone(b)).origin)
	var man := _model("peshmerga", 0)
	var woman := _model("peshmerga", 2)
	# a real man's, as the library he was taken from has them (F152)
	for want: Array in [["upperarm_l", "upperarm_r", 0.425, "shoulders"], ["thigh_l", "thigh_r", 0.179, "hips"], ["upperarm_l", "lowerarm_l", 0.289, "upper arm"],
			["lowerarm_r", "hand_r", 0.273, "forearm"], ["thigh_l", "calf_l", 0.415, "thigh"], ["calf_l", "foot_l", 0.414, "shin"]]:
		assert_near(between.call(man, want[0], want[1]), want[2], 0.005, want[3])
	for want: Array in [["upperarm_l", "upperarm_r", 0.339, "a woman's shoulders"], ["thigh_l", "thigh_r", 0.173, "her hips"]]:
		assert_near(between.call(woman, want[0], want[1]), want[2], 0.005, want[3])
	man.queue_free()
	woman.queue_free()


## Clothes, clips and skeleton were once made for three different bodies (F152).
func test_peoples_bones_lie_where_the_clips_expect_them() -> void:
	for look in [0, 2]:
		_bones_lie_right(_model("peshmerga", look))


func _bones_lie_right(man: CharacterModel) -> void:
	var root := (load(CharacterModel.ANIM_LIBRARY) as PackedScene).instantiate()
	var theirs := root.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var sk := man.skeleton
	for i in theirs.get_bone_count():
		var bone := theirs.get_bone_name(i)
		if sk.find_bone(bone) < 0 or bone.contains("leaf"):
			continue
		var a := theirs.get_bone_global_rest(i).basis.get_rotation_quaternion()
		var b := sk.get_bone_global_rest(sk.find_bone(bone)).basis.get_rotation_quaternion()
		assert_true(a.angle_to(b) < 0.02, "%s is turned as the clips' is (%.1f degrees)" % [bone, rad_to_deg(a.angle_to(b))])
	for bone: String in ["foot_l", "foot_r", "pelvis"]:
		assert_near(sk.get_bone_global_rest(sk.find_bone(bone)).origin.y, theirs.get_bone_global_rest(theirs.find_bone(bone)).origin.y, 0.003, bone + " as high")
	root.free()
	man.queue_free()


func test_a_mans_head_sits_on_his_neck() -> void:
	var m := _model("peshmerga", 0)
	var sk := m.skeleton
	var head := RojanMen._head("adult").get_aabb()
	var neck := sk.get_bone_global_rest(sk.find_bone("neck_01")).origin.y
	var top := head.position.y + head.size.y
	assert_true(top > 1.76 and top < 1.86, "%.2f m to the crown" % top)
	assert_true(head.position.y < neck + 0.02, "the neck goes down into the collar")
	m.queue_free()


## The hero has a face of his own since 2026-12-26 (tools/assets/real_men).
func test_the_heros_face_is_the_players_alone() -> void:
	assert_eq(FieldClothes.head_of("peshmerga", 0), "hero", "the player's first look")
	assert_eq(FieldClothes.others_head("peshmerga", 0), FieldClothes.NOT_HERO, "a squadmate in the same clothes")
	assert_eq(FieldClothes.others_head("peshmerga", 1), "", "other looks keep their own")
	var hero := _model("peshmerga", 0)
	var other := CharacterModel.new()
	other.outfit = "peshmerga"
	other.outfit_variant = "0"
	other.head = FieldClothes.NOT_HERO
	add_child(other)
	var draws := 0
	for mi: MeshInstance3D in hero.skeleton.find_children("*", "MeshInstance3D", false, false):
		draws += mi.mesh.get_surface_count() if mi.name == &"Merged" else 0
	assert_eq(draws, 2, "still cloth and skin")
	var a := hero.skeleton.get_node("Merged") as MeshInstance3D
	var b := other.skeleton.get_node("Merged") as MeshInstance3D
	assert_true(a.mesh != b.mesh, "two people, not one twice")
	hero.queue_free()
	other.queue_free()
