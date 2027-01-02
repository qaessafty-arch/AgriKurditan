extends TestCase
## Rojan's men (RealMen): their clothes, hands and heads come from people who
## stood in another pose on other bones, so what counts is where every part is
## once the game's own clips move it.


func _model(side: String, look: int, whole := false) -> CharacterModel:
	var m := CharacterModel.new()
	m.outfit = side
	m.outfit_variant = str(look)
	m.merge = whole
	add_child(m)
	return m


## Where the points of a part of `m` are, as it stands.
func _placed(m: CharacterModel, part: String) -> PackedVector3Array:
	var a := RealMen.arrays(part)
	var skin := RealMen.skin_of(part)
	var pose: Array[Transform3D] = []
	for i in skin.get_bind_count():
		pose.append(m.skeleton.get_bone_global_pose(m.skeleton.find_bone(skin.get_bind_name(i))) * skin.get_bind_pose(i))
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var b: PackedInt32Array = a[Mesh.ARRAY_BONES]
	var w: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
	var n := b.size() / v.size()
	var out := PackedVector3Array()
	for i in v.size():
		var p := Vector3.ZERO
		for k in range(i * n, (i + 1) * n):
			p += pose[b[k]] * v[i] * w[k]
		out.append(p)
	return out


func _box(m: CharacterModel, part: String) -> AABB:
	var out := AABB()
	for p in _placed(m, part):
		out = AABB(p, Vector3.ZERO) if out == AABB() else out.expand(p)
	return out


func test_every_file_is_there_and_every_part_weighted() -> void:
	for f: String in RealMen.files():
		assert_true(ResourceLoader.exists(f), f)
	var parts := ["Jacket", "Coat", "Shirt", "Hands", "Boots", "Slacks", "TrousersL", "TrousersR", "FittedL", "FittedR", "Sash", "Rig", "Strap", "Cap",
		"W_Blouse", "W_Hands", "W_Boots", "W_Hose", "W_Rig", "W_Sash", "W_Dress", "W_TrousersL", "W_TrousersR"]
	for part: String in parts + (RealMen.TONES.keys() + RealMen.WOMENS_TONES.keys()).map(func(w: String) -> String: return "Head_" + w):
		assert_true(RealMen.has_part(part), part + " is in the file")
		var a := RealMen.arrays(part)
		var w: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
		var n := w.size() / (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
		for i in range(0, w.size(), n):
			var sum := 0.0
			for k in n:
				sum += w[i + k]
			if absf(sum - 1.0) > 0.01:
				assert_true(false, "%s: weights add up (%.3f)" % [part, sum])
				break


func test_everybody_the_looks_name_is_there() -> void:
	for side: String in FieldClothes.DYES.keys() + RegionalDress.DYES.keys():
		for look in FieldClothes.MANY:
			var who := FieldClothes.man_of(side, look)
			assert_true(who == "" or RealMen.has(who), "%s %d: %s" % [side, look, who])
	assert_true(RealMen.has(FieldClothes.NOT_HERO), "and the hero's stand-in")


## Sleeves torn from the hands, a head beside the neck, feet out of the boots.
func test_the_parts_meet_in_every_pose() -> void:
	var m := _model("peshmerga", 0)
	var sk := m.skeleton
	for clip: StringName in [&"Idle", &"M_Walk", &"M_RunFast", &"Crouch_Idle", &"Pistol_Idle"]:
		m.anim_player.play(clip)
		m.anim_player.seek(0.4, true)
		var near := func(part: String, at: Vector3) -> float:
			var best := INF
			for p in _placed(m, part):
				best = minf(best, p.distance_to(at))
			return best
		for side in ["l", "r"]:
			var wrist := sk.get_bone_global_pose(sk.find_bone("hand_" + side)).origin
			assert_true(near.call("Jacket", wrist) < 0.07, "%s: the cuff is at the wrist (%.3f m)" % [clip, near.call("Jacket", wrist)])
			assert_true(near.call("Hands", wrist) < 0.05, "%s: and so is the hand" % clip)
			var foot := sk.get_bone_global_pose(sk.find_bone("foot_" + side)).origin
			assert_true(near.call("Boots", foot) < 0.09, "%s: the boot is on the foot (%.3f m)" % [clip, near.call("Boots", foot)])
			assert_true(near.call("Trousers" + side.to_upper(), foot) < 0.14, "%s: the trousers reach the boot (%.3f m)" % [clip, near.call("Trousers" + side.to_upper(), foot)])
		var neck := sk.get_bone_global_pose(sk.find_bone("neck_01")).origin
		assert_true(near.call("Head_hero", neck) < 0.09, "%s: the neck stands on the shoulders" % clip)
	m.queue_free()


## The same for a woman, in her dress and in a fighter's trousers.
func test_a_womans_parts_meet_in_every_pose() -> void:
	for side: String in ["villager", "peshmerga"]:
		var m := _model(side, FieldClothes.HEADS[side].find(""))
		var sk := m.skeleton
		for clip: StringName in [&"Idle", &"W_Walk", &"M_RunFast", &"Crouch_Idle", &"Pistol_Idle"]:
			m.anim_player.play(clip)
			m.anim_player.seek(0.4, true)
			var near := func(part: String, at: Vector3) -> float:
				var best := INF
				for p in _placed(m, part):
					best = minf(best, p.distance_to(at))
				return best
			for s in ["l", "r"]:
				var wrist := sk.get_bone_global_pose(sk.find_bone("hand_" + s)).origin
				assert_true(near.call("W_Blouse", wrist) < 0.06, "%s %s: the cuff is at the wrist (%.3f m)" % [side, clip, near.call("W_Blouse", wrist)])
				assert_true(near.call("W_Hands", wrist) < 0.05, "%s %s: and so is the hand" % [side, clip])
				var foot := sk.get_bone_global_pose(sk.find_bone("foot_" + s)).origin
				assert_true(near.call("W_Boots", foot) < 0.09, "%s %s: the boot is on the foot" % [side, clip])
				if side == "villager":
					assert_true(near.call("W_Hose", foot) < 0.12, "%s: a leg stands in the boot" % clip)
			var neck := sk.get_bone_global_pose(sk.find_bone("neck_01")).origin
			assert_true(near.call("Head_woman", neck) < 0.09, "%s %s: the neck stands on the shoulders" % [side, clip])
		m.queue_free()


func test_a_man_is_as_tall_as_a_man() -> void:
	for who: String in RealMen.TONES:
		var m := _model("peshmerga", 0)
		var top := _box(m, "Head_" + who).end.y
		assert_true(top > 1.72 and top < 1.88, "%s: %.2f m" % [who, top])
		m.queue_free()
	for who: String in RealMen.WOMENS_TONES:
		var w := _model("peshmerga", 2)
		var high := _box(w, "Head_" + who).end.y
		assert_true(high > 1.62 and high < 1.78, "%s: %.2f m" % [who, high])
		w.queue_free()


## The lids and the jaw move by the skull alone, or they leave the eyes when he nods.
func test_lids_and_lips_go_with_the_head() -> void:
	for who: String in RealMen.TONES.keys() + RealMen.WOMENS_TONES.keys():
		var mesh := RealMen.head(who)
		assert_eq([mesh.get_blend_shape_name(0), mesh.get_blend_shape_name(1), mesh.get_blend_shape_name(2)], [&"blink", &"talk", &"look"], who)
		var a := mesh.surface_get_arrays(0)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var w: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
		var b: PackedInt32Array = a[Mesh.ARRAY_BONES]
		var skin := RealMen.skin_of("Head_" + who)
		var n := w.size() / v.size()
		var shapes := mesh.surface_get_blend_shape_arrays(0)
		for s in 3:
			var to: PackedVector3Array = shapes[s][Mesh.ARRAY_VERTEX]
			var moved := 0
			var most := 0.0
			var loose := 0
			for i in v.size():
				var d := to[i].distance_to(v[i])
				if d < 0.0005:
					continue
				moved += 1
				most = maxf(most, d)
				var head := 0.0
				for k in range(i * n, (i + 1) * n):
					head += w[k] if skin.get_bind_name(b[k]) == &"Head" else 0.0
				loose += int(head < 0.99 and s != 1)
			assert_true(moved > 20, "%s, %d: %d points move" % [who, s, moved])
			assert_true(most > 0.002 and most < 0.03, "%s, %d: by %.1f mm at most" % [who, s, most * 1000.0])
			assert_eq(loose, 0, "%s, %d: all of them the head's" % [who, s])


func test_the_heros_wear_no_headscarf_unless_picked() -> void:
	for look in [0, 1, 3]:
		var m := _model("peshmerga", look)
		for part in ["Wound", "WoundDark", "WoundRed", "WoundCheck", "Crown", "Tail", "Cap"]:
			assert_false(m.skeleton.has_node(part), "look %d has no %s" % [look, part])
		m.queue_free()
	var p := PersonLook.new().take_face(false, 3)
	assert_eq(p.bare, 1, "a new face starts bare-headed")
	p.bare = 0
	var own := CharacterModel.new()
	own.person = p
	own.merge = false
	add_child(own)
	assert_true(own.skeleton.has_node("Crown"), "a scarf is there for who wants one")
	own.queue_free()


func test_the_two_sides_can_be_told_apart() -> void:
	var varn := _model("militia", 0)
	assert_true(varn.skeleton.has_node("Cap") and varn.skeleton.has_node("Coat") and varn.skeleton.has_node("Slacks"), "a cap, a loose jacket, straight trousers")
	var ours := _model("peshmerga", 0)
	assert_true(ours.skeleton.has_node("Sash") and ours.skeleton.has_node("TrousersL"), "a sash and full trousers")
	assert_false(ours.skeleton.has_node("Cap") or varn.skeleton.has_node("Sash"), "and neither wears the other's")
	varn.queue_free()
	ours.queue_free()


## The pictures travel in the app: together they stay small.
func test_the_men_stay_light() -> void:
	var bytes := 0
	for f: String in RealMen.files():
		var file := FileAccess.open(f, FileAccess.READ)
		if file:
			bytes += file.get_length()
	assert_true(bytes < 8600000, "%.1f MB" % (bytes / 1e6))      # men 5.6, women 2.6
	var tris := 0
	for mi in _model("peshmerga", 0, true).meshes():
		for s in mi.mesh.get_surface_count():
			tris += (mi.mesh.surface_get_arrays(s)[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
	# 18,000 until the trousers were cut fuller and lay in folds (B67): 300 more
	var most := 26000 if Settings.quality_at_least("high") else 18500
	assert_true(tris < most, "%d triangles close by" % tris)
