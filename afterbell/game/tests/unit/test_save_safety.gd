extends TestCase
## Release hardening: saves are written atomically, a damaged save falls
## back to the previous good one, and deleting a game removes the backup.


func before_each() -> void:
	Campaign.delete_save()
	Campaign.new_campaign()


func after_each() -> void:
	Campaign.delete_save()
	Campaign.new_campaign()


func test_save_keeps_a_backup_and_no_temp_file() -> void:
	Campaign.xp = 10
	assert_true(Campaign.save_to_disk())
	assert_false(FileAccess.file_exists(Campaign.save_path + ".bak"), "first save has nothing to back up")
	Campaign.xp = 20
	assert_true(Campaign.save_to_disk())
	assert_true(FileAccess.file_exists(Campaign.save_path + ".bak"), "previous save kept")
	assert_false(FileAccess.file_exists(Campaign.save_path + ".tmp"), "no temp file left behind")
	var bak: Variant = JSON.parse_string(FileAccess.get_file_as_string(Campaign.save_path + ".bak"))
	assert_eq(int(bak.xp), 10, "backup is the previous save")


func test_damaged_save_restores_the_backup() -> void:
	Campaign.unlocked_chapter = 4
	Campaign.save_to_disk()
	Campaign.unlocked_chapter = 5
	Campaign.save_to_disk()
	# Simulate a write cut off half way (an old build, or a full disk).
	var f := FileAccess.open(Campaign.save_path, FileAccess.WRITE)
	f.store_string("{\"chapter\": 3, \"unlo")
	f.close()
	Campaign.new_campaign()
	assert_true(Campaign.load_from_disk(), "load falls back to the backup")
	assert_eq(Campaign.unlocked_chapter, 4, "progress from the previous save")


func test_delete_removes_backup_too() -> void:
	Campaign.save_to_disk()
	Campaign.save_to_disk()
	Campaign.delete_save()
	assert_false(FileAccess.file_exists(Campaign.save_path), "save gone")
	assert_false(FileAccess.file_exists(Campaign.save_path + ".bak"), "backup gone")
	assert_false(Campaign.load_from_disk(), "nothing to load")


## The academy-slice save (GameState) is written the same safe way.
func test_slice_save_is_atomic_and_falls_back_to_its_backup() -> void:
	GameState.delete_save()
	GameState.new_game()
	GameState.collect_shard(&"shard_0")
	assert_true(GameState.save_to_disk())
	GameState.collect_shard(&"shard_1")
	assert_true(GameState.save_to_disk())
	assert_true(FileAccess.file_exists(GameState.save_path + ".bak"), "previous slice save kept")
	assert_false(FileAccess.file_exists(GameState.save_path + ".tmp"), "no temp file left behind")
	var f := FileAccess.open(GameState.save_path, FileAccess.WRITE)
	f.store_string("{\"version\": 1, \"sha")
	f.close()
	GameState.new_game()
	assert_true(GameState.load_from_disk(), "load falls back to the backup")
	assert_eq(GameState.shards.size(), 1, "with the previous save's shard")
	GameState.delete_save()
	assert_false(GameState.has_save(), "deleting removes the backup too")
	assert_false(FileAccess.file_exists(GameState.save_path + ".bak"))
