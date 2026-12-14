class_name ResultsPanel
extends CanvasLayer
## "Chapter complete": time, defeated, shards and the rewards earned, then
## Continue (next chapter or the ending) or Main menu.

signal next_requested
signal menu_requested


func setup(n: int, stats: Dictionary, rewards: Dictionary) -> ResultsPanel:
	layer = 28
	process_mode = Node.PROCESS_MODE_ALWAYS
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.theme = UITheme.build(Settings.get_value("ui/text_scale"))
	add_child(root)
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.03, 0.05, 0.7)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(center)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UITheme.panel_box(Color(0.08, 0.075, 0.11, 0.97), 20))
	center.add_child(panel)
	var v := VBoxContainer.new()
	v.custom_minimum_size = Vector2(minf(560, (Engine.get_main_loop() as SceneTree).root.get_visible_rect().size.x - 40), 0)
	v.add_theme_constant_override("separation", 12)
	panel.add_child(v)
	var data := ChapterData.get_chapter(n)
	v.add_child(UITheme.label("CHAPTER %d COMPLETE" % n, UITheme.FONT_SMALL, ThemeRegistry.accent(ChapterData.dimension_of(n))))
	v.add_child(UITheme.label(data.title, UITheme.FONT_TITLE, UITheme.CREAM))
	var secs := int(stats.get("time", 0.0))
	v.add_child(UITheme.label("Time %d:%02d   ·   Defeated %d   ·   Echo shards %d/3" % [secs / 60, secs % 60, int(stats.get("kills", 0)), int(stats.get("shards", 0))], UITheme.FONT_SMALL, UITheme.MUTED))
	v.add_child(UITheme.label("Level %d   ·   +%d XP" % [Campaign.level, int(stats.get("xp", 0))], UITheme.FONT_BODY, UITheme.MUSTARD))
	if rewards.get("first", false):
		if rewards.get("power", "") != "":
			var p := Arsenal.power(rewards.power)
			v.add_child(UITheme.label("New power: %s" % p.name, UITheme.FONT_BODY, Arsenal.power_color(rewards.power).lightened(0.3)))
		if rewards.get("weapon", "") != "":
			var w := Arsenal.weapon(rewards.weapon)
			v.add_child(UITheme.label("New blade: %s" % w.name, UITheme.FONT_BODY, Arsenal.weapon_color(rewards.weapon).lightened(0.2)))
		v.add_child(UITheme.label("+1 skill point. Spend it in Loadout (pause menu).", UITheme.FONT_SMALL, UITheme.CYAN))
	var next := UIButton.new("Continue" if n < ChapterData.COUNT else "Epilogue", UIButton.Variant.PRIMARY)
	next.pressed.connect(func() -> void: next_requested.emit())
	v.add_child(next)
	var menu := UIButton.new("Main menu")
	menu.pressed.connect(func() -> void: menu_requested.emit())
	v.add_child(menu)
	next.grab_focus.call_deferred()
	return self
