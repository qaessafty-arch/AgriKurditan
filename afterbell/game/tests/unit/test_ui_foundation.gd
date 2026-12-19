extends TestCase
## Theme registry, title-screen contents, accessibility settings and the
## reusable components.


func before_each() -> void:
	Settings.reset_to_defaults(false)


func after_each() -> void:
	Settings.reset_to_defaults(false)


func test_registry_has_every_world() -> void:
	assert_eq(ThemeRegistry.dimension_ids().size(), 13, "academy, echo realm, ten mythologies, first gate")
	for n in range(2, ChapterData.COUNT + 1):
		assert_true(ThemeRegistry.is_built(ChapterData.dimension_of(n)), "chapter %d world is in the registry" % n)
		assert_true(DimensionStyles.has(ChapterData.dimension_of(n)), "chapter %d world has a style" % n)


func test_every_dimension_documents_its_identity() -> void:
	var keys := ["name", "status", "direction", "identity", "primary", "secondary", "accent", "background", "materials", "lighting", "vfx"]
	for id in ThemeRegistry.dimension_ids():
		var d := ThemeRegistry.dimension(id)
		for k in keys:
			assert_true(d.has(k), "%s is missing %s" % [id, k])
		assert_true(d.status in [ThemeRegistry.STATUS_BUILT, ThemeRegistry.STATUS_PLANNED], "%s has bad status" % id)


func test_every_dimension_is_built() -> void:
	for id in ThemeRegistry.dimension_ids():
		assert_true(ThemeRegistry.is_built(id), "%s built flag" % id)


func test_global_identity_is_complete() -> void:
	var g := ThemeRegistry.global_theme()
	for k in ["name", "identity", "primary", "secondary", "accent", "background", "typography", "icon_style", "ui_rules", "animation"]:
		assert_true(g.has(k), "global theme missing %s" % k)


func test_accent_falls_back_to_global_for_unknown_id() -> void:
	assert_eq(ThemeRegistry.accent(&"nowhere"), Color(ThemeRegistry.GLOBAL.accent), "fallback accent")


func test_title_hides_unbuilt_sections() -> void:
	var items := TitleScreen.menu_items(false)
	assert_eq(items, ["new", "rojan", "coop", "settings", "credits"], "no save: no Continue")
	for banned in ["chapters", "dimensions", "character", "weapons", "skills", "collection"]:
		assert_false(items.has(banned), "%s must not appear before it is built" % banned)


func test_chapters_appear_once_unlocked() -> void:
	assert_true(TitleScreen.menu_items(true, true).has("chapters"), "chapter select after chapter 1")
	assert_false(TitleScreen.menu_items(true, false).has("chapters"), "hidden before")


func test_continue_is_first_when_a_save_exists() -> void:
	var items := TitleScreen.menu_items(true)
	assert_eq(items[0], "continue", "Continue leads when there is a save")
	assert_eq(items.size(), 6, "continue, new, rojan, coop, settings, credits")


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


func test_settings_sections_cover_every_row() -> void:
	var count := 0
	var names: Array[String] = []
	for sec: Array in SettingsPanel.sections():
		names.append(sec[0])
		assert_false((sec[1] as Array).is_empty(), "%s has rows" % sec[0])
		count += (sec[1] as Array).size()
	var expected := 0
	for row: Array in SettingsPanel.ROWS:
		if row.size() > 1:
			expected += 1
	assert_eq(count, expected, "every setting is on a tab")
	assert_true(names.has("Accessibility"), "accessibility tab exists")


func test_slider_readouts() -> void:
	assert_eq(SettingsPanel.format_value("audio/master", 0.8), "80%", "fraction as percent")
	assert_eq(SettingsPanel.format_value("ui/text_scale", 1.25), "1.25×", "range as multiplier")


func test_settings_tab_is_remembered() -> void:
	SettingsPanel.last_tab = 0
	var p := SettingsPanel.new()
	add_child(p)
	p._select_tab(3)
	p.queue_free()
	await frames(1)
	var q := SettingsPanel.new()
	add_child(q)
	assert_eq(q.current_tab(), 3, "reopening returns to the last tab")
	q.queue_free()
	SettingsPanel.last_tab = 0


func test_selecting_a_tab_highlights_it() -> void:
	SettingsPanel.last_tab = 0
	var p := SettingsPanel.new()
	add_child(p)
	p._select_tab(4)
	assert_true(p._tabs[4].button_pressed, "selected tab is highlighted")
	assert_false(p._tabs[0].button_pressed, "previous tab is not")
	p.queue_free()
	SettingsPanel.last_tab = 0


func test_camera_pulls_back_in_combat() -> void:
	var rig := CameraRig.new()
	add_child(rig)
	var t := Node3D.new()
	add_child(t)
	rig.set_target(t)
	assert_false(rig.enemies_near(), "no enemies: explore framing")
	rig.lock_target = t
	assert_true(rig.enemies_near(), "lock-on counts as combat")
	for i in 120:
		rig._process(1.0 / 30.0)
	assert_true(rig.combat > 0.99, "combat weight blends in")
	assert_true(rig._distance > float(rig._frame["distance"]) * 1.15, "camera eased back")
	assert_true(rig._fov > float(rig._frame["fov"]) + 4.0, "view widened")
	rig.queue_free()
	t.queue_free()


## Phase 1: a 120 fps cap for PC and fast phones; a language setting that
## only accepts languages the game ships, and falls back to English.
func test_frame_cap_and_language_settings() -> void:
	assert_eq(Settings.validate("graphics/fps_cap", 120), 120, "120 fps is a choice")
	assert_eq(Settings.validate("graphics/fps_cap", 45), null, "an unknown cap is refused")
	assert_eq(Settings.get_value("ui/language"), "auto", "follows the device by default")
	assert_eq(Settings.validate("ui/language", "en"), "en")
	assert_eq(Settings.validate("ui/language", "xx"), null, "a language the game does not ship is refused")
	assert_eq(ProjectSettings.get_setting("internationalization/locale/fallback"), "en")
	Settings.set_value("ui/language", "en", false)
	Settings.apply()
	assert_eq(TranslationServer.get_locale(), "en")
