extends TestCase
## Builds the real campus and checks the generated scene.


func test_builds_campus() -> void:
	var map := MapData.load_file("res://data/maps/campus.json")
	var builder := WorldBuilder.new(map)
	var root := Node2D.new()
	add_child(root)
	var entities := builder.build(root)
	assert_eq(builder.buildings.size(), 3, "buildings")
	assert_eq(builder.gates.size(), 1, "gates")
	assert_true(builder.interactables.size() >= 8, "benches + board + gate: %d" % builder.interactables.size())
	assert_true(entities.y_sort_enabled, "entities y-sorted")
	var ground := root.get_node("Ground")
	var path_layer := ground.get_node("Path") as TileMapLayer
	assert_true(path_layer.get_used_cells().size() > 100, "path tiles placed")
	var grass := ground.get_node("Grass") as TileMapLayer
	assert_eq(grass.get_used_cells().size(), map.width * map.height)
	var img := builder.minimap_image()
	assert_eq(img.get_size(), Vector2i(map.width, map.height))
	root.queue_free()


func test_world_scene_runs() -> void:
	var world: Node = load("res://scenes/world/world.tscn").instantiate()
	add_child(world)
	await physics_frames(10)
	var p: Player = world.player
	assert_true(p != null and p.is_inside_tree(), "player spawned")
	assert_eq(GameState.objective_key, "OBJ_READ_NOTICE")
	assert_true(GameClock.running, "clock runs in the world")
	world.open_pause()
	assert_true(get_tree().paused, "paused")
	world.close_pause()
	assert_false(get_tree().paused, "resumed")
	world.queue_free()
	await frames(2)
	assert_false(GameClock.running, "clock stops when leaving the world")


func test_tutorial_progression() -> void:
	var world: Node = load("res://scenes/world/world.tscn").instantiate()
	add_child(world)
	await physics_frames(3)
	var board: ReadInteractable
	for it in world.builder.interactables:
		if it is ReadInteractable:
			board = it
	board.interact(world.player)
	assert_eq(GameState.objective_key, "OBJ_FIND_GYM")
	world.hud.message_box.close()
	var gym: Building = world.builder.buildings.filter(func(b): return b.building_id == "gym")[0]
	world.player.global_position = gym.position + gym.doors["gym_entrance"] + Vector2(0, 40)
	await physics_frames(4)
	assert_eq(GameState.objective_key, "OBJ_SIT_BENCH")
	world.queue_free()
	await frames(2)
