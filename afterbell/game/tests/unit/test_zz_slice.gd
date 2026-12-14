extends TestCase
## End-to-end: the real main scene. Awaken the ring, walk through it into
## the Veil, collect the shards, walk back. Named zz so it runs last.

var main: Node3D


func before_each() -> void:
	Campaign.new_campaign()
	main = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	add_child(main)
	await physics_frames(10)


func after_each() -> void:
	get_tree().paused = false
	main.queue_free()
	await frames(2)


func _walk_through_ring(player: Player) -> void:
	player.global_position = Vector3(0, 0.4, 2.6)
	player.velocity = Vector3.ZERO
	player.move_override = Vector2(0, -1)
	for i in 240:
		await get_tree().physics_frame
		if player.global_position.z < -2.4:
			break
	player.move_override = Vector2.ZERO
	await get_tree().create_timer(1.3, false, true).timeout


func test_starts_in_academy_with_only_academy_active() -> void:
	var d: DimensionManager = main.dims
	assert_eq(d.current, &"academy")
	assert_eq((d.roots[&"veil"] as Node).process_mode, Node.PROCESS_MODE_DISABLED)
	assert_eq(d.camera.cull_mask & DimensionManager.LAYER[&"veil"], 0, "veil not drawn by main camera")
	assert_eq(GameState.objective_key, "OBJ_FIND_RING")
	# the Veil's chasm is not solid in the Academy: standing over it is safe
	var p: Player = main.player
	p.global_position = Vector3(0, 0.2, 11)
	await physics_frames(20)
	assert_true(p.is_on_floor(), "academy floor over the veil chasm")


func test_dormant_ring_cannot_be_traversed() -> void:
	var p: Player = main.player
	await _walk_through_ring(p)
	assert_eq(main.dims.current, &"academy", "dormant ring is just a ring")
	assert_true(p.global_position.z < -2.0, "walked through the opening (z=%.2f)" % p.global_position.z)


func test_full_slice_loop() -> void:
	var p: Player = main.player
	var d: DimensionManager = main.dims
	# 1. awaken via the interaction system, as the player would
	p.global_position = Vector3(0, 0.4, 2.4)
	p.facing = Vector3.FORWARD
	await physics_frames(8)
	assert_true(p.interaction.current != null, "ring prompt is offered")
	assert_true(p.interaction.interact(), "interact works")
	assert_eq(GameState.objective_key, "OBJ_ENTER_PORTAL")
	await get_tree().create_timer(1.8, false, true).timeout
	assert_true((d.portals[&"academy"] as Portal).is_open(), "ring opened")
	# 2. through the portal
	await _walk_through_ring(p)
	assert_eq(d.current, &"veil", "now in the Veil")
	assert_eq(GameState.dimension, &"veil")
	assert_eq((d.roots[&"academy"] as Node).process_mode, Node.PROCESS_MODE_DISABLED)
	assert_true(d.camera.cull_mask & DimensionManager.LAYER[&"veil"] != 0)
	assert_eq(GameState.objective_key, "OBJ_FIND_SHARDS")
	# 3. the chasm is real here
	p.global_position = Vector3(0, 0.2, 11)
	await physics_frames(30)
	assert_true(p.global_position.y < -1.0, "falls into the chasm")
	await physics_frames(90)
	assert_true(p.global_position.y > -1.0, "respawned on safe ground")
	# 4. collect the shards
	var shards := main.find_children("*", "EchoShard", true, false)
	assert_eq(shards.size(), 3, "three shards")
	for s in shards:
		p.global_position = (s as Node3D).global_position - Vector3(0, 0.6, 0)
		await physics_frames(6)
	assert_eq(GameState.shards.size(), 3, "collected all")
	assert_eq(GameState.objective_key, "OBJ_RETURN")
	# 5. home
	await _walk_through_ring(p)
	assert_eq(d.current, &"academy", "back in the Academy")
	assert_eq(GameState.objective_key, "OBJ_DONE")


func test_veil_hollows_and_being_downed() -> void:
	var p: Player = main.player
	var d: DimensionManager = main.dims
	var hollows := get_tree().get_nodes_in_group(&"hollow")
	assert_eq(hollows.size(), 4, "four Hollows in the Veil")
	assert_eq(PlayerCombat.candidates_for(get_tree(), &"player").size(), 0, "none targetable from the Academy")
	d.set_dimension(&"veil")
	await physics_frames(2)
	assert_eq(PlayerCombat.candidates_for(get_tree(), &"player").size(), 4, "targetable in the Veil")
	# walk into the arcade guards and stand still: they must come and fight
	var h0 := hollows[0] as Hollow
	p.global_position = h0.home + Vector3(4.0, 0.1, 0.0)
	await physics_frames(240)
	assert_true(p.stats.health < PlayerStats.MAX_HEALTH, "the Hollows attack")
	# hurt one, then get downed: everyone resets, the player respawns
	h0.take_hit(Hit.make(20.0, Hit.Kind.LIGHT, p))
	p.stats.health = 1.0
	var hit := Hit.make(50.0, Hit.Kind.LIGHT, h0)
	p.combat._mercy = 0.0
	p._dodge_time = 0.0
	assert_true(p.take_hit(hit), "final blow lands")
	assert_true(p.stats.is_down())
	assert_false(p.input_enabled, "no control while down")
	await get_tree().create_timer(2.6, false, true).timeout
	assert_true(p.input_enabled, "back in control")
	assert_near(p.stats.health, PlayerStats.MAX_HEALTH, 0.01, "healed")
	assert_true(p.global_position.distance_to(main.VEIL_RESPAWN) < 1.0, "at the Veil respawn point")
	assert_near(h0.health, Hollow.MAX_HEALTH, 0.01, "Hollows reset")
	assert_true(h0.global_position.distance_to(h0.home) < 0.5, "back at their post")
