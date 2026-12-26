extends TestCase
## Village yards, rooms and the night's light (docs/VISUAL_QUALITY_AUDIT.md V5 to V10).




func test_a_room_is_furnished_and_can_still_be_walked() -> void:
	for plan: String in ["hall", "two_room"]:
		for seed_value in 12:
			var h := RojanHouse.build("stone", 5.0 + seed_value * 0.25, 6.2, 3.0, seed_value, plan)
			add_child(h)
			var door: Vector3 = h.get_meta("door")
			var body := h.get_node("Body") as StaticBody3D
			# a person's width straight in from the door, as far as the middle
			for cs: CollisionShape3D in body.get_children():
				var half := (cs.shape as BoxShape3D).size * 0.5
				if cs.position.y + half.y < 0.2 or cs.position.y - half.y > 1.8:
					continue
				for k in 5:
					var p := Vector2(door.x, door.z - 0.2 - k * (door.z - 0.6) / 5.0)
					assert_false(absf(p.x - cs.position.x) < half.x + 0.3 and absf(p.y - cs.position.z) < half.z,
						"%s %d: nothing stands in the way in" % [plan, seed_value])
			assert_true((h.get_node("Rug") as MeshInstance3D).mesh.get_faces().size() / 3 > 800, "things in it")
			h.free()


func test_daylight_comes_in_by_day_only() -> void:
	var h := RojanHouse.build("plaster", 6.0, 5.5, 3.0, 3)
	add_child(h)
	var l := h.get_node_or_null("Daylight") as SpotLight3D
	if not Settings.quality_at_least("medium"):
		assert_true(l == null, "none on low")
		return
	assert_eq(l.light_cull_mask, RojanHouse.LIGHT_LAYER, "lights the house, not the land")
	assert_true((l.transform.basis * Vector3.FORWARD).z < -0.5, "it shines into the room")
	RojanRooms.set_day(get_tree(), RojanLight.at(23.0, "clear").day)
	assert_false(l.visible, "dark at night")
	RojanRooms.set_day(get_tree(), RojanLight.at(12.0, "clear").day)
	assert_true(l.visible and l.light_energy > 1.0, "bright at noon")


func test_the_midday_sky_does_not_show_at_night() -> void:
	assert_true(float(RojanLight.at(0.0, "clear").sky) < 0.08, "a dark sky")
	var moon: Color = RojanLight.at(0.0, "clear").sun_color
	assert_true(moon.b - moon.r < 0.2, "the moon is pale, not blue")


func test_grass_grows_in_drifts() -> void:
	var g := RojanGrass.new()
	var low := 0
	var high := 0
	for i in 400:
		var d := g.drift(Vector2(i % 20, i / 20) * 7.0)
		assert_true(d >= 0.0 and d <= 1.0, "a share")
		low += int(d < 0.25)
		high += int(d > 0.75)
	assert_true(low > 60 and high > 60, "both thin turf and full drifts (%d, %d)" % [low, high])
	var near := g.drift(Vector2(50, 50))
	assert_near(near, RojanGrass.new().drift(Vector2(50, 50)), 0.0001, "the same on every machine")
	g.free()


func test_wheat_wears_the_photographed_ears() -> void:
	var m := RojanFields.stalk_material("wheat")
	assert_eq(float(m.get_shader_parameter("crop")), 3.0, "the seeding tuft")
	RojanFields.set_season(1.0, 0.0)
	assert_eq(float(m.get_shader_parameter("season_dry")), 1.0, "it ripens with the season")
	RojanFields.set_season(0.0, 0.0)


func test_yard_things_leave_room_to_walk() -> void:
	Campaign.new_campaign()
	var rj := (load(Rojan.SCENE_PATH) as PackedScene).instantiate() as Rojan
	add_child(rj)
	await physics_frames(30)
	var s := rj.settlements
	var kinds := {}
	var count := 0
	for n: Node3D in s.find_children("Yards_*", "", true, false):
		assert_true((n as MeshInstance3D).mesh.get_surface_count() <= 2, "two draws a village")
		assert_true((n as MeshInstance3D).mesh.get_faces().size() / 3 < 40000, "and light")
		for t: Array in n.get_meta("things"):
			var p: Vector2 = t[1]
			kinds[t[0]] = true
			count += 1
			assert_true(rj.terrain.road_distance(p) > 5.0 and RojanTrails.distance(p) >= 2.0, "off roads and paths")
			for hs in s.buildings:
				if not hs.has_meta("door") or hs.get_meta("kind") == "ruin":
					continue
				var d := hs.transform * ((hs.get_meta("door") as Vector3) + Vector3(0, 0, 0.6))
				assert_true(Vector2(d.x, d.z).distance_to(p) > 0.9, "%s clear of a door" % t[0])
	assert_true(count >= 30, "things in the yards (%d)" % count)
	assert_eq(kinds.size(), 4, "of every kind")
	rj.queue_free()
	await frames(2)
