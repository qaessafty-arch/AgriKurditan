extends TestCase
## Theme registry, title-screen contents, accessibility settings and the
## reusable components.


func before_each() -> void:
	Settings.reset_to_defaults(false)


func after_each() -> void:
	Settings.reset_to_defaults(false)


func test_registry_has_all_twelve_dimensions() -> void:
	assert_eq(ThemeRegistry.dimension_ids().size(), 12, "the directive lists twelve dimensions")


func test_every_dimension_documents_its_identity() -> void:
	var keys := ["name", "status", "direction", "identity", "primary", "secondary", "accent", "background", "materials", "lighting", "vfx"]
	for id in ThemeRegistry.dimension_ids():
		var d := ThemeRegistry.dimension(id)
		for k in keys:
			assert_true(d.has(k), "%s is missing %s" % [id, k])
		assert_true(d.status in [ThemeRegistry.STATUS_BUILT, ThemeRegistry.STATUS_PLANNED], "%s has bad status" % id)


func test_only_academy_is_built() -> void:
	for id in ThemeRegistry.dimension_ids():
		assert_eq(ThemeRegistry.is_built(id), id == &"academy", "%s built flag" % id)


func test_global_identity_is_complete() -> void:
	var g := ThemeRegistry.global_theme()
	for k in ["name", "identity", "primary", "secondary", "accent", "background", "typography", "icon_style", "ui_rules", "animation"]:
		assert_true(g.has(k), "global theme missing %s" % k)


func test_accent_falls_back_to_global_for_unknown_id() -> void:
	assert_eq(ThemeRegistry.accent(&"nowhere"), Color(ThemeRegistry.GLOBAL.accent), "fallback accent")


func test_title_hides_unbuilt_sections() -> void:
	var items := TitleScreen.menu_items(false)
	assert_eq(items, ["new", "settings", "credits"], "no save: no Continue")
	for banned in ["chapters", "dimensions", "multiplayer", "character", "weapons", "skills", "collection"]:
		assert_false(items.has(banned), "%s must not appear before it is built" % banned)


func test_continue_is_first_when_a_save_exists() -> void:
	var items := TitleScreen.menu_items(true)
	assert_eq(items[0], "continue", "Continue leads when there is a save")
	assert_eq(items.size(), 4, "continue, new, settings, credits")


func test_reduced_motion_is_a_boolean() -> void:
	assert_eq(Settings.validate("ui/reduced_motion", true), true, "true accepted")
	assert_eq(Settings.validate("ui/reduced_motion", "yes"), null, "string rejected")


func test_accessibility_numbers_are_clamped() -> void:
	assert_eq(Settings.validate("gameplay/camera_shake", 2.0), 1.0, "shake clamps to 1")
	assert_eq(Settings.validate("gameplay/camera_shake", -1.0), 0.0, "shake clamps to 0")
	assert_eq(Settings.validate("gameplay/aim_assist", 0.5), 0.5, "aim assist keeps valid value")
	assert_eq(Settings.validate("gameplay/aim_assist", "x"), null, "aim assist rejects a string")


func test_reduced_motion_disables_camera_shake() -> void:
	var rig := CameraRig.new()
	add_child(rig)
	Settings.set_value("ui/reduced_motion", true, false)
	rig.add_shake(1.0)
	assert_eq(rig._trauma, 0.0, "no shake under reduced motion")
	Settings.set_value("ui/reduced_motion", false, false)
	Settings.set_value("gameplay/camera_shake", 0.5, false)
	rig.add_shake(1.0)
	assert_near(rig._trauma, 0.5, 0.001, "shake strength scales the hit")
	rig.queue_free()


func test_high_contrast_makes_panels_opaque() -> void:
	Settings.set_value("ui/high_contrast", false, false)
	var normal := UITheme.panel_box(Color(0.1, 0.1, 0.1, 0.5))
	Settings.set_value("ui/high_contrast", true, false)
	var hc := UITheme.panel_box(Color(0.1, 0.1, 0.1, 0.5))
	assert_true(hc.bg_color.a >= 0.97, "high-contrast panels are nearly opaque")
	assert_true(hc.border_width_left > normal.border_width_left, "high-contrast border is thicker")


func test_primary_button_uses_gold_text() -> void:
	var b := UIButton.new("Go", UIButton.Variant.PRIMARY)
	assert_eq(b.get_theme_color("font_color"), UITheme.MUSTARD, "primary text colour")
	b.free()


func test_confirm_dialog_reports_its_answer() -> void:
	var d := ConfirmDialog.new()
	d.setup("Q", "Sure?", "Yes", "No", true)
	add_child(d)
	var answers: Array[String] = []
	d.confirmed.connect(func() -> void: answers.append("yes"))
	d.cancelled.connect(func() -> void: answers.append("no"))
	d.cancel()
	d.confirm()
	assert_eq(answers, ["no", "yes"], "signals fire in order")
	d.queue_free()
