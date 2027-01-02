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
			# a pack and a headscarf are cut from the older cloth
			var pack := int(look in (FieldClothes.PACKS.get(side, []) as Array) or FieldClothes.man_of(side, look) == "")
			assert_true(draws <= 2 + pack, "%s %d: %d draws" % [side, look, draws])
			assert_true(tris <= 25000, "%s %d: %d triangles" % [side, look, tris])
			for lod: int in m.merged_lod_counts():
				assert_true(lod >= 3, "%s %d: lighter copies for the distance" % [side, look])
			m.queue_free()


func test_boots_reach_the_ground_and_stay_out_of_it() -> void:
	for part: String in ["Boot", "W_Dress"]:
		var low := INF
		for v: Vector3 in PeopleKit.arrays(part)[Mesh.ARRAY_VERTEX]:
			low = minf(low, v.y)
		assert_true(low > -0.03 and low < 0.16, "%s ends at %.3f m" % [part, low])


func test_standing_people_keep_their_feet_under_them() -> void:
	var raw := CharacterModel.animation_library().get_animation(&"Idle")
	var spread := {}
	for own in [false, true]:
		var m := CharacterModel.new()
		m.outfit = "villager"
		m.outfit_variant = "0"
		add_child(m)
		if not own:      # the clip as it came, a fighter's wide stance
			var lib := AnimationLibrary.new()
			lib.add_animation(&"Idle", raw)
			m.anim_player.remove_animation_library(&"")
			m.anim_player.add_animation_library(&"", lib)
		m.anim_player.play(&"Idle")
		m.anim_player.seek(0.5, true)
		var sk := m.skeleton
		var l := sk.get_bone_global_pose(sk.find_bone("foot_l")).origin
		var r := sk.get_bone_global_pose(sk.find_bone("foot_r")).origin
		spread[own] = Vector2(l.x - r.x, l.z - r.z).length()
		if own:
			assert_true(minf(l.y, r.y) > 0.04 and maxf(l.y, r.y) < 0.2, "both feet on the ground (%.2f, %.2f)" % [l.y, r.y])
		m.queue_free()
	assert_true(spread[true] < spread[false] * 0.75, "closer than the fighter's stance (%.2f, %.2f)" % [spread[true], spread[false]])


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
		var shirt := bones.has_node("Shirt") or bones.has_node("W_Blouse")
		assert_true(scarf != shirt, "look %d wears a scarf or a shirt at the neck" % look)
		sk.queue_free()


## The lowest point of the boots in a clip, over its length (m; the ground is 0).
func _soles(m: CharacterModel, clip: StringName) -> float:
	var a := RealMen.arrays("Boots")
	var skin := RealMen.skin_of("Boots")
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var b: PackedInt32Array = a[Mesh.ARRAY_BONES]
	var w: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
	var n := b.size() / v.size()
	m.anim_player.play(clip)
	var low := INF
	for k in 6:
		m.anim_player.seek(m.anim_player.current_animation_length * k / 6.0, true)
		var pose := []
		for i in skin.get_bind_count():
			var at := m.skeleton.find_bone(skin.get_bind_name(i)) if skin.get_bind_bone(i) < 0 else skin.get_bind_bone(i)
			pose.append(m.skeleton.get_bone_global_pose(at) * skin.get_bind_pose(i))
		for i in v.size():
			var p := Vector3.ZERO
			for j in n:
				p += ((pose[b[i * n + j]] as Transform3D) * v[i]) * w[i * n + j]
			low = minf(low, p.y)
	return low


func test_boots_stand_on_the_ground_not_in_it() -> void:
	var m := _model("peshmerga", 0)
	for clip: StringName in [&"Idle", &"Idle_Talking", &"M_Walk", &"M_WalkFast", &"W_Walk", &"W_Run", &"M_Run", &"M_RunFast", &"M_Sprint", &"Pistol_Idle", &"Crouch_Idle", &"Crouch_Fwd"]:
		var low := _soles(m, clip)
		assert_true(low > -0.012 and low < 0.02, "%s: the soles reach the ground and no further (%.3f m)" % [clip, low])
	m.queue_free()


func test_each_scarf_has_its_own_weave() -> void:
	var cream := Color("cdc4ae")
	assert_eq(FieldClothes.scarf_part(cream, Color("2b2a28"), false), "WoundDark")
	assert_eq(FieldClothes.scarf_part(cream, Color("7a2a24"), false), "WoundRed")
	assert_eq(FieldClothes.scarf_part(cream, Color("9a2620"), true), "WoundCheck")
	assert_eq(FieldClothes.scarf_part(Color("3b3a36"), Color("8d8574"), false), "Wound", "light on dark is dyed in")
	for part: String in ["Wound", "WoundDark", "WoundRed", "WoundCheck"]:
		assert_true(PeopleKit.has(part), part + " is in the file")


## Clothes cut for other bones than they hang on twist at the joints.
func test_clothes_are_cut_for_the_bones_they_hang_on() -> void:
	var checked := 0
	for side: String in ["peshmerga", "villager"]:
		for look in FieldClothes.LOOKS:
			if FieldClothes.man_of(side, look) != "":
				continue
			var m := CharacterModel.new()
			m.merge = false
			m.outfit = side
			m.outfit_variant = str(look)
			add_child(m)
			# the older clothes hang by where their own body had its joints
			for part: MeshInstance3D in m.skeleton.find_children("*", "MeshInstance3D", true, false):
				if part.skin == null or RealMen.has_part(String(part.name)) or not PeopleKit.has(String(part.name)):
					continue
				var a := part.mesh.surface_get_arrays(0)
				var used := {}
				for k in (a[Mesh.ARRAY_WEIGHTS] as PackedFloat32Array).size():
					if a[Mesh.ARRAY_WEIGHTS][k] > 0.0:
						used[a[Mesh.ARRAY_BONES][k]] = true
				for i: int in used:
					var bone := part.skin.get_bind_name(i)
					var off := (RojanMen.cut_rest(m.skeleton, bone) * part.skin.get_bind_pose(i)).origin.length()
					assert_true(off < 0.004, "%s %d %s: %s is %.3f m off" % [side, look, part.name, bone, off])
					checked += 1
			m.queue_free()
	assert_true(checked > 10, "%d joints looked at" % checked)


## The sole reached only from the toe to the arch once (2026-12-26).
func test_a_boot_stands_on_heel_and_toe() -> void:
	for part: String in ["Boot", "W_Boot"]:
		var heel := INF
		var toe := -INF
		for v: Vector3 in PeopleKit.arrays(part)[Mesh.ARRAY_VERTEX]:
			if v.y < 0.02:
				heel = minf(heel, v.z)
				toe = maxf(toe, v.z)
		assert_true(toe - heel > 0.24, "%s: %.2f m on the ground" % [part, toe - heel])


## The crouching clips open the hands: they were seen flat beside the gun.
func test_hands_stay_closed_on_the_gun_in_every_pose() -> void:
	var m := _model("peshmerga", 0)
	var held := RifleHold.closed_hand(m, "l")
	assert_eq(held.size(), 15, "three joints a finger")
	var h := RifleHold.new()
	h.learn(m)
	m.anim_player.play(&"Crouch_Idle")
	m.anim_player.seek(0.3, true)
	var open := 0.0
	for i: int in held:
		open = maxf(open, m.skeleton.get_bone_pose_rotation(i).angle_to(held[i]))
	assert_true(open > 0.3, "the clip opens the hand (%.2f)" % open)
	h._close(m.skeleton, "l")
	for i: int in held:
		assert_near(m.skeleton.get_bone_pose_rotation(i).angle_to(held[i]), 0.0, 0.01, "closed")
	h.free()
