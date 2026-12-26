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


func test_the_sky_is_veiled_by_day_and_covered_at_night() -> void:
	assert_between(float(RojanLight.at(12.0, "clear").sky_cover), 0.85, 0.96, "midday is veiled, with a little of the photo's cloud (F66)")
	assert_true(float(RojanLight.at(0.0, "clear").sky_cover) > 0.9, "night hides it")
	assert_true(float(RojanLight.at(18.2, "clear").sky_cover) > 0.5, "so does dusk")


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
				if mi.mesh.surface_get_material(s) == FieldClothes.cloth_material():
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


## Sleeves torn from the hands: a cut that moved the arms, which lie along
## the shoulders in the rest pose.
func test_the_sleeves_reach_the_hands() -> void:
	var m := _person("peshmerga", 0)
	var hand := m.skeleton.get_bone_global_rest(m.skeleton.find_bone("hand_l")).origin
	var mi := m.meshes()[0]
	var near := INF
	for s in mi.mesh.get_surface_count():
		if mi.mesh.surface_get_material(s) == FieldClothes.cloth_material():
			for v: Vector3 in mi.mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]:
				near = minf(near, v.distance_to(hand))
	assert_true(near < 0.08, "the cuff ends %.2f m from the wrist" % near)


func test_a_prepared_look_is_the_one_worn() -> void:
	CharacterModel._merged_cache.erase("militia|2")
	FieldClothes.prewarm(["militia"])
	assert_true(CharacterModel._pending.has("militia|2"), "it is on its way")
	var m := _person("militia", 2)
	assert_eq(m.meshes()[0].mesh, (CharacterModel._merged_cache["militia|2"] as Array)[0], "and worn as prepared")
	while not CharacterModel.settle_prewarm():
		await frames(1)


func test_a_friend_wears_their_side_in_rojan_only() -> void:
	var there := RemotePlayer.new().setup(7, "Friend", 2, "militia")
	var story := RemotePlayer.new().setup(8, "Friend", 2)
	made.append_array([there, story])
	add_child(there)
	add_child(story)
	assert_eq(there.model.outfit, "militia", "in Rojan: the side's clothes")
	assert_eq(there.model.outfit_variant, "2", "and the look they picked")
	assert_eq(story.model.outfit, "huntress", "elsewhere: the hero, as before")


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
