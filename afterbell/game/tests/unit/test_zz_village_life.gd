extends TestCase
## Milestone G: villagers live a schedule of activities on a baked
## navigation mesh, greet the player, shelter from rain and flee hollows.

var rg: Region


func before_each() -> void:
	Campaign.new_campaign()
	Campaign.unlocked_chapter = 3


func after_each() -> void:
	if is_instance_valid(rg):
		rg.queue_free()
	Region.region_override = ""
	Campaign.new_campaign()
	await frames(2)


func _open(hour: float, weather := "clear") -> void:
	Campaign.world.hour = hour
	Region.region_override = "greece"
	rg = (load(Region.SCENE_PATH) as PackedScene).instantiate()
	rg.weather_override = weather
	add_child(rg)
	await physics_frames(6)
	rg.clock_running = false


func _in_house(p: Vector3) -> bool:
	for h: Array in rg.data.houses:
		var c: Vector2 = h[0]
		var rotated := absf(float(h[1])) > 0.1
		var half := Vector2(2.5, 3.25) if rotated else Vector2(3.25, 2.5)
		if absf(p.x - c.x) < half.x - 0.1 and absf(p.z - c.y) < half.y - 0.1:
			return true
	return false


func test_navmesh_is_baked_round_the_houses() -> void:
	await _open(9.0)
	assert_true(rg.nav != null and rg.nav.navigation_mesh.get_polygon_count() > 100, "a navmesh is baked over the village")
	var map := rg.get_world_3d().navigation_map
	var k: NPC = rg.npcs.kleon
	var path := PackedVector3Array()
	for i in 60:   # the map syncs a few frames after the region is added
		path = NavigationServer3D.map_get_path(map, k.global_position, k.home_door, true)
		if path.size() > 0:
			break
		await get_tree().physics_frame
	assert_true(path.size() > 2, "the shepherd has a path home (%d points)" % path.size())
	var inside := 0
	for i in range(1, path.size()):
		for t in 8:
			if _in_house(path[i - 1].lerp(path[i], t / 8.0)):
				inside += 1
	assert_eq(inside, 0, "the path never cuts through a house")
	for n: NPC in rg.npcs.values():
		if n.id != "ione":
			assert_true(n.has_home, "%s has a door to go home to" % n.id)


func test_activities_set_the_pose() -> void:
	await _open(7.5)
	await physics_frames(3)
	var ione: NPC = rg.npcs.ione
	assert_eq(ione.activity, "pray")
	assert_eq(_idle_clip(ione), &"Fixing_Kneeling", "the priestess kneels at the shrine")
	assert_eq((rg.npcs.kleon as NPC).activity, "tend")
	assert_eq(_idle_clip(rg.npcs.kleon), &"Crouch_Idle", "the shepherd crouches in the field")
	assert_eq((rg.npcs.doros as NPC).activity, "patrol")


func test_talkers_pair_up_at_noon() -> void:
	await _open(13.5)
	await physics_frames(30)
	var ione: NPC = rg.npcs.ione
	var thalia: NPC = rg.npcs.thalia
	assert_eq(ione.activity, "talk")
	assert_true(ione.partner != null, "Ione has someone to talk with")
	assert_eq(_idle_clip(ione), &"Idle_Talking")


func test_sitting_on_the_bench() -> void:
	await _open(19.0)
	await physics_frames(3)
	var k: NPC = rg.npcs.kleon
	assert_eq(k.activity, "sit")
	assert_eq(rg.builder.benches.size(), 1, "a bench where Kleon sits")
	assert_eq(_idle_clip(k), &"Sitting_Idle")
	var f := Vector3(sin(k.rotation.y), 0, cos(k.rotation.y))
	assert_true(f.dot(k.seat_facing) > 0.9, "he sits facing out from the bench")


func test_walks_home_and_goes_inside() -> void:
	await _open(15.0)
	await physics_frames(30)
	var t: NPC = rg.npcs.thalia
	t.set_marker("")
	Campaign.world.hour = 20.1
	rg._hour_int = -1
	rg._apply_time()
	assert_eq(t.activity, "home")
	var cut := false
	var end := Time.get_ticks_msec() + 15000
	while not t.indoors and Time.get_ticks_msec() < end:
		await get_tree().physics_frame
		if _in_house(t.global_position):
			cut = true
	assert_true(t.indoors, "the smith reaches her door and goes in")
	assert_false(cut, "without walking through a wall")
	assert_false(t.visible, "and is out of sight")
	assert_false(t.talk.enabled)
	t.set_marker("!")
	assert_true(t.visible and not t.indoors, "someone with a quest marker always comes out")


func test_greets_the_player() -> void:
	await _open(7.5)
	var ione: NPC = rg.npcs.ione
	rg.player.global_position = ione.global_position + Vector3(2, 0.3, 0)
	rg._update_villagers()
	assert_true(ione._bark.visible, "Ione greets the player")
	assert_eq(ione._bark.text, ione.greet_lines[0])
	ione._bark.visible = false
	rg._update_villagers()
	assert_false(ione._bark.visible, "only once while the player stays close")
	rg.player.global_position = ione.global_position + Vector3(12, 0.3, 0)
	rg._update_villagers()
	rg.player.global_position = ione.global_position + Vector3(2, 0.3, 0)
	rg._update_villagers()
	assert_true(ione._bark.visible, "and again after the player left and came back")


func test_rain_sends_villagers_home() -> void:
	await _open(9.0, "rain")
	rg._update_villagers()
	var t: NPC = rg.npcs.thalia
	assert_eq(t.mode, "shelter", "the smith heads in from the rain")
	assert_true(t.is_walking())
	assert_true(t._goal.distance_to(t.home_door) < 0.1)


func test_hollows_make_them_run() -> void:
	await _open(9.0)
	var t: NPC = rg.npcs.thalia
	t.sense(rg.player.global_position, t.global_position + Vector3(8, 0, 0), false, false)
	assert_eq(t.mode, "flee")
	assert_true(t._bark.visible, "with a shout")
	var p0 := t.global_position
	await physics_frames(30)
	assert_true(t.global_position.distance_to(p0) > 1.5, "running, not walking (%.2f m in half a second)" % t.global_position.distance_to(p0))


func _idle_clip(n: NPC) -> StringName:
	var loco := (n.animator.tree.tree_root as AnimationNodeBlendTree).get_node(&"loco") as AnimationNodeBlendSpace1D
	return (loco.get_blend_point_node(0) as AnimationNodeAnimation).animation


func test_bodies_fade_when_the_camera_is_inside() -> void:
	await _open(9.0)
	var m := (rg.npcs.ione as NPC).model
	m.set_near_fade(0.0)
	assert_eq(m._faded, 0.0)
	m.set_near_fade(1.0)
	var any_visible := false
	for c in m.skeleton.get_children():
		if c is MeshInstance3D and (c as MeshInstance3D).visible:
			any_visible = true
	assert_false(any_visible, "fully faded = hidden")
	m.set_near_fade(0.0)
	for c in m.skeleton.get_children():
		if c is MeshInstance3D:
			assert_true((c as MeshInstance3D).visible, "and back to solid")


func test_hud_text_sits_on_a_plate_fitted_to_it() -> void:
	await _open(9.0)
	var hud: HUD = rg.hud
	var l: Label = hud.objective_label
	assert_true(l.get_theme_stylebox(&"normal") is StyleBoxFlat, "objective text has a backing plate")
	l.text = "Go"
	hud.fit_plate(l, 600.0)
	var short := l.size.x
	l.text = "Find the sea gate on the eastern cliffs and speak to the priestess"
	hud.fit_plate(l, 600.0)
	assert_true(short < 120.0, "a short line gets a short plate (%.0f px)" % short)
	assert_true(l.size.x > short and l.size.x <= 600.0, "a long one a wider plate, capped")
