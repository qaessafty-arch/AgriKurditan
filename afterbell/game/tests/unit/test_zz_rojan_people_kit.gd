extends TestCase
## The people kit: every part a look asks for is in the file, women wear
## dresses, everyone has hands and boots, the cost of a person stays small,
## the standing clip is relaxed and a reload really goes to the belt.

const PARTS := ["Jacket", "TrousersFull", "TrousersStraight", "TrousersFitted", "Sash", "Belt", "Collar", "Boot",
	"Band", "Strap0", "Strap1", "Pack", "Crown", "Tail", "Cap", "Peak", "NeckScarf", "Shirt", "W_Shirt", "W_Dress", "Hands"]


func _model(side: String, look: int) -> CharacterModel:
	var m := CharacterModel.new()
	m.outfit = side
	m.outfit_variant = str(look)
	add_child(m)
	return m


func test_every_part_is_there_and_weighted() -> void:
	for part: String in PARTS:
		assert_true(PeopleKit.has(part), part + " is in the file")
		var w: PackedFloat32Array = PeopleKit.arrays(part)[Mesh.ARRAY_WEIGHTS]
		var n := w.size() / (PeopleKit.arrays(part)[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
		var worst := 0.0
		for i in range(0, w.size(), n):
			var sum := 0.0
			for k in n:
				sum += w[i + k]
			worst = maxf(worst, absf(sum - 1.0))
		assert_true(worst < 0.01, "%s: weights add up (%.3f)" % [part, worst])
	for f: String in PeopleKit.files():
		assert_true(ResourceLoader.exists(f), f)


func test_a_person_is_two_draws_and_not_too_many_triangles() -> void:
	for side: String in FieldClothes.HEADS:
		for look in FieldClothes.LOOKS:
			var m := _model(side, look)
			var tris := 0
			var draws := 0
			for mi in m.meshes():
				for s in mi.mesh.get_surface_count():
					draws += 1
					tris += (mi.mesh.surface_get_arrays(s)[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
			assert_true(draws <= 2, "%s %d: %d draws" % [side, look, draws])
			assert_true(tris <= 25000, "%s %d: %d triangles" % [side, look, tris])
			for lod: int in m.merged_lod_counts():
				assert_true(lod >= 4, "%s %d: lighter copies for the distance" % [side, look])
			m.queue_free()


func test_boots_reach_the_ground_and_stay_out_of_it() -> void:
	for part: String in ["Boot", "W_Dress"]:
		var low := INF
		for v: Vector3 in PeopleKit.arrays(part)[Mesh.ARRAY_VERTEX]:
			low = minf(low, v.y)
		assert_true(low > -0.03 and low < 0.16, "%s ends at %.3f m" % [part, low])


func test_standing_people_keep_their_feet_under_them() -> void:
	var spread := {}
	for side: String in ["", "villager"]:
		var m := CharacterModel.new()
		if side != "":
			m.outfit = side
			m.outfit_variant = "0"
		add_child(m)
		m.anim_player.play(&"Idle")
		m.anim_player.seek(0.5, true)
		var sk := m.skeleton
		var l := sk.get_bone_global_pose(sk.find_bone(m.bone("foot_l"))).origin
		var r := sk.get_bone_global_pose(sk.find_bone(m.bone("foot_r"))).origin
		spread[side] = Vector2(l.x - r.x, l.z - r.z).length()
		if side != "":
			assert_true(minf(l.y, r.y) > 0.04 and maxf(l.y, r.y) < 0.2, "both feet on the ground (%.2f, %.2f)" % [l.y, r.y])
		m.queue_free()
	assert_true(spread.villager < spread[""] * 0.75, "closer than the fighter's stance (%.2f, %.2f)" % [spread.villager, spread[""]])


func test_a_reload_goes_to_the_magazine_then_the_belt_and_back() -> void:
	assert_near(RifleHold.fetching(0.0), 0.0, 0.001, "starts on the gun")
	assert_near(RifleHold.fetching(0.16), 1.0, 0.001, "takes the magazine")
	assert_near(RifleHold.fetching(0.42), 2.0, 0.001, "a full one from the belt")
	assert_near(RifleHold.fetching(0.66), 1.0, 0.001, "seats it")
	assert_near(RifleHold.fetching(1.0), 0.0, 0.001, "and holds the gun again")
	var last := 0.0
	for i in 101:
		var f := RifleHold.fetching(i / 100.0)
		assert_true(absf(f - last) < 0.2, "no jump at %d%%" % i)
		last = f


## The folds must be in the shading, not only in the relief: a phone in flat
## light shows nothing else (it was 0.03 before, 0.07 now). The jacket's and trousers' part of the map.
func test_cloth_has_folds_in_its_shading() -> void:
	var im := (load(PeopleKit.DIR + PeopleKit.TEXTURES[0]) as Texture2D).get_image()
	im.decompress()
	var n := 0
	var sum := 0.0
	var squares := 0.0
	for y in range(int(im.get_height() * 0.45), int(im.get_height() * 0.95), 8):
		for x in range(int(im.get_width() * 0.08), int(im.get_width() * 0.42), 8):
			var v := im.get_pixel(x, y).r
			n += 1
			sum += v
			squares += v * v
	var spread := sqrt(maxf(0.0, squares / n - pow(sum / n, 2.0)))
	assert_true(spread > 0.05, "light and dark in the folds (%.3f)" % spread)


## An open collar shows a shirt, never a hole; a scarf covers it already.
func test_an_open_collar_is_closed_by_a_shirt() -> void:
	for look in FieldClothes.LOOKS:
		var sk := (load(CharacterModel.BODY) as PackedScene).instantiate()
		add_child(sk)
		var bones := sk.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
		FieldClothes.wear(bones, "peshmerga", look)
		var scarf := bones.has_node("NeckScarf")
		var shirt := bones.has_node("Shirt") or bones.has_node("W_Shirt")
		assert_true(scarf != shirt, "look %d wears a scarf or a shirt at the neck" % look)
		sk.queue_free()
