extends TestCase
## Test the threaded scene loader (fetch on a worker thread, progress,
## failure) and the cinematic camera (takes the view, hands it back,
## stops early).

const SCENE := "res://scenes/region/region.tscn"


func test_fetch_loads_on_a_thread() -> void:
	var ps: PackedScene = await SceneLoader.fetch(SCENE)
	assert_true(ps != null, "scene loaded")
	assert_false(SceneLoader.is_busy(), "loader idle after")
	assert_true(ps.can_instantiate())


func test_fetch_missing_scene_fails_cleanly() -> void:
	var ps: PackedScene = await SceneLoader.fetch("res://does/not/exist.tscn")
	assert_true(ps == null, "missing scene gives null")
	assert_false(SceneLoader.is_busy())


func test_cinematic_takes_and_returns_view() -> void:
	var root := Node3D.new()
	add_child(root)
	var game_cam := Camera3D.new()
	root.add_child(game_cam)
	game_cam.current = true
	var boss := Node3D.new()
	root.add_child(boss)
	boss.global_position = Vector3(0, 0, -10)
	var cine := CinematicCamera.new()
	root.add_child(cine)
	var shots := CinematicCamera.boss_shots(Vector3.ZERO, boss)
	assert_eq(shots.size(), 2)
	for s: Dictionary in shots:
		assert_true((s.from as Vector3).distance_to(s.to) < 4.0, "short moves")
	var ended := [false]
	cine.done.connect(func() -> void: ended[0] = true)
	cine.play([{"from": Vector3(0, 2, 4), "to": Vector3(0, 2, 3), "look": boss, "time": 0.2}], game_cam)
	await frames(2)
	assert_true(cine.camera.current, "cinematic camera has the view")
	assert_true(cine.playing)
	await get_tree().create_timer(0.8).timeout
	assert_true(ended[0], "track ended")
	assert_true(game_cam.current, "view handed back")
	cine.play(shots, game_cam)
	await frames(2)
	cine.stop()
	assert_false(cine.playing, "stopped early")
	assert_true(game_cam.current)
	root.queue_free()
	await frames(1)


func test_hud_cinematic_keeps_only_dialogue() -> void:
	var hud := HUD.new()
	add_child(hud)
	await frames(1)
	hud.objective_label.visible = true
	hud.set_cinematic(true)
	assert_true(hud.is_cinematic())
	assert_false(hud.objective_label.visible, "objective hidden")
	assert_false(hud.joystick.visible, "touch controls hidden")
	hud.dialogue.play([["A", "line"]])
	assert_true(hud.dialogue.visible, "dialogue still shows")
	hud.set_cinematic(true)
	hud.set_cinematic(false)
	assert_false(hud.is_cinematic())
	assert_true(hud.objective_label.visible, "restored")
	hud.queue_free()
	await frames(1)


func test_hold_keeps_animation_running() -> void:
	var e := Enemy.new().setup("brute", 1.0, Color.RED)
	add_child(e)
	await frames(1)
	e.hold(true)
	assert_eq(e.process_mode, Node.PROCESS_MODE_DISABLED)
	assert_true(e.model == null or e.model.can_process(), "model still animates")
	e.hold(false)
	assert_eq(e.process_mode, Node.PROCESS_MODE_INHERIT)
	e.queue_free()
	await frames(1)
