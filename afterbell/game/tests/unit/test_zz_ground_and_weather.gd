extends TestCase
## The ground and the weather under everybody: footprints appear only on soft
## ground, a friend's too; rain soaks and dries the world, and fog follows
## dawn and rain.

var _root: Node3D


class SandWest:
	extends RefCounted
	## Soft sand west of x = 0, stone east of it.
	func ground_surface(pos: Vector3) -> StringName:
		return &"sand" if pos.x < 0.0 else &""


func before_each() -> void:
	Reactions.reset()
	_root = Node3D.new()
	add_child(_root)


func after_each() -> void:
	_root.queue_free()
	Reactions.reset()
	Weather.set_wetness(0.0)
	await frames(2)


func _player(at: Vector3) -> Player:
	var p := Player.new()
	p.add_to_group("player")
	_root.add_child(p)
	p.global_position = at
	return p


func test_footprints_only_on_soft_ground() -> void:
	TestWorld.floor(_root)
	var ground := SandWest.new()
	Reactions.surface_source = ground
	var p := _player(Vector3(-12, 0.05, 0))
	var seen := []
	p.stepped.connect(func(_at: Vector3, s: StringName) -> void: seen.append(s))
	await physics_frames(10)
	p.move_override = Vector2(1, 0)    # east, across the line at x = 0
	await physics_frames(300)
	p.move_override = Vector2.INF
	assert_true(p.global_position.x > 3.0, "walked from sand onto stone (x %.1f)" % p.global_position.x)
	assert_true(p.steps >= 8, "footsteps by distance (%d)" % p.steps)
	var prints := Reactions.footprints()
	var on_sand := seen.count(&"sand")
	assert_true(on_sand >= 3, "steps on the sand (%d)" % on_sand)
	assert_eq(prints.count, on_sand, "a print for each step on sand, none on stone")
	for i in prints.multimesh.visible_instance_count:
		assert_true(prints.multimesh.get_instance_transform(i).origin.x < 0.5, "every print lies on the sand")


func test_a_friends_steps_leave_prints_here() -> void:
	TestWorld.floor(_root)
	var ground := SandWest.new()
	Reactions.surface_source = ground
	var r := RemotePlayer.new().setup(21, "Friend", 0)
	_root.add_child(r)
	await frames(2)
	var fp := Reactions.footprints()
	var before := fp.count
	# the friend's device reports them jogging along the sand
	for i in 60:
		r.set_state(Vector3(-10.0 + float(i) * 0.08, 0.0, 0.0), PI / 2.0, 4.6, true, 0.0, 1.0, Net.ROJAN)
		await frames(1)
	assert_true(r.steps > 0, "the friend stepped here (%d)" % r.steps)
	assert_true(fp.count > before, "their prints show in our sand (%d)" % (fp.count - before))
	var n := r.steps
	for i in 20:
		r.set_state(r._to, PI / 2.0, 0.0, true, 0.0, 1.0, Net.ROJAN)
		await frames(1)
	assert_eq(r.steps, n, "no steps while they stand still")
	for i in 20:
		r.set_state(Vector3(-5.2 + float(i) * 0.08, 2.0, 0.0), PI / 2.0, 4.6, false, 1.0, 1.0, Net.ROJAN)
		await frames(1)
	assert_eq(r.steps, n, "nor while they are in the air")


func test_rain_soaks_in_and_dries_out() -> void:
	Weather.set_wetness(0.0)
	Weather.step(true, Weather.WET_IN * 0.5)
	assert_near(Weather.wetness, 0.5, 0.01, "half soaked after half the soak time")
	Weather.step(true, Weather.WET_IN)
	assert_near(Weather.wetness, 1.0, 0.001, "soaked")
	Weather.step(false, Weather.DRY_OUT * 0.5)
	assert_near(Weather.wetness, 0.5, 0.01, "drying is slower than soaking")
	Weather.step(false, Weather.DRY_OUT)
	assert_near(Weather.wetness, 0.0, 0.001, "dry")
	Weather.set_wetness(0.7)
	assert_near(Weather.wetness, 0.7, 0.001, "set at once")
	# The headless dummy renderer keeps no global shader values (get returns
	# null), so the published value is only checked under a real renderer.
	var g: Variant = RenderingServer.global_shader_parameter_get(&"wetness")
	if g != null:
		assert_near(float(g), 0.7, 0.001, "published to shaders")
	assert_true(&"wetness" in RenderingServer.global_shader_parameter_get_list() or g == null, "global declared")


func test_height_fog_gathers_at_dawn_and_in_rain() -> void:
	assert_true(Weather.height_fog(6.5, "clear") > Weather.height_fog(13.0, "clear") * 3.0, "dawn mist")
	assert_true(Weather.height_fog(13.0, "rain") > Weather.height_fog(13.0, "clear"), "rain mist")
	assert_true(Weather.height_fog(13.0, "rain") < 0.1, "never a wall of fog")
