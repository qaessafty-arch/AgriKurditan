extends TestCase
## Rojan's look: the light for each hour, the people lit by house lamps, the
## edges round the houses, and the field clothes of the two sides.

var made: Array[Node] = []


func after_each() -> void:
	for n in made:
		if is_instance_valid(n):
			n.queue_free()
	made.clear()
	await frames(2)


func _person(side: String, look: int) -> CharacterModel:
	var m := CharacterModel.new()
	m.outfit = side
	m.outfit_variant = str(look)
	add_child(m)
	made.append(m)
	return m


func test_night_ground_has_its_own_light() -> void:
	var night := RojanLight.at(0.0, "clear")
	var c: Color = night.ambient_color
	assert_true(c.get_luminance() * float(night.ambient) > 0.12, "the night ground is not black")
	assert_true(float(night.sky_share) < 0.05, "the light no longer comes from the darkened sky photo")
	assert_true(c.b > c.r, "moonlight is cool")


func test_the_sky_shows_by_day_and_is_covered_at_night() -> void:
	# F100: the photo's sky and cloud are seen by day (F66 veiled them)
	assert_between(float(RojanLight.at(12.0, "clear").sky_cover), 0.1, 0.4, "midday")
	assert_true(float(RojanLight.at(12.0, "storm").sky_cover) > 0.9, "a storm closes it")
	assert_true(float(RojanLight.at(0.0, "clear").sky_cover) > 0.9, "night hides it")
	assert_true(float(RojanLight.at(18.2, "clear").sky_cover) > 0.5, "so does dusk")
	var noon: Color = RojanLight.at(12.0, "clear").haze
	var evening: Color = RojanLight.at(17.7, "clear").haze
	assert_true(noon.b > noon.r and evening.r > evening.b, "blue distance by day, gold in the evening")


func test_the_light_changes_smoothly_through_the_day() -> void:
	for w in ["clear", "rain"]:
		var last := RojanLight.at(0.0, w)
		for i in range(1, 24 * 60 + 1):
			var now := RojanLight.at(fmod(i / 60.0, 24.0), w)
			for k: String in ["ambient", "sky", "sky_cover", "sky_share"]:
				var step := absf(float(now[k]) - float(last[k]))
				if step > 0.06:
					assert_true(false, "%s, %s jumps by %.2f at %.2f h" % [w, k, step, i / 60.0])
					return
			last = now
	assert_true(true, "no jump between two minutes")


func test_every_look_of_both_sides_builds_whole() -> void:
	for side: String in ["peshmerga", "militia"]:
		var shapes := {}
		for look in FieldClothes.LOOKS:
			var m := _person(side, look)
			var list := m.meshes()
			assert_eq(list.size(), 1, "%s %d is one mesh" % [side, look])
			var mi := list[0]
			var cloth := 0
			var high := 0.0
			for s in mi.mesh.get_surface_count():
				if mi.mesh.surface_get_material(s) == (FieldClothes.cloth_material() if FieldClothes.man_of(side, look) == "" else RealMen.cloth_material()):
					cloth += 1
					var a := mi.mesh.surface_get_arrays(s)
					for c: Color in a[Mesh.ARRAY_COLOR]:
						high = maxf(high, c.get_luminance())
			assert_eq(cloth, 1, "%s %d: all its clothes are one surface" % [side, look])
			assert_true(high < 0.95, "%s %d: no cloth is pure white" % [side, look])
			assert_true(mi.mesh.get_surface_count() <= 4, "%s %d: four surfaces at most" % [side, look])
			for b in mi.skin.get_bind_count():
				if m.skeleton.find_bone(mi.skin.get_bind_name(b)) < 0:
					assert_true(false, "%s %d: bone %s is unknown" % [side, look, mi.skin.get_bind_name(b)])
			shapes[mi.mesh] = true
		assert_eq(shapes.size(), FieldClothes.LOOKS, "%s: every look is its own" % side)


func test_a_prepared_look_is_the_one_worn() -> void:
	CharacterModel._merged_cache.erase("militia|2")
	FieldClothes.prewarm(["militia"])
	assert_true(CharacterModel._pending.has("militia|2"), "it is on its way")
	var m := _person("militia", 2)
	assert_eq(m.meshes()[0].mesh, (CharacterModel._merged_cache["militia|2"] as Array)[0], "and worn as prepared")
	while not CharacterModel.settle_prewarm():
		await frames(1)


func test_a_friend_wears_their_side() -> void:
	var there := RemotePlayer.new().setup(7, "Friend", 2, "militia")
	var none := RemotePlayer.new().setup(8, "Friend", 2)
	made.append_array([there, none])
	add_child(there)
	add_child(none)
	assert_eq(there.model.outfit, "militia", "the side's clothes")
	assert_eq(there.model.outfit_variant, "2", "and the look they picked")
	assert_eq(none.model.outfit, "peshmerga", "no side yet: the default")


func test_house_lamps_light_people() -> void:
	var m := _person("peshmerga", 1)
	RojanHouse.light_people(m)
	for mi in m.meshes():
		assert_true(mi.layers & RojanHouse.LIGHT_LAYER != 0, "on the lamps' layer")
		assert_true(mi.layers & 1 != 0, "and still on the sun's")


func test_edges_keep_clear_of_the_door_and_off_the_low_preset() -> void:
	var before: Variant = Settings.get_value("graphics/quality")
	var terrain := RojanTerrain.new()
	var h := RojanHouse.build("stone", 6.0, 5.0, 3.0, 77, "hall")
	made.append(h)
	h.set_meta("size", Vector3(6.0, 5.0, 3.0))   # as RojanSettlements marks it
	add_child(h)
	var list: Array[Node3D] = [h]
	Settings.set_value("graphics/quality", "low", false)
	var low := RojanEdges.build(terrain, list)
	made.append(low)
	assert_eq(low.get_child_count(), 0, "nothing on low")
	Settings.set_value("graphics/quality", "high", false)
	var high := RojanEdges.build(terrain, list)
	made.append(high)
	assert_true(high.get_child_count() > 0, "stones and tufts on high")
	var door: Vector3 = h.get_meta("door")
	for mi: MultiMeshInstance3D in high.get_children():
		for i in mi.multimesh.instance_count:
			var p := mi.position + mi.multimesh.get_instance_transform(i).origin
			assert_false(p.z > 2.5 and absf(p.x - door.x) < 1.5, "the doorway is clear")
	Settings.set_value("graphics/quality", before, false)


func test_the_rojan_card_shows_the_player_and_stays_short() -> void:
	Campaign.new_campaign()
	var rj: Rojan = (load(Rojan.SCENE_PATH) as PackedScene).instantiate()
	made.append(rj)
	add_child(rj)
	await physics_frames(3)
	assert_eq(rj.player.model.outfit, "peshmerga", "the player wears their side's clothes")
	assert_eq(rj.hud.vitals.portrait.outfit, "peshmerga", "and so does the face on the card")
	assert_true(rj.hud.objective_label.text.split("\n")[0].length() <= 60, "the war line fits one line")
	var looks := {}
	for s: RojanSoldier in rj.forces.soldiers:
		assert_eq(s.model.outfit, s.side, "every soldier wears their side")
		looks[s.model.outfit_variant] = true
	assert_true(looks.size() >= 3, "and they are not all alike")


## B46: down from a mountain at once, the mist must not take the picture.
func test_the_mist_never_stands_over_the_eye() -> void:
	var sun := DirectionalLight3D.new()
	var look := RojanLook.new(Environment.new(), sun)
	look.terrain = RojanTerrain.new()
	for at: Vector2 in [Vector2(2290, -330), Vector2(-300, 2090), Vector2(-2352, 700)]:
		for i in 3:
			var eye := Vector3(at.x, look.terrain.height(at.x, at.y) + 3.0, at.y)
			look._looked = -INF
			look._lay_mist(eye, 1.0 if at.x > 2000.0 and i == 0 else 0.05)
			assert_true(look.env.fog_height <= eye.y - 7.99, "%s: mist at %.0f, eye at %.0f" % [at, look.env.fog_height, eye.y])
	sun.free()
