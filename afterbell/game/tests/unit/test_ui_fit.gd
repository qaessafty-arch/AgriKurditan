extends TestCase
## Stage 6 acceptance: every menu screen keeps its controls on screen at the
## smallest and largest supported text sizes (0.85 and 1.3), in a landscape
## phone (1280x720) and a portrait phone (720x1280). Inside a scroll area a
## control may run past the bottom (it scrolls) but never past the sides.

const SCALES := [0.85, 1.3]
const SIZES := [Vector2i(1280, 720), Vector2i(720, 1280)]

var _old_scale := 1.0
var _vp: SubViewport


func before_each() -> void:
	Campaign.new_campaign()
	Campaign.titans.assign(["stone"])
	Campaign.quests.start("q_talos_gate")
	Campaign.quests.start("q_lost_flock")
	for id: String in ["grunt", "brute", "talos"]:
		Campaign.record_kill(id)
	_old_scale = Settings.get_value("ui/text_scale")


func after_each() -> void:
	Settings.set_value("ui/text_scale", _old_scale, false)
	Screen.force("")
	Campaign.new_campaign()
	if _vp:
		_vp.queue_free()
		_vp = null


func _host(sz: Vector2i, scale: float) -> Control:
	Settings.set_value("ui/text_scale", scale, false)
	Screen.force("portrait" if sz.y > sz.x else "landscape")
	_vp = SubViewport.new()
	_vp.size = sz
	_vp.disable_3d = true
	add_child(_vp)
	var root := Control.new()
	root.size = Vector2(sz)
	root.theme = UITheme.build(scale)
	_vp.add_child(root)
	return root


func _panel_in(root: Control, panel: Control) -> void:
	root.add_child(panel)
	panel.position = Vector2(16, 16)
	panel.size = root.size - Vector2(32, 32)


## Every visible control lies inside the viewport; inside a ScrollContainer,
## inside the scroll area's left and right edges. Returns the offenders.
func _overflow(node: Node, bounds: Rect2, out: Array) -> void:
	for c in node.get_children():
		if not c is Control:
			_overflow(c, bounds, out)
			continue
		var ctl := c as Control
		if not ctl.is_visible_in_tree():
			continue
		var r := ctl.get_global_rect()
		var inner := bounds
		if ctl is ScrollContainer:
			# Children may run past the scroll area along the axes it
			# scrolls, and must stay inside it along the others.
			var sc := ctl as ScrollContainer
			var hx := sc.horizontal_scroll_mode != ScrollContainer.SCROLL_MODE_DISABLED
			var vy := sc.vertical_scroll_mode != ScrollContainer.SCROLL_MODE_DISABLED
			inner = Rect2(-1e6 if hx else r.position.x, -1e6 if vy else r.position.y,
				2e6 if hx else r.size.x, 2e6 if vy else r.size.y)
		if r.size.x > 0.0 and r.size.y > 0.0:
			if r.position.x < bounds.position.x - 1.0 or r.end.x > bounds.end.x + 1.0 \
					or r.position.y < bounds.position.y - 1.0 or r.end.y > bounds.end.y + 1.0:
				var what: String = ctl.get_class()
				if ctl is Label or ctl is Button:
					what += " '%s'" % ctl.get("text")
				out.append("%s %s" % [what, r])
		_overflow(ctl, inner, out)


func _check(label: String, root: Control) -> void:
	await frames(3)
	var bad: Array = []
	_overflow(root, Rect2(Vector2.ZERO, root.size), bad)
	assert_true(bad.is_empty(), "%s: %d off screen, e.g. %s" % [label, bad.size(), bad.slice(0, 3)])


func test_loadout_every_tab_fits() -> void:
	for sz: Vector2i in SIZES:
		for s: float in SCALES:
			var root := _host(sz, s)
			var lo := LoadoutPanel.new()
			lo.map_region = "greece"
			_panel_in(root, lo)
			await frames(2)
			for i in lo._tabs.get_tab_count():
				lo._tabs.current_tab = i
				await _check("loadout %s %s @%.2f" % [lo._tabs.get_child(i).name, sz, s], root)
			_vp.queue_free()
			_vp = null


func test_settings_every_section_fits() -> void:
	for sz: Vector2i in SIZES:
		for s: float in SCALES:
			var root := _host(sz, s)
			var sp := SettingsPanel.new()
			sp.allow_layout_edit = true
			_panel_in(root, sp)
			await frames(2)
			for i in SettingsPanel.sections().size():
				sp._select_tab(i)
				await _check("settings %s %s @%.2f" % [SettingsPanel.sections()[i][0], sz, s], root)
			_vp.queue_free()
			_vp = null


func test_bestiary_and_chapters_fit() -> void:
	for sz: Vector2i in SIZES:
		for s: float in SCALES:
			var root := _host(sz, s)
			var b := BestiaryPanel.new()
			_panel_in(root, b)
			await _check("bestiary %s @%.2f" % [sz, s], root)
			b.queue_free()
			var cs := ChapterSelect.new()
			_panel_in(root, cs)
			await _check("chapters %s @%.2f" % [sz, s], root)
			_vp.queue_free()
			_vp = null


func test_pause_menu_fits() -> void:
	for sz: Vector2i in SIZES:
		for s: float in SCALES:
			var root := _host(sz, s)
			var pm := PauseMenu.new()
			pm.show_loadout = true
			root.add_child(pm)
			# The menu is a CanvasLayer: its root fills the SubViewport.
			await _check("pause %s @%.2f" % [sz, s], root)
			_vp.queue_free()
			_vp = null


func test_icons_rasterise() -> void:
	for id: String in Icons.PATHS:
		var t := Icons.tex(id, 40)
		assert_true(t != null, "icon %s" % id)
		if t:
			assert_eq(t.get_width(), 40, "icon %s size" % id)
	assert_true(Icons.tex("nope") == null, "unknown icon is null")


func test_gamepad_focus_and_shoulder_tabs() -> void:
	var root := _host(Vector2i(1280, 720), 1.0)
	var pm := PauseMenu.new()
	pm.show_loadout = true
	root.add_child(pm)
	await frames(2)
	var f := _vp.gui_get_focus_owner()
	assert_true(f is Button and (f as Button).text == "Resume", "pause menu focuses Resume for the D-pad")
	pm.queue_free()
	var lo := LoadoutPanel.new()
	lo.map_region = "greece"
	_panel_in(root, lo)
	await frames(2)
	assert_true(_vp.gui_get_focus_owner() is Button, "loadout focuses a button")
	var start := lo._tabs.current_tab
	var ev := InputEventJoypadButton.new()
	ev.button_index = JOY_BUTTON_RIGHT_SHOULDER
	ev.pressed = true
	_vp.push_input(ev)
	await frames(1)
	assert_eq(lo._tabs.current_tab, start + 1, "RB moves one tab right")
	var lb := InputEventJoypadButton.new()
	lb.button_index = JOY_BUTTON_LEFT_SHOULDER
	lb.pressed = true
	_vp.push_input(lb)
	_vp.push_input(lb)
	await frames(1)
	assert_eq(lo._tabs.current_tab, lo._tabs.get_tab_count() - 1, "LB wraps to the last tab")


func test_hud_opacity_setting() -> void:
	var old: float = Settings.get_value("ui/hud_opacity")
	var b := TouchButton.new()
	add_child(b)
	Settings.set_value("ui/hud_opacity", 0.5, false)
	b.place(Vector2(100, 100), 50)
	assert_near(b.self_modulate.a, 0.5, 0.001, "buttons follow the opacity setting")
	b.set_editing(true)
	assert_near(b.self_modulate.a, 1.0, 0.001, "full opacity while moving buttons")
	b.queue_free()
	Settings.set_value("ui/hud_opacity", old, false)


func test_settings_takes_focus_when_shown() -> void:
	var root := _host(Vector2i(1280, 720), 1.0)
	var sp := SettingsPanel.new()
	sp.visible = false
	_panel_in(root, sp)
	await frames(2)
	assert_true(_vp.gui_get_focus_owner() == null, "hidden panel takes no focus")
	sp.visible = true
	await frames(2)
	var f := _vp.gui_get_focus_owner()
	assert_true(f != null and sp.is_ancestor_of(f), "shown panel focuses its tab")


## Look 4: the title's one panel holds the name, every entry it can have and
## the version, at the largest text, on a landscape and a tall phone.
func test_title_panel_holds_every_entry() -> void:
	Campaign.unlocked_chapter = 3
	Campaign.chapter = 3
	Settings.set_value("ui/text_scale", 1.3, false)
	for tall in [false, true]:
		Screen.force("portrait" if tall else "landscape")
		var t := (load(TitleScreen.SCENE_PATH) as PackedScene).instantiate() as TitleScreen
		add_child(t)
		await frames(2)
		assert_eq(t._menu.get_child_count(), TitleScreen.menu_items().size(), "every entry")
		var need := t._side.get_combined_minimum_size()
		assert_true(need.y <= (1280.0 if tall else 720.0), "tall enough: needs %d" % need.y)
		assert_true(need.x <= (720.0 if tall else 660.0), "wide enough: needs %d" % need.x)
		for b: UIButton in t._menu.get_children():
			assert_true(b.icon != null, "%s has its icon" % b.text)
		t.queue_free()
		await frames(2)
