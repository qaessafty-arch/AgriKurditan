extends TestCase

var _saved_path := ""


func before_each() -> void:
	_saved_path = Settings.path
	Settings.path = "user://test_settings.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Settings.path))
	Settings.reset_to_defaults(false)


func after_each() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Settings.path))
	Settings.path = _saved_path
	Settings.reset_to_defaults(false)
	Settings.load_settings()
	Settings.apply()


func test_validation() -> void:
	assert_eq(Settings.validate("audio/music", 3.0), 1.0, "clamped")
	assert_eq(Settings.validate("audio/music", 1), 1.0, "int accepted")
	assert_eq(Settings.validate("audio/music", "loud"), null, "wrong type rejected")
	assert_eq(Settings.validate("controls/joystick_mode", "sideways"), null, "bad enum rejected")
	assert_false(Settings.set_value("controls/haptics", "yes", false))
	assert_eq(Settings.get_value("controls/haptics"), true, "unchanged after rejection")


func test_roundtrip() -> void:
	Settings.set_value("audio/music", 0.25)
	Settings.set_value("controls/joystick_mode", "fixed")
	Settings.set_layout_offset("action", Vector2(-40, 12))
	Settings.reset_to_defaults(false)
	assert_eq(Settings.get_value("audio/music"), 0.8)
	Settings.load_settings()
	assert_near(Settings.get_value("audio/music"), 0.25, 0.001)
	assert_eq(Settings.get_value("controls/joystick_mode"), "fixed")
	assert_eq(Settings.get_layout_offset("action"), Vector2(-40, 12))


func test_corrupt_file_keeps_defaults() -> void:
	var f := FileAccess.open(Settings.path, FileAccess.WRITE)
	f.store_string("[audio]\nmusic=\"very loud\"\n[controls]\njoystick_mode=42\n%%%garbage")
	f.close()
	Settings.load_settings()
	assert_eq(Settings.get_value("audio/music"), 0.8)
	assert_eq(Settings.get_value("controls/joystick_mode"), "floating")


func test_deadzone_applies_to_input_map() -> void:
	Settings.set_value("controls/joystick_deadzone", 0.3, false)
	assert_near(InputMap.action_get_deadzone(InputActions.MOVE_LEFT), 0.3, 0.001)
