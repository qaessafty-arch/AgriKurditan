extends TestCase
## The device test: its sums, and that it visits its places, writes a
## report and leaves the game as it found it.

var rj: Rojan


func after_each() -> void:
	if is_instance_valid(rj):
		rj.queue_free()
	rj = null
	await frames(3)


func test_the_sums() -> void:
	assert_true(PerfStats.summary(PackedFloat32Array()).is_empty(), "no frames, no numbers")
	var ms := PackedFloat32Array()
	ms.resize(990)
	ms.fill(10.0)
	for i in 10:
		ms.append(200.0)
	var s := PerfStats.summary(ms)
	assert_near(s.fps, 1000.0 * 1000 / 11900.0, 0.01, "the average is over time, not over frames")
	assert_near(s.low, 5.0, 0.01, "the slowest hundredth")
	assert_eq([s.jank, s.stutter, s.spikes], [10, 10, 10], "the hitches")
	assert_near(s.worst_ms, 200.0, 0.01, "the worst")
	assert_true(s.first > s.last, "it got slower at the end")


func test_it_visits_them_all_and_leaves_no_trace() -> void:
	Campaign.new_campaign()
	RojanSave.on = false
	RojanSave.resume = false
	rj = (load(Rojan.SCENE_PATH) as PackedScene).instantiate()
	add_child(rj)
	await physics_frames(8)
	var saver := RojanSave.new().setup(rj)
	rj.saver = saver
	add_child(saver)
	Campaign.world.hour = 15.0
	var day: int = Campaign.world.day
	var from := rj.player.global_position
	var t := RojanPerfTest.new().setup(rj)
	t.seconds = 0.3
	t.settle = 0.05
	rj.add_child(t)
	assert_false(saver.save(), "nothing is saved while it runs")
	var been := {}
	var near_cliffs := INF
	var foot := rj.terrain.ground(RojanPerfTest.WILD.cliffs[0])
	for i in 600:
		if t.report != "":
			break
		been[RojanRegions.at(Vector2(rj.player.global_position.x, rj.player.global_position.z))] = true
		near_cliffs = minf(near_cliffs, rj.player.global_position.distance_to(foot))
		await frames(1)
	assert_true(been.has("old_village") and been.has("pasture_hamlet"), "it went to the villages")
	assert_true(near_cliffs < 40.0, "and under the cliffs (%.0f m)" % near_cliffs)
	assert_eq(t.results.size(), 4, "four places")
	for r: Array in t.results:
		assert_true(r[1].frames > 0, "%s has frames" % r[0])
	assert_true(t.report.contains("Starting base") and t.report.contains("Cliffs above") and t.report.contains("Heat is not measured"), "the report")
	assert_eq(FileAccess.get_file_as_string(t.path), t.report, "written to a file")
	assert_near(float(Campaign.world.hour), 15.0, 0.1, "the hour is put back")
	assert_eq(Campaign.world.day, day, "and the day")
	assert_true(rj.player.global_position.distance_to(from) < 1.0, "and the player")
	assert_false(saver.hold, "saving goes on")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(t.path))
	t.queue_free()
	# the owner's first report from a phone said nothing: it was stopped in the
	# first place, and what had been measured there was thrown away
	var cut := RojanPerfTest.new().setup(rj)
	cut.settle = 0.0
	rj.add_child(cut)
	for i in 600:
		if cut._ms.size() > 5:
			break
		await frames(1)
	cut.stop()
	assert_eq([cut.finished, cut.results.size()], [0, 1], "a place left half-way is kept")
	assert_true(cut.report.contains("average") and cut.report.contains("cut short") and cut.report.contains("Short round"), "and reported as such")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(cut.path))
	rj.saver = null
	saver.queue_free()


## The phone's report said a frame took 345 ms and not why, and "game memory 0 MB".
func test_a_long_frame_says_what_it_was_busy_with() -> void:
	assert_true(RojanPerfTest.memory_mb() > 50.0, "%.0f MB" % RojanPerfTest.memory_mb())
	var t := RojanPerfTest.new()
	t._at = 1
	t._t = 23.0
	t._ms = PackedFloat32Array([16.0, 345.0, 90.0])
	t._began = 1000000
	t._drew = 1200000
	t._handed = 1240000
	t._explain(345.0, 1345000)
	assert_true(str(t._slow[0][1]).begins_with("345 ms at 23 s: game 200, drawing 40, waiting 105;"), str(t._slow))
	for i in 6:
		t._explain(60.0 + i, 1345000)
	t._keep()
	assert_eq((t.results[0][1].slow as Array).size(), 4, "the four longest")
	assert_true(t.text().contains("  long: 345 ms at 23 s"), "in the report")
	t.free()


## Each villager who came into sight had the body's file read again (F118).
func test_the_body_is_read_once() -> void:
	var first := CharacterModel.new()
	first.outfit = "villager"
	add_child(first)
	first.free()
	await frames(2)
	assert_true(ResourceLoader.has_cached(CharacterModel.BODY), "kept with nobody there")
	var m := CharacterModel.new()
	m.outfit = "villager"
	add_child(m)
	assert_true(m.skeleton.has_node(^"Merged"), "dressed")
	assert_true(not m.skeleton.has_node(^"Superhero_Female") and not m.skeleton.has_node(^"Eyes"), "without the parts under the clothes")
	m.free()


## What is shown behind the loading screen held the map back for some frames, and the
## stronghold's marksmen, sent to their towers meanwhile, found none (F118).
func test_the_map_is_whole_after_a_loading_screen() -> void:
	RojanSave.on = false
	LoadPacer.begin()
	var rj: Rojan = (load(Rojan.SCENE_PATH) as PackedScene).instantiate()
	add_child(rj)
	while rj.building:
		await frames(1)
	LoadPacer.end()
	await physics_frames(10)
	assert_true(rj.get_node_or_null(^"Lookout/FirstSight") == null, "nothing of it is left")
	var up := 0
	for s in rj.forces.soldiers:
		if s.place == "militia_stronghold" and s.role == "sniper":
			up += int(s.global_position.y > rj.terrain.height(s.global_position.x, s.global_position.z) + 5.0)
	assert_eq(up, 2, "both marksmen stand on their towers")
	rj.free()
	RojanSave.on = true


## The touch HUD cost 127 draw calls, one a circle and one a ring.
func test_a_button_is_one_shape_whatever_is_on_it() -> void:
	var b := DiscBatch.new()
	assert_true(b.is_empty(), "nothing yet")
	b.disc(Vector2(50, 50), 40.0, Color.BLACK).ring(Vector2(50, 50), 39.0, 2.0, Color.WHITE).ring(Vector2(50, 50), 36.0, 4.0, Color.RED, -PI * 0.5, PI)
	var far := 0.0
	for p in b._pts:
		far = maxf(far, p.distance_to(Vector2(50, 50)))
	assert_near(far, 40.0 + DiscBatch.SOFT, 0.01, "no wider than its disc")
	assert_eq(b._pts.size(), b._cols.size(), "a colour a point")
	for i in b._idx:
		assert_true(i < b._pts.size(), "every corner exists")
	var item := Control.new()
	add_child(item)
	b.flush(item)
	assert_true(b.is_empty(), "drawn and done")
	item.queue_free()
	for path: String in ["touch_button", "touch_joystick", "rojan_minimap", "vitals_bar"]:
		var code := FileAccess.get_file_as_string("res://ui/hud/%s.gd" % path)
		assert_false(code.contains("draw_circle(") or code.contains("draw_arc("), "%s draws its circles together" % path)


## A minute there is only fair if nobody hostile is near enough to start a
## fight, and the rock is there to be looked at.
func test_the_cliff_stop_is_quiet_and_has_cliffs() -> void:
	var at: Vector2 = RojanPerfTest.WILD.cliffs[0]
	for id: String in RojanTerrain.PLACES:
		if RojanTerrain.PLACES[id].get("side", "") == "militia":
			var d := at.distance_to(RojanTerrain.PLACES[id].at) - float(RojanTerrain.PLACES[id].radius)
			assert_true(d > 250.0, "%s is %.0f m away" % [id, d])
	assert_true(at.distance_to(RojanBeds.AT) < RojanBeds.FULL, "inside the Cliff Country")
