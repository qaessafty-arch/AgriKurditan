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
	for who: String in RojanMen.NAMES + RojanMen.OWN.keys():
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
func test_a_man_has_a_mans_lengths_and_a_woman_keeps_hers() -> void:
	var between := func(m: CharacterModel, a: String, b: String) -> float:
		var sk := m.skeleton
		return sk.get_bone_global_rest(sk.find_bone(a)).origin.distance_to(sk.get_bone_global_rest(sk.find_bone(b)).origin)
	var man := _model("peshmerga", 0)
	var woman := _model("peshmerga", 2)
	assert_near(between.call(man, "upperarm_l", "upperarm_r"), 0.374, 0.004, "shoulders")
	assert_near(between.call(man, "thigh_l", "thigh_r"), 0.190, 0.004, "hips")
	assert_near(between.call(man, "upperarm_l", "lowerarm_l"), 0.284, 0.004, "upper arm")
	assert_near(between.call(man, "lowerarm_r", "hand_r"), 0.270, 0.004, "forearm")
	assert_near(between.call(woman, "upperarm_l", "upperarm_r"), 0.304, 0.004, "a woman's shoulders")
	for bone: String in ["calf_l", "foot_l", "foot_r", "pelvis"]:
		var y := func(m: CharacterModel) -> float:
			return m.skeleton.get_bone_global_rest(m.skeleton.find_bone(bone)).origin.y
		assert_near(y.call(man), y.call(woman), 0.001, bone + " as high: the clips' feet still meet the ground")
	man.queue_free()
	woman.queue_free()


func test_a_mans_head_sits_on_his_neck() -> void:
	var m := _model("peshmerga", 0)
	var sk := m.skeleton
	var head := RojanMen._head("adult").get_aabb()
	var neck := sk.get_bone_global_rest(sk.find_bone("neck_01")).origin.y
	var top := head.position.y + head.size.y
	assert_true(top > 1.76 and top < 1.86, "%.2f m to the crown" % top)
	assert_true(head.position.y < neck + 0.02, "the neck goes down into the collar")
	m.queue_free()


## With the guns' own places a man's longer left arm was folded double at the shoulder.
func test_long_arms_hold_the_gun_further_out() -> void:
	var ahead := func(look: int) -> float:
		var m := _model("peshmerga", look)
		var h := RifleHold.new()
		h.learn(m)
		var out := h._ahead
		h.free()
		m.queue_free()
		return out
	assert_near(ahead.call(0), 0.05, 0.001, "a man's")
	assert_near(ahead.call(2), 0.0, 0.002, "a woman's, as before")


## The hero has a face of his own since 2026-12-26 (tools/assets/build_hero_head.py).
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


## His lids once followed the neck a little and left the eyes when he nodded.
func test_the_heros_lids_stay_on_his_eyes() -> void:
	var a := RojanMen._head("hero").surface_get_arrays(0)
	var w: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var eyes := Vector3(0.034, 1.656, 0.066) + RojanMen.moved("Head")
	var seen := 0
	for i in v.size():
		if Vector3(absf(v[i].x), v[i].y, v[i].z).distance_to(eyes) < 0.025:
			seen += 1
			assert_true(w[i * 4] > 0.99, "a point by the eye goes with the head (%.2f)" % w[i * 4])
	assert_true(seen > 100, "%d points looked at" % seen)


## A corner of shoulder once stood out over the collar on both sides.
func test_a_mans_neck_stays_inside_his_collar() -> void:
	for who: String in RojanMen.NAMES + RojanMen.OWN.keys():
		if RojanMen.WOMEN.has(who):
			continue
		var widest := 0.0
		var foot := INF
		for p: Vector3 in RojanMen._head(who).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
			var y := p.y - RojanMen.moved("neck_01").y
			foot = minf(foot, y)
			if y < 1.535:
				widest = maxf(widest, absf(p.x))
		assert_true(widest < 0.076, "%s: %.0f mm to each side" % [who, widest * 1000.0])
		assert_true(foot < 1.47, "%s: and goes down into it" % who)
