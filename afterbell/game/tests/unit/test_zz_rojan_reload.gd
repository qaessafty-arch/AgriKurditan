extends TestCase
## Each gun is loaded its own way (GunReload), friends' reloads are seen,
## the badly hurt limp (Gaits.HURT) and nothing the game needs is left out of
## the packages.


func test_every_gun_has_a_way_that_starts_and_ends_on_the_gun() -> void:
	for gun in GunModels.ORDER:
		assert_true(GunReload.OF.has(gun), "%s has a way" % gun)
		var w := GunReload.way(gun)
		assert_near(GunReload.along(w.path, 0.0), 0.0, 0.001, "%s: the hand starts on the gun" % gun)
		assert_near(GunReload.along(w.path, 1.0), 0.0, 0.001, "%s: and ends on it" % gun)
		assert_near(GunReload.along(w.tip, 1.0), 0.0, 0.001, "%s: held as before at the end" % gun)
		var last := 0.0
		var belt := 0.0
		for i in 201:
			var f := GunReload.along(w.path, i / 200.0)
			assert_true(absf(f - last) < 0.12, "%s: no jump at %.1f%%" % [gun, i * 0.5])
			last = f
			belt = maxf(belt, f)
		assert_near(belt, 2.0, 0.001, "%s: rounds come from the belt" % gun)
		assert_true(GunReload.along(w.path, w.carries[0]) > 1.5, "%s: they are in the hand from the belt" % gun)
		assert_near(GunReload.along(w.path, w.carries[1]), 1.0, 0.05, "%s: and gone once they are in" % gun)


func _fighter() -> CharacterModel:
	var m := CharacterModel.new()
	m.outfit = "peshmerga"
	m.outfit_variant = "0"
	m.distance_lod = false
	add_child(m)
	m.anim_player.play(&"Idle")
	RojanKit.rifle_attachment(m)
	return m


func test_the_rounds_are_seen_only_while_they_are_carried() -> void:
	var m := _fighter()
	var hold := RojanKit.hold_of(m)
	for gun in GunModels.ORDER:
		hold.take(gun)
		var c: Array = GunReload.way(gun).carries
		hold.reloading = (float(c[0]) + float(c[1])) * 0.5
		for i in 20:
			await get_tree().process_frame
		var r := hold.get("_rounds") as MeshInstance3D
		assert_true(r != null and r.visible, "%s: in the hand" % gun)
		hold.reloading = 0.0
		for i in 3:
			await get_tree().process_frame
		assert_false(r.visible, "%s: not after it" % gun)
	m.queue_free()


func test_the_shotgun_tips_down_and_the_revolver_up() -> void:
	var m := _fighter()
	var hold := RojanKit.hold_of(m)
	var seen := {}
	for gun: String in ["shotgun", "revolver"]:
		hold.take(gun)
		hold.reloading = 0.22
		for i in 25:
			await get_tree().process_frame
		seen[gun] = (hold.get("_rifle") as MeshInstance3D).global_basis.x.normalized().y
	assert_true(seen.shotgun < -0.2, "barrels down (%.2f)" % seen.shotgun)
	assert_true(seen.revolver > 0.6, "muzzle up (%.2f)" % seen.revolver)
	m.queue_free()


func test_a_friends_magazine_is_counted_from_their_shots() -> void:
	var g := Firearm.new("shotgun")
	g.shot_seen()
	assert_eq(g.reload_share(), 0.0, "one barrel left")
	g.shot_seen()
	assert_true(g.reload_share() > 0.0, "both fired: they load")
	g.step(1.0)
	var half := g.reload_share()
	assert_true(half > 0.3 and half < 0.5, "part of the way (%.2f)" % half)
	g.shot_seen()
	assert_eq(g.reload_share(), 0.0, "a shot says they had finished")
	assert_eq(g.ammo, 1, "from a full gun")


func test_the_badly_hurt_limp_until_they_mend() -> void:
	assert_false(Gaits.limping(0.35, false), "not yet")
	assert_true(Gaits.limping(0.29, false), "badly hurt")
	assert_true(Gaits.limping(0.35, true), "still")
	assert_false(Gaits.limping(0.41, true), "mended")
	assert_false(Gaits.limping(0.0, true), "the dead do not walk")
	for i in Gaits.HURT.size():
		assert_eq(Gaits.HURT[i][0], Gaits.MEN[i][0], "the same paces")
		assert_eq(Gaits.HURT[i][0], Gaits.WOMEN[i][0], "for women too")


func test_a_limp_bends_the_back_and_the_story_does_not_limp() -> void:
	var m := _fighter()
	var a := PlayerAnimator.new()
	add_child(a)
	a.setup(m, true)
	var lean := []
	for share: float in [1.0, 0.2]:
		a.set_health(share)
		var sum := 0.0
		for i in 90:
			a.update_locomotion(1.4, true, 0.0)
			await get_tree().process_frame
			if i >= 30:
				var sk := m.skeleton
				var up := sk.get_bone_global_pose(sk.find_bone(m.bone("Head"))).origin - sk.get_bone_global_pose(sk.find_bone(m.bone("pelvis"))).origin
				sum += up.normalized().z / 60.0
		lean.append(sum)
	assert_true(lean[1] > lean[0] + 0.1, "bent over it (%.2f, %.2f)" % lean)
	for r: float in [1.4, 2.0, 3.3]:
		assert_true(Gaits.rate(r, Gaits.HURT) < 1.6, "%.1f m/s does not patter (%.2f)" % [r, Gaits.rate(r, Gaits.HURT)])
	m.queue_free()
	a.queue_free()
	var s := CharacterModel.new()
	s.outfit = "ranger"
	add_child(s)
	var b := PlayerAnimator.new()
	add_child(b)
	b.setup(s)
	b.set_health(0.1)
	assert_false(b.hurt, "the story's people keep their own walk")
	s.queue_free()
	b.queue_free()


## Files left out of the packages (export_presets.cfg) are named by nothing
## in the game: not in a script or scene, not by another asset.
func test_what_the_packages_leave_out_is_not_used() -> void:
	var cfg := ConfigFile.new()
	assert_eq(cfg.load("res://export_presets.cfg"), OK)
	var out: PackedStringArray = []
	for k in ["preset.0", "preset.1"]:
		for f: String in String(cfg.get_value(k, "exclude_filter")).split(","):
			var p := f.strip_edges()
			if p.begins_with("assets/") and p not in out:
				out.append(p)
	assert_true(out.size() >= 6, "some are left out")
	var files: Array[String] = []
	_walk("res://", files)
	for p in files:
		var inside := false
		for o in out:
			inside = inside or p.trim_prefix("res://").match(o)
		if inside or p.begins_with("res://tests/"):
			continue
		var text := ""
		if p.get_extension() in ["gd", "tscn", "tres", "gdshader"]:
			text = FileAccess.get_file_as_string(p)
		elif p.get_extension() in ["res", "scn", "glb", "gltf"] and ResourceLoader.exists(p):
			text = "\n".join(ResourceLoader.get_dependencies(p))
		for o in out:
			var name_ := o.trim_suffix("/*").get_file()
			var hit := text.contains("/" + name_) or text.contains("\"" + name_ + "\"")
			if hit:
				assert_true(false, "%s uses %s" % [p, o])


func _walk(d: String, into: Array[String]) -> void:
	for f in DirAccess.get_files_at(d):
		into.append(d.path_join(f))
	for s in DirAccess.get_directories_at(d):
		if not s.begins_with("."):
			_walk(d.path_join(s), into)
