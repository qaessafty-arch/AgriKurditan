class_name TitleScreen
extends Node
## The first screen: Continue (when a save exists), New Game, Chapters
## (once a chapter beyond the first is unlocked), Settings and Credits.
## Skills, powers and blades live in the in-game Loadout (pause menu).

const SCENE_PATH := "res://scenes/title/title.tscn"
const MAIN_SCENE := "res://scenes/main/main.tscn"
const CHAPTER_SCENE := "res://scenes/chapter/chapter.tscn"

## [section heading, body]
const CREDITS := [
	["Created by", "Q.brz / null-tech"],
	["Game","null-mythology is an original game. No characters, dialogue, maps or missions come from any other work."],
	["Story", "Twelve chapters from Wexmoor Academy through ten mythological worlds to the First Gate: Wren Halloway, Professor Odile Marsh, Teo, and the Curator who froze the old stories in 1807."],
	["Hero (CC BY 4.0)", "\"The Winged Huntress\" by Marcus Rain Skoog (mistrain), from an original concept by Colombe Fretel. From Sketchfab, licensed under Creative Commons Attribution 4.0; re-rigged to the humanoid skeleton, rifle and knife removed, the game's sword in hand."],
	["Characters and animation", "Quaternius: Universal Base Characters, Universal Animation Library, Modular Character Outfits. CC0 1.0."],
	["Environment", "Quaternius: Stylized Nature MegaKit. ambientCG: brick, stone, wood, plaster and ground materials. CC0 1.0."],
	["Wildlife", "Quaternius: Ultimate Animated Animals, Animal Pack Vol.2 (wolf, eagle, piranha). CC0 1.0."],
	["Mythic creatures (CC BY 4.0)", "\"Infernal Magma Hound\" and \"Minotaur Berserker\" by Yury Misiyuk (Tim0). \"Hell Hound\" by Mateus Schwaab (Mehrus), also the Rime Hound. \"Pegasus\" by Batuhan13. \"Prowler Dragon Variant Rig\" by DM-913 (SuperKapoo913). \"Orca (Killer-Whale)\" by planeta-elefante. From Sketchfab, licensed under Creative Commons Attribution 4.0; re-scaled, re-tinted, with auras and motion added."],
	["Set pieces (CC BY 4.0)", "\"Roman Greco Temple Aged\" by mdsz13. \"Doric Order Columns\" by Samuel Francis Johnson (Oneironauticus). \"Old Ruined Temple\" by Muhammet Gündel. \"Pack of old towers in ruins\" by JB3D. \"Cliff\", \"Rockcliff\" and \"Stone Entrance\" by DJMaesen. \"Free_cliff_rock\" by Kwinto. \"lighthouse\" by Lora. From Sketchfab, licensed under Creative Commons Attribution 4.0; scaled and set into the lands."],
	["Houses and deadwood", "The Aegean stone houses, fallen trunks and stumps are modelled for this project with Sculta, an open-source modelling engine (GPL-3.0-or-later)."],
	["Sound", "All sound effects are synthesised for this project."],
	["Engine", "Godot Engine, MIT licence."],
]

## Backdrop camera: a slow sway around the ring, never a full orbit, so the
## composition (menu left, ring right) always holds.
const CAM_TARGET := Vector3(0, 2.4, 0)
const CAM_RADIUS := 15.5
const CAM_HEIGHT := 3.2
const CAM_BASE_ANGLE := 0.42
const CAM_SWAY := 0.22
const CAM_SWAY_SPEED := 0.045

var _cam: Camera3D
var _time := 0.0
var _root: Control
var _column: VBoxContainer
var _wordmark: Label
var _menu: VBoxContainer
var _settings: SettingsPanel
var _credits: PanelContainer
var _coop: CoopPanel
var _confirm: ConfirmDialog
var _dim: ColorRect
var _version: Label


## Which entries the title screen shows. Pure, so tests can check it.
static func menu_items(has_save: bool, has_chapters := false) -> Array[String]:
	var items: Array[String] = []
	if has_save:
		items.append("continue")
	items.append("new")
	if has_chapters:
		items.append("chapters")
	items.append("rojan")      # the Rojan map, its own mode (docs/ROJAN.md)
	items.append("coop")
	items.append("settings")
	items.append("credits")
	return items


func _ready() -> void:
	# back at the title: any co-op session is over, the story save returns
	Net.leave("")
	_build_backdrop()
	var layer := CanvasLayer.new()
	layer.layer = 5
	add_child(layer)
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.theme = UITheme.build(Settings.get_value("ui/text_scale"))
	layer.add_child(_root)

	_root.add_child(_build_scrim())

	var column := VBoxContainer.new()
	column.set_anchors_preset(Control.PRESET_CENTER_LEFT)
	column.grow_horizontal = Control.GROW_DIRECTION_END
	column.grow_vertical = Control.GROW_DIRECTION_BOTH
	column.offset_left = 80
	column.add_theme_constant_override("separation", 14)
	_root.add_child(column)
	_column = column
	var overline := UITheme.label("CHAPTER ONE", UITheme.FONT_SMALL, ThemeRegistry.accent(&"academy"))
	overline.add_theme_font_override("font", _tracked_font(4))
	column.add_child(overline)
	var wordmark := UITheme.label("null-mythology", UITheme.FONT_TITLE * 2, UITheme.CREAM)
	wordmark.add_theme_font_override("font", _tracked_font(6))
	column.add_child(wordmark)
	_wordmark = wordmark
	var rule := ColorRect.new()
	rule.color = Color(UITheme.CREAM, 0.35)
	rule.custom_minimum_size = Vector2(64, 2)
	rule.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	column.add_child(rule)
	column.add_child(UITheme.label("The Courtyard", UITheme.FONT_BODY, UITheme.MUTED))
	column.add_child(_spacer(28))

	_menu = VBoxContainer.new()
	_menu.custom_minimum_size = Vector2(420, 0)
	_menu.add_theme_constant_override("separation", 12)
	column.add_child(_menu)
	_build_menu()

	_dim = ColorRect.new()
	_dim.color = Color(0.03, 0.02, 0.05, 0.7)
	_dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dim.visible = false
	_root.add_child(_dim)

	_settings = SettingsPanel.new()
	_settings.set_anchors_preset(Control.PRESET_FULL_RECT)
	_settings.offset_left = 60
	_settings.offset_right = -60
	_settings.offset_top = 30
	_settings.offset_bottom = -30
	_settings.visible = false
	_settings.closed.connect(_show_menu)
	_settings.allow_layout_edit = true   # opens a live HUD preview (P4)
	_settings.edit_layout_requested.connect(_open_hud_editor)
	_root.add_child(_settings)

	_version = UITheme.label("v%s  ·  12 chapters" % ProjectSettings.get_setting("application/config/version", "dev"),
		UITheme.FONT_SMALL, Color(UITheme.CREAM, 0.4))
	# bottom right, clear of the menu however many entries it has
	_version.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_version.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_version.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_version.offset_right = -28
	_version.offset_bottom = -20
	_root.add_child(_version)

	_credits = _build_credits()
	_root.add_child(_credits)

	_coop = CoopPanel.new()
	_coop.set_anchors_preset(Control.PRESET_FULL_RECT)
	_coop.offset_left = 60
	_coop.offset_right = -60
	_coop.offset_top = 30
	_coop.offset_bottom = -30
	_coop.visible = false
	_coop.closed.connect(_show_menu)
	_root.add_child(_coop)

	_confirm = ConfirmDialog.new()
	_confirm.setup("Start a new game?",
		"Your saved progress will be erased. This cannot be undone.",
		"Erase and start", "Keep my save", true)
	_confirm.set_anchors_preset(Control.PRESET_CENTER)
	_confirm.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_confirm.grow_vertical = Control.GROW_DIRECTION_BOTH
	_confirm.visible = false
	_confirm.confirmed.connect(_start_new)
	_confirm.cancelled.connect(_hide_confirm)
	_root.add_child(_confirm)

	_show_menu()
	_animate_in()
	_fit_panels()
	get_viewport().size_changed.connect(_fit_panels)


## Full-screen panels keep wide margins in landscape and tight ones in
## portrait, where every pixel of width counts.
func _fit_panels() -> void:
	var m := 20.0 if Screen.is_portrait() else 60.0
	if _wordmark:
		# the name is long: a little smaller on a narrow phone, so it fits
		_wordmark.add_theme_font_size_override("font_size", int(UITheme.FONT_TITLE * (1.7 if Screen.is_portrait() else 2.0)))
	for p: Control in [_settings, _credits]:
		p.offset_left = m
		p.offset_right = -m


## The real courtyard, lit as in the game, with the dormant ring in view.
## It uses the same builder as the game, so the title always matches it.
func _build_backdrop() -> void:
	var world := Node3D.new()
	world.name = "Backdrop"
	add_child(world)
	var b := AcademyBuilder.new(&"academy")
	b.build(world)
	var sun := DirectionalLight3D.new()
	world.add_child(sun)
	Atmosphere.configure_sun(sun, &"academy")
	var env := WorldEnvironment.new()
	env.environment = Atmosphere.environment(&"academy")
	world.add_child(env)
	var portal := Portal.new()
	world.add_child(portal)
	portal.setup(&"academy", b.mats, false)
	_cam = Camera3D.new()
	_cam.fov = 52.0
	world.add_child(_cam)
	_cam.current = true
	_place_camera()


func _place_camera() -> void:
	var a := CAM_BASE_ANGLE + sin(_time * CAM_SWAY_SPEED * TAU) * CAM_SWAY
	var pos := Vector3(sin(a) * CAM_RADIUS, CAM_HEIGHT, cos(a) * CAM_RADIUS)
	_cam.look_at_from_position(pos, CAM_TARGET)
	# Shift the frame so the ring sits right of centre, clear of the menu.
	_cam.h_offset = -3.2


func _process(delta: float) -> void:
	if _cam == null or Settings.reduced_motion():
		return
	_time += delta
	_place_camera()


## Dark on the left, where the text is, clear on the right.
func _build_scrim() -> TextureRect:
	var bg := Color(ThemeRegistry.global_theme().background)
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.38, 0.72])
	g.colors = PackedColorArray([Color(bg, 0.94), Color(bg, 0.78), Color(bg, 0.0)])
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.fill_from = Vector2(0, 0.5)
	tex.fill_to = Vector2(1, 0.5)
	tex.width = 256
	tex.height = 4
	var r := TextureRect.new()
	r.texture = tex
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.stretch_mode = TextureRect.STRETCH_SCALE
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


func _tracked_font(spacing: int) -> FontVariation:
	var f := FontVariation.new()
	f.base_font = ThemeDB.fallback_font
	f.spacing_glyph = spacing
	return f


## Staggered fade-in. Buttons can be pressed at once; nothing waits for it.
## Skipped entirely under reduced motion.
func _animate_in() -> void:
	if Settings.reduced_motion():
		return
	var items: Array[Control] = []
	for c in _column.get_children():
		if c == _menu:
			for b in _menu.get_children():
				items.append(b as Control)
		else:
			items.append(c as Control)
	for i in items.size():
		var c := items[i]
		c.modulate.a = 0.0
		var tw := create_tween()
		tw.tween_interval(0.05 * i)
		tw.tween_property(c, "modulate:a", 1.0, 0.4).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


## Screenshot hook: --view=settings|credits|confirm
func shot_setup(args: Dictionary) -> void:
	match str(args.get("view", "")):
		"settings":
			_show(_settings)
			if args.has("tab"):
				_settings._select_tab(int(args.tab))
		"credits":
			_show(_credits)
		"coop":
			_show(_coop)
		"hud":
			_show(_settings)
			_open_hud_editor()
		"confirm":
			_open_confirm()
			_confirm.focus_default()


func _build_menu() -> void:
	var has_save := GameState.has_save() or Campaign.has_progress()
	for item in menu_items(has_save, Campaign.unlocked_chapter > 1):
		match item:
			"continue":
				_add(UIButton.new("Continue", UIButton.Variant.PRIMARY), _on_continue)
			"new":
				var kind := UIButton.Variant.SECONDARY if has_save else UIButton.Variant.PRIMARY
				_add(UIButton.new("New Game", kind), _on_new)
			"chapters":
				_add(UIButton.new("Chapters"), _open_chapters)
			"rojan":
				_add(UIButton.new("Rojan"), func() -> void: SceneLoader.go(Rojan.SCENE_PATH, "Rojan"))
			"coop":
				_add(UIButton.new("Online Co-op"), func() -> void: _show(_coop))
			"settings":
				_add(UIButton.new("Settings"), func() -> void: _show(_settings))
			"credits":
				_add(UIButton.new("Credits"), func() -> void: _show(_credits))


func _add(b: UIButton, cb: Callable) -> void:
	b.pressed.connect(cb)
	_menu.add_child(b)


func _spacer(h: int) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(0, h)
	return c


func _build_credits() -> PanelContainer:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UITheme.panel_box(Color(0.08, 0.075, 0.11, 0.96), 20))
	panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	panel.offset_left = 60
	panel.offset_right = -60
	panel.offset_top = 30
	panel.offset_bottom = -30
	panel.visible = false
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	panel.add_child(box)
	var header := HBoxContainer.new()
	box.add_child(header)
	var title := UITheme.label("Credits", UITheme.FONT_TITLE, UITheme.MUSTARD)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	var back := UIButton.new("Back")
	back.custom_minimum_size = Vector2(150, 64)
	back.pressed.connect(_show_menu)
	header.add_child(back)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 6)
	scroll.add_child(list)
	for entry: Array in CREDITS:
		var head := UITheme.label(str(entry[0]).to_upper(), UITheme.FONT_SMALL, ThemeRegistry.accent(&"academy"))
		head.add_theme_font_override("font", _tracked_font(3))
		list.add_child(head)
		var body := UITheme.label(str(entry[1]), UITheme.FONT_BODY, UITheme.CREAM)
		body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		list.add_child(body)
		list.add_child(_spacer(14))
	return panel


## Shows one full-screen view (settings or credits) in place of the menu.
func _show(view: Control) -> void:
	_column.visible = false
	_version.visible = false
	_settings.visible = view == _settings
	_credits.visible = view == _credits
	_coop.visible = view == _coop


## Settings > Edit HUD from the title: the real HUD over a dimmed courtyard,
## already in edit mode. Done returns to Settings.
func _open_hud_editor() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.03, 0.05, 0.45)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(dim)
	_settings.visible = false
	var hud := HUD.new()
	hud.name = "HudPreview"
	add_child(hud)
	hud.set_editing(true)
	hud.editing_finished.connect(func() -> void:
		hud.queue_free()
		dim.queue_free()
		_show(_settings))


func _show_menu() -> void:
	_settings.visible = false
	_credits.visible = false
	_coop.visible = false
	_column.visible = true
	_version.visible = true
	var first := _menu.get_child(0) as Control
	if first:
		first.grab_focus.call_deferred()


func _on_continue() -> void:
	GameState.resume_requested = true
	if Campaign.chapter >= ChapterData.FIRST_GENERATED:
		SceneLoader.go(CHAPTER_SCENE)
		return
	_enter_game()


func _open_chapters() -> void:
	var sel := ChapterSelect.new()
	sel.set_anchors_preset(Control.PRESET_FULL_RECT)
	var m := 20.0 if Screen.is_portrait() else 60.0
	sel.offset_left = m
	sel.offset_right = -m
	sel.offset_top = 30
	sel.offset_bottom = -30
	_column.visible = false
	_version.visible = false
	_root.add_child(sel)
	sel.closed.connect(func() -> void:
		sel.queue_free()
		_show_menu())
	sel.chosen.connect(_play_chapter)
	sel.region_chosen.connect(func(rid: String) -> void:
		Region.region_override = rid
		SceneLoader.go(Region.SCENE_PATH))


func _play_chapter(n: int) -> void:
	Campaign.chapter = n
	if n == 1:
		GameState.delete_save()
		GameState.resume_requested = false
		_enter_game()
	else:
		Campaign.ensure_rewards_before(n)
		SceneLoader.go(CHAPTER_SCENE)


func _on_new() -> void:
	if GameState.has_save() or Campaign.has_progress():
		_open_confirm()
		_confirm.focus_default()
	else:
		_start_new()


## While the dialog is open the menu behind it cannot take focus, so a
## controller or keyboard cannot wander off the question.
func _open_confirm() -> void:
	_dim.visible = true
	_confirm.visible = true
	_set_menu_focusable(false)


func _hide_confirm() -> void:
	_dim.visible = false
	_confirm.visible = false
	_set_menu_focusable(true)
	_show_menu()


func _set_menu_focusable(on: bool) -> void:
	for b in _menu.get_children():
		(b as Control).focus_mode = Control.FOCUS_ALL if on else Control.FOCUS_NONE


func _start_new() -> void:
	GameState.delete_save()
	Campaign.new_campaign()
	Campaign.delete_save()
	GameState.resume_requested = false
	_enter_game()


func _enter_game() -> void:
	SceneLoader.go(MAIN_SCENE)
