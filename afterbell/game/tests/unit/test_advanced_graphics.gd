extends TestCase
## Windows' advanced graphics mode: who gets it, how the choice is kept, and
## that phones and the standard mode are left exactly as they were.

const FILE := "user://test_graphics_mode.cfg"


func test_only_windows_gets_the_advanced_renderer() -> void:
	var key := "rendering/renderer/rendering_method"
	assert_eq(ProjectSettings.get_setting_with_override_and_custom_features(key, PackedStringArray(["windows", "pc"])), "forward_plus")
	assert_eq(ProjectSettings.get_setting_with_override_and_custom_features(key, PackedStringArray(["android", "mobile"])), "mobile")


func test_the_choice_is_a_file_the_engine_reads_and_only_for_standard() -> void:
	AdvancedGraphics.remember("standard", FILE)
	var cfg := ConfigFile.new()
	assert_eq(cfg.load(FILE), OK, "written")
	assert_eq(cfg.get_value("rendering", "renderer/rendering_method.windows"), "mobile")
	AdvancedGraphics.remember("advanced", FILE)
	assert_false(FileAccess.file_exists(FILE), "taken back")
	AdvancedGraphics.remember("advanced", FILE)   # nothing to take back: no error
	assert_eq(ProjectSettings.get_setting("application/config/project_settings_override.windows"), AdvancedGraphics.CHOICE_FILE,
			"the engine is told where to look")


func test_a_very_weak_pc_starts_in_the_standard_mode() -> void:
	assert_eq(DeviceProfile.PRESETS.pc_low["graphics/mode"], "standard")
	assert_eq(Settings.validate("graphics/mode", "../../x"), null, "nothing but the two modes")


func test_richer_presets_add_more_and_low_adds_nothing() -> void:
	var low := AdvancedGraphics.plan("low")
	assert_false(low.contact_shade or low.bounce)
	assert_true(AdvancedGraphics.plan("medium").contact_shade)
	assert_true(AdvancedGraphics.plan("ultra").bounce)
	assert_true(int(AdvancedGraphics.plan("high").shadow_size) > int(low.shadow_size))
	assert_true(int(AdvancedGraphics.plan("high").shadow_soft) > int(AdvancedGraphics.plan("medium").shadow_soft), "softer shadow edges")


func test_the_standard_mode_is_untouched() -> void:
	var env := Environment.new()
	AdvancedGraphics.dress(env, "ultra")   # tests do not run on Forward+
	assert_false(env.ssao_enabled or env.ssil_enabled)
