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
	["Rojan villager (CC BY 4.0)", "\"Kurdish Man\" by AlaPasta. From Sketchfab, licensed under Creative Commons Attribution 4.0; scaled, simplified, given a simple skeleton, one patch on the chest painted over."],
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
const CAM_RADIUS := 12.0   # inside the lamps, so no post stands before the ring
const CAM_HEIGHT := 3.2
const CAM_BASE_ANGLE := 0.0
const CAM_SWAY := 0.22
const CAM_SWAY_SPEED := 0.045

var _cam: Camera3D
var _time := 0.0
var _root: Control
var _side: PanelContainer
var _column: VBoxContainer
var _wordmark: Label
var _menu: VBoxContainer
var _settings: SettingsPanel
var _credits: PanelContainer
var _coop: CoopPanel
var _confirm: ConfirmDialog
var _rojan_ask: ConfirmDialog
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

	# One flat panel holds the name and the menu; the courtyard is clear of it.
	_side = PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = UITheme.SURFACE
	sb.content_margin_left = 64
	sb.content_margin_right = 48
	sb.content_margin_top = 16
	sb.content_margin_bottom = 16
	_side.add_theme_stylebox_override("panel", sb)
	_root.add_child(_side)
	var column := VBoxContainer.new()
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 10)
	_side.add_child(column)
	_column = column
	var wordmark := UITheme.label("null-mythology", UITheme.FONT_TITLE * 2, UITheme.CREAM)
	wordmark.add_theme_font_override("font", _tracked_font(2))
	column.add_child(wordmark)
	_wordmark = wordmark
	column.add_child(_spacer(8))

	_menu = VBoxContainer.new()
	_menu.custom_minimum_size = Vector2(420, 0)
	_menu.add_theme_constant_override("separation", 10)
	column.add_child(_menu)
	_build_menu()

	_version = UITheme.label("v%s" % ProjectSettings.get_setting("application/config/version", "dev"),
		UITheme.FONT_SMALL, UITheme.MUTED)
	column.add_child(_version)

	_dim = UITheme.dim()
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

	# Rojan has its own save: go on from it, or start that map again
	RojanSave.on = false
	RojanSave.resume = false
	_rojan_ask = ConfirmDialog.new()
	_rojan_ask.setup("Rojan", "You have a saved game on this map. Starting again erases it; the story save is not touched.",
		"Start again", "Continue", true)
	_rojan_ask.set_anchors_preset(Control.PRESET_CENTER)
	_rojan_ask.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_rojan_ask.grow_vertical = Control.GROW_DIRECTION_BOTH
	_rojan_ask.visible = false
	_rojan_ask.cancelled.connect(_enter_rojan.bind(true))
	_rojan_ask.confirmed.connect(_enter_rojan.bind(false))
	_root.add_child(_rojan_ask)

	_show_menu()
	_animate_in()
	_fit_panels()
	get_viewport().size_changed.connect(_fit_panels)


## Full-screen panels keep wide margins in landscape and tight ones in
## portrait, where every pixel of width counts.
func _fit_panels() -> void:
	var m := 20.0 if Screen.is_portrait() else 60.0
	# the menu's panel: down the left side, or across the foot of a tall phone
	if Screen.is_portrait():
		_side.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
		_side.grow_vertical = Control.GROW_DIRECTION_BEGIN
	else:
		_side.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
		_side.grow_horizontal = Control.GROW_DIRECTION_END
	if _wordmark:
		# the name is long: a little smaller on a narrow phone, so it fits
		_wordmark.add_theme_font_size_override("font_size", int(UITheme.FONT_TITLE * 1.7))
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
	# Shift the frame so the ring sits clear of the menu's panel: right of
	# it, or above it on a tall phone.
	_cam.h_offset = 0.0 if Screen.is_portrait() else -3.2
	_cam.v_offset = -2.6 if Screen.is_portrait() else 0.0


func _process(delta: float) -> void:
	if _cam == null or Settings.reduced_motion():
		return
	_time += delta
	_place_camera()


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
		"rojan":
			_dim.visible = true
			_rojan_ask.visible = true
		"confirm":
			_open_confirm()
			_confirm.focus_default()


func _build_menu() -> void:
	var has_save := GameState.has_save() or Campaign.has_progress()
	for item in menu_items(has_save, Campaign.unlocked_chapter > 1):
		match item:
			"continue":
				_add(UIButton.new("Continue", UIButton.Variant.PRIMARY), "resume", _on_continue)
			"new":
				var kind := UIButton.Variant.SECONDARY if has_save else UIButton.Variant.PRIMARY
				_add(UIButton.new("New Game", kind), "open", _on_new)
			"chapters":
				_add(UIButton.new("Chapters"), "read", _open_chapters)
			"rojan":
				_add(UIButton.new("Rojan"), "map", _on_rojan)
			"coop":
				_add(UIButton.new("Online Co-op"), "talk", func() -> void: _show(_coop))
			"settings":
				_add(UIButton.new("Settings"), "settings", func() -> void: _show(_settings))
			"credits":
				_add(UIButton.new("Credits"), "quests", func() -> void: _show(_credits))


func _add(b: UIButton, icon_id: String, cb: Callable) -> void:
	b.with_icon(icon_id)
	b.custom_minimum_size.y = 64
	b.pressed.connect(cb)
	_menu.add_child(b)


func _spacer(h: int) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(0, h)
	return c


func _build_credits() -> PanelContainer:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UITheme.panel_box(UITheme.SURFACE, 20))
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
		var head := UITheme.heading(str(entry[0]))
		list.add_child(head)
		var body := UITheme.label(str(entry[1]), UITheme.FONT_BODY, UITheme.CREAM)
		body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		list.add_child(body)
		list.add_child(_spacer(14))
	return panel


## Shows one full-screen view (settings or credits) in place of the menu.
func _show(view: Control) -> void:
	_side.visible = false
	_settings.visible = view == _settings
	_credits.visible = view == _credits
	_coop.visible = view == _coop


## Settings > Edit HUD from the title: the real HUD over a dimmed courtyard,
## already in edit mode. Done returns to Settings.
func _open_hud_editor() -> void:
	var dim := ColorRect.new()
	dim.color = Color(UITheme.SHADE, 0.45)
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
	_side.visible = true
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
	_side.visible = false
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


func _on_rojan() -> void:
	if not RojanSave.exists():
		_enter_rojan(false)
		return
	_dim.visible = true
	_rojan_ask.visible = true
	_set_menu_focusable(false)
	_rojan_ask.focus_default()


## Onto the Rojan map, from its save or from the start.
func _enter_rojan(resume: bool) -> void:
	if not resume:
		RojanSave.remove()
	RojanSave.on = true
	RojanSave.resume = resume
	SceneLoader.go(Rojan.SCENE_PATH, "Rojan")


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
