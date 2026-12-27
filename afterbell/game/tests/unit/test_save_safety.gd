extends TestCase
## Saves are written atomically, a damaged save falls back to the previous
## good one, and removing a save removes its backup (SafeFile, which every
## save of the game goes through).

const PATH := "user://test_safe_file.json"


func before_each() -> void:
	SafeFile.remove(PATH)


func after_each() -> void:
	SafeFile.remove(PATH)


func _parse(v: Variant) -> Dictionary:
	return v if v is Dictionary and (v as Dictionary).has("n") else {}


func test_save_keeps_a_backup_and_no_temp_file() -> void:
	assert_true(SafeFile.write_json(PATH, {"n": 10}))
	assert_false(FileAccess.file_exists(PATH + ".bak"), "first save has nothing to back up")
	assert_true(SafeFile.write_json(PATH, {"n": 20}))
	assert_true(FileAccess.file_exists(PATH + ".bak"), "previous save kept")
	assert_false(FileAccess.file_exists(PATH + ".tmp"), "no temp file left behind")
	var bak: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH + ".bak"))
	assert_eq(int(bak.n), 10, "backup is the previous save")


func test_damaged_save_restores_the_backup() -> void:
	SafeFile.write_json(PATH, {"n": 4})
	SafeFile.write_json(PATH, {"n": 5})
	# a write cut off half way (an old build, or a full disk)
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	f.store_string("{\"n\": 3, \"unlo")
	f.close()
	assert_eq(int(SafeFile.read_json(PATH, _parse).get("n", 0)), 4, "progress from the previous save")


func test_delete_removes_backup_too() -> void:
	SafeFile.write_json(PATH, {"n": 1})
	SafeFile.write_json(PATH, {"n": 2})
	assert_true(SafeFile.exists(PATH))
	SafeFile.remove(PATH)
	assert_false(SafeFile.exists(PATH), "save and backup gone")
	assert_true(SafeFile.read_json(PATH, _parse).is_empty(), "nothing to load")


## The game got a new name (F99); what players saved under the old one stays.
func test_a_new_name_keeps_the_old_save_folder() -> void:
	assert_eq(ProjectSettings.get_setting("application/config/name"), "Afsanay Chiakan")
	assert_true(OS.get_user_data_dir().ends_with("/app_userdata/null-mythology"), OS.get_user_data_dir())
