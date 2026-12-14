extends TestCase
## Save, load and resume. Uses a scratch file so a real save is never touched.

const SCRATCH := "user://test_afterbell_save.json"
var _saved_path: String


func before_each() -> void:
	_saved_path = GameState.save_path
	GameState.save_path = SCRATCH
	GameState.autosave_enabled = false
	GameState.resume_requested = false
	GameState.delete_save()


func after_each() -> void:
	GameState.delete_save()
	GameState.save_path = _saved_path
	GameState.autosave_enabled = false
	GameState.new_game()


func test_round_trip_keeps_progress() -> void:
	GameState.new_game()
	GameState.collect_shard(&"shard_0")
	GameState.collect_shard(&"shard_2")
	GameState.portal_awakened = true
	GameState.objective_key = "OBJ_FIND_SHARDS"
	assert_true(GameState.save_to_disk(), "save written")
	GameState.new_game()
	assert_true(GameState.load_from_disk(), "save loads")
	assert_eq(GameState.shards.size(), 2, "two shards restored")
	assert_true(GameState.shards.has(&"shard_2"), "shard_2 restored")
	assert_true(GameState.portal_awakened, "portal restored")
	assert_eq(GameState.objective_key, "OBJ_FIND_SHARDS", "objective restored")


func test_loaded_game_resumes_in_courtyard() -> void:
	GameState.new_game()
	GameState.dimension = &"veil"
	GameState.save_to_disk()
	GameState.new_game()
	GameState.load_from_disk()
	assert_eq(GameState.dimension, &"academy", "resume always starts in the courtyard")


func test_corrupt_save_is_rejected_and_state_unchanged() -> void:
	var f := FileAccess.open(SCRATCH, FileAccess.WRITE)
	f.store_string("{not json")
	f = null
	GameState.new_game()
	GameState.collect_shard(&"shard_1")
	assert_false(GameState.load_from_disk(), "corrupt file rejected")
	assert_eq(GameState.shards.size(), 1, "state untouched after failed load")


func test_invalid_fields_are_rejected() -> void:
	var bad := [
		{"version": 1, "shards": ["shard_9"], "portal_awakened": false, "objective": "OBJ_FIND_RING"},
		{"version": 1, "shards": ["shard_0", "shard_0"], "portal_awakened": false, "objective": "OBJ_FIND_RING"},
		{"version": 1, "shards": [], "portal_awakened": "yes", "objective": "OBJ_FIND_RING"},
		{"version": 1, "shards": [], "portal_awakened": false, "objective": "OBJ_HACKED"},
		{"version": 2, "shards": [], "portal_awakened": false, "objective": "OBJ_FIND_RING"},
		{"version": 1, "shards": [], "portal_awakened": false},
	]
	for d in bad:
		assert_true(GameState.parse_save(d).is_empty(), "rejected: %s" % str(d))
	var good := {"version": 1, "shards": ["shard_1"], "portal_awakened": true, "objective": "OBJ_RETURN"}
	assert_false(GameState.parse_save(good).is_empty(), "valid save accepted")


func test_unknown_shard_is_not_collectable() -> void:
	GameState.new_game()
	assert_false(GameState.collect_shard(&"shard_9"), "not a real shard")
	assert_true(GameState.collect_shard(&"shard_0"), "real shard collected")
	assert_false(GameState.collect_shard(&"shard_0"), "no double collection")


func test_autosave_writes_on_objective_change() -> void:
	GameState.new_game()
	GameState.autosave_enabled = true
	GameState.objective_key = "OBJ_ENTER_PORTAL"
	assert_true(GameState.has_save(), "objective change saved")
	GameState.autosave_enabled = false


func test_start_session_without_resume_starts_fresh() -> void:
	GameState.new_game()
	GameState.collect_shard(&"shard_0")
	GameState.save_to_disk()
	var resumed := GameState.start_session(false)
	assert_false(resumed, "not resumed when not asked")
	assert_eq(GameState.shards.size(), 0, "fresh game clears shards")
	assert_true(GameState.autosave_enabled, "autosave on after start")
	GameState.autosave_enabled = false


func test_delete_save_removes_file() -> void:
	GameState.new_game()
	GameState.save_to_disk()
	GameState.delete_save()
	assert_false(GameState.has_save(), "file gone")


func test_resumed_session_restores_world() -> void:
	GameState.new_game()
	GameState.collect_shard(&"shard_0")
	GameState.portal_awakened = true
	GameState.objective_key = "OBJ_FIND_SHARDS"
	GameState.save_to_disk()
	GameState.resume_requested = true
	var scene: Node = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	add_child(scene)
	assert_false(GameState.resume_requested, "request consumed by the main scene")
	assert_eq(GameState.shards.size(), 1, "one shard restored")
	var left: Array[StringName] = []
	for n in scene.find_children("*", "EchoShard", true, false):
		left.append(n.shard_id)
	assert_false(left.has(&"shard_0"), "collected shard is not respawned")
	assert_eq(left.size(), 2, "the other two shards are still there")
	var portal := scene.find_child("Portal", true, false) as Portal
	assert_true(portal != null and portal.state != Portal.State.DORMANT, "resumed portal is already open")
	scene.queue_free()
	await frames(2)
