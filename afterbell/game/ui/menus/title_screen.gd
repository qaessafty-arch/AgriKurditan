class_name TitleScreen
extends Node
## The first screen. Rojan leads, with the player's own fighter beside the menu
## (TitleStage) and where its missions stand; then the story (Continue when a
## save exists, New, Chapters once unlocked), co-op, Settings and Credits.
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
	["Fonts", "Barlow, by The Barlow Project Authors, and Vazirmatn, by The Vazirmatn Project Authors. SIL Open Font License 1.1."],
	["Characters and animation", "Quaternius: Universal Base Characters, Universal Animation Library, Modular Character Outfits. CC0 1.0."],
	["Walks, runs and gestures (MIT)", "Microsoft Rocketbox Avatar Library, animations, fitted to this game's people. Copyright (c) 2020 Microsoft. Permission is hereby granted, free of charge, to any person obtaining a copy of this software and associated documentation files (the \"Software\"), to deal in the Software without restriction, including without limitation the rights to use, copy, modify, merge, publish, distribute, sublicense, and/or sell copies of the Software, and to permit persons to whom the Software is furnished to do so, subject to the following conditions: The above copyright notice and this permission notice shall be included in all copies or substantial portions of the Software. THE SOFTWARE IS PROVIDED \"AS IS\", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM, OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE SOFTWARE."],
	["Environment", "Quaternius: Stylized Nature MegaKit. ambientCG: brick, stone, wood, plaster and ground materials. CC0 1.0."],
	["Wildlife", "Quaternius: Ultimate Animated Animals, Animal Pack Vol.2 (wolf, eagle, piranha). CC0 1.0."],
	["Mythic creatures (CC BY 4.0)", "\"Infernal Magma Hound\" and \"Minotaur Berserker\" by Yury Misiyuk (Tim0). \"Hell Hound\" by Mateus Schwaab (Mehrus), also the Rime Hound. \"Pegasus\" by Batuhan13. \"Prowler Dragon Variant Rig\" by DM-913 (SuperKapoo913). \"Orca (Killer-Whale)\" by planeta-elefante. From Sketchfab, licensed under Creative Commons Attribution 4.0; re-scaled, re-tinted, with auras and motion added."],
	["Set pieces (CC BY 4.0)", "\"Roman Greco Temple Aged\" by mdsz13. \"Doric Order Columns\" by Samuel Francis Johnson (Oneironauticus). \"Old Ruined Temple\" by Muhammet Gündel. \"Pack of old towers in ruins\" by JB3D. \"Cliff\", \"Rockcliff\" and \"Stone Entrance\" by DJMaesen. \"Free_cliff_rock\" by Kwinto. \"lighthouse\" by Lora. From Sketchfab, licensed under Creative Commons Attribution 4.0; scaled and set into the lands."],
	["Houses and deadwood", "The Aegean stone houses, fallen trunks and stumps are modelled for this project with Sculta, an open-source modelling engine (GPL-3.0-or-later)."],
	["Sound", "All sound effects are synthesised for this project."],
	["Engine", "Godot Engine, MIT licence."],
]

var stage: TitleStage
var fitting: FittingRoom              ## while it is open
var _next: Label
var _card: PanelContainer
var _root: Control
var _side: PanelContainer
var _column: VBoxContainer
var _wordmark: TextureRect
var _menu: GridContainer
var _settings: SettingsPanel
var _credits: PanelContainer
var _coop: CoopPanel
var _clans: ClansPanel
var _confirm: ConfirmDialog
var _rojan_ask: ConfirmDialog
var _saga_ask: ConfirmDialog
var _dim: ColorRect
var _version: Label


## Which entries the title screen shows. Pure, so tests can check it.
static func menu_items(has_save: bool, has_chapters := false) -> Array[String]:
	var items: Array[String] = ["rojan", "saga"]      # the Rojan map and its story (docs/ROJAN.md, docs/SAGA.md)
	if has_save:
		items.append("continue")
	items.append("new")
	if has_chapters:
		items.append("chapters")
	items.append("coop")
	items.append("clans")
	items.append("settings")
	items.append("credits")
	return items


func _ready() -> void:
	# back at the title: any co-op session is over, the story save returns
	Net.leave("")
	var layer := CanvasLayer.new()
	layer.layer = 5
	add_child(layer)
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.theme = UITheme.build(Settings.get_value("ui/text_scale"))
	layer.add_child(_root)
	_build_stage()

	# One flat panel holds the name and the menu; the fighter is clear of it.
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
	# the game's logo (owner's picture, ui/brand/logo.png)
	var wordmark := TextureRect.new()
	wordmark.texture = load("res://ui/brand/logo.png")
	wordmark.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	wordmark.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	wordmark.custom_minimum_size = Vector2(300, 200)
	wordmark.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	wordmark.tooltip_text = "NULL-METHOLOGY"
	column.add_child(wordmark)
	_wordmark = wordmark
	column.add_child(_spacer(8))

	_menu = GridContainer.new()
	_menu.custom_minimum_size = Vector2(420, 0)
	_menu.add_theme_constant_override("h_separation", 10)
	_menu.add_theme_constant_override("v_separation", 10)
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

	_clans = ClansPanel.new()
	_clans.set_anchors_preset(Control.PRESET_FULL_RECT)
	_clans.offset_top = 30
	_clans.offset_bottom = -30
	_clans.visible = false
	_clans.closed.connect(_show_menu)
	_root.add_child(_clans)

	_confirm = ConfirmDialog.new()
	_confirm.setup("Start a new story?",
		"Your saved story progress will be erased. This cannot be undone.",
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
	SagaSave.on = false
	SagaSave.begin = {}
	_rojan_ask = _ask("Rojan", "You have a saved game on this map. Starting again erases it; the story save is not touched.", _enter_rojan)
	_saga_ask = _ask("What Remains", "You have begun this story. Starting again erases how far you are and what you chose.", _enter_saga)

	_root.layout_direction = Control.LAYOUT_DIRECTION_LTR   # the menu stays clear of the fighter
	for p: Control in [_side, _card, _settings, _credits, _coop, _clans, _confirm, _rojan_ask, _saga_ask]:
		Lang.page(p)
	_show_menu()
	_animate_in()
	_fit_panels()
	get_viewport().size_changed.connect(_fit_panels)


## Full-screen panels keep wide margins in landscape and tight ones in
## portrait, where every pixel of width counts.
func _fit_panels() -> void:
	var m := 20.0 if Screen.is_portrait() else 60.0
	# too many rows for a phone held sideways: two columns, as when paused
	_menu.columns = 1 if Screen.is_portrait() or _menu.get_child_count() < 8 else 2
	# the menu's panel: down the left side, or across the foot of a tall phone
	if Screen.is_portrait():
		_side.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
		_side.grow_vertical = Control.GROW_DIRECTION_BEGIN
	else:
		_side.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
		_side.grow_horizontal = Control.GROW_DIRECTION_END
	_card.reset_size()
	if Screen.is_portrait():
		_card.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE, Control.PRESET_MODE_MINSIZE, 20)
		# its words take fewer lines at this width: known only next frame
		_rest_card.call_deferred()
	else:
		_card.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 24)
		_card.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		_card.grow_vertical = Control.GROW_DIRECTION_BEGIN
	for p: Control in [_settings, _credits, _clans]:
		p.offset_left = m
		p.offset_right = -m


## Upright: the card lies just above the menu, clear of the fighter's face.
func _rest_card() -> void:
	await get_tree().process_frame
	if not is_inside_tree() or not Screen.is_portrait():
		return
	_card.size = Vector2(_root.size.x - 40.0, 0.0)
	_card.position = Vector2(20.0, _side.position.y - _card.size.y - 16.0)


## The fighter, and a card with where Rojan stands and their look.
func _build_stage() -> void:
	var saved := RojanSave.read() if RojanSave.exists() else {}
	stage = TitleStage.new()
	stage.look = int(Net.profile.outfit)
	stage.person = PersonLook.read(Net.profile.person)
	stage.gun = str(saved.get("gun", "rifle"))
	_root.add_child(stage)
	_card = PanelContainer.new()
	var plate := UITheme.plate(0.8)
	plate.set_content_margin_all(14)
	_card.add_theme_stylebox_override("panel", plate)
	_root.add_child(_card)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	_card.add_child(box)
	_next = UITheme.label(rojan_line(saved), UITheme.FONT_SMALL)
	_next.custom_minimum_size.x = 300
	_next.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_next)
	var other := UIButton.new("Fitting room").with_icon("character")
	other.custom_minimum_size.y = 56
	other.pressed.connect(open_fitting_room)
	box.add_child(other)


## The player's face and clothes, chosen on the fighter behind the menu.
func open_fitting_room() -> void:
	_show(null)
	fitting = FittingRoom.new().setup(stage)
	_root.add_child(fitting)
	fitting.closed.connect(func() -> void:
		fitting.queue_free()
		fitting = null
		_show_menu())


## Where the missions of a Rojan save (RojanSave.read, {} for none) stand.
static func rojan_line(saved: Dictionary) -> String:
	var log := QuestLog.new()
	if not saved.is_empty():
		log.from_dict(saved.get("mission", {}))
	for id in QuestsRojan.ORDER:
		if log.is_done(id):
			continue
		var q := QuestDB.quest(id)
		return "Rojan: %s\n%s" % [q.title, log.objective_text(id) if log.is_active(id) else str(q.summary)]
	return "Rojan: the road is open and the missions are done."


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
		"fitting":
			if args.has("person"):
				Net.profile.person = PersonLook.clean(args.person)
				stage.wear(int(args.get("outfit", "0")), PersonLook.read(args.person))
			open_fitting_room()
			fitting.show_page(int(args.get("tab", "0")))
			if args.has("woman"):
				fitting.pick_sex(1)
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
				_add(UIButton.new("Continue story"), "resume", _on_continue)
			"new":
				_add(UIButton.new("New story"), "open", _on_new)
			"chapters":
				_add(UIButton.new("Chapters"), "read", _open_chapters)
			"rojan":
				_add(UIButton.new("Rojan", UIButton.Variant.PRIMARY), "map", _on_rojan)
			"saga":
				_add(UIButton.new("What Remains"), "journal", _on_saga)
			"coop":
				_add(UIButton.new("Online Co-op"), "talk", func() -> void: _show(_coop))
			"clans":
				_add(UIButton.new("Clans"), "guard", func() -> void: _show(_clans))
			"settings":
				_add(UIButton.new("Settings"), "settings", func() -> void: _show(_settings))
			"credits":
				_add(UIButton.new("Credits"), "quests", func() -> void: _show(_credits))


func _add(b: UIButton, icon_id: String, cb: Callable) -> void:
	b.with_icon(icon_id)
	b.custom_minimum_size.y = 64
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.pressed.connect(cb)
	_menu.add_child(b)


func _spacer(h: int) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(0, h)
	return c


func _build_credits() -> PanelContainer:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UITheme.panel_box(UITheme.SURFACE))
	panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	panel.offset_left = 60
	panel.offset_right = -60
	panel.offset_top = 30
	panel.offset_bottom = -30
	panel.visible = false
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	panel.add_child(box)
	var header := PanelHeader.new("Credits", _show_menu)
	box.add_child(header)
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
		var body := UITheme.label(str(entry[1]), UITheme.FONT_BODY, UITheme.TEXT)
		body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		list.add_child(body)
		list.add_child(_spacer(14))
	return panel


## Shows one full-screen view (settings or credits) in place of the menu.
func _show(view: Control) -> void:
	_side.visible = false
	_card.visible = false
	_settings.visible = view == _settings
	_credits.visible = view == _credits
	_coop.visible = view == _coop
	_clans.visible = view == _clans


## Settings > Edit HUD from the title: the real HUD over the dimmed stage,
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
	_clans.visible = false
	if stage and (stage.look != int(Net.profile.outfit) or stage.person.code() != str(Net.profile.person)):
		stage.wear(int(Net.profile.outfit), PersonLook.read(Net.profile.person))   # chosen on the co-op page
	_side.visible = true
	_card.visible = true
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
	_card.visible = false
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


## Go on from the save, or start again.
func _ask(title: String, text: String, enter: Callable) -> ConfirmDialog:
	var d := ConfirmDialog.new()
	d.setup(title, text, "Start again", "Continue", true)
	d.set_anchors_preset(Control.PRESET_CENTER)
	d.grow_horizontal = Control.GROW_DIRECTION_BOTH
	d.grow_vertical = Control.GROW_DIRECTION_BOTH
	d.visible = false
	d.cancelled.connect(enter.bind(true))
	d.confirmed.connect(enter.bind(false))
	_root.add_child(d)
	return d


func _open_ask(d: ConfirmDialog) -> void:
	_dim.visible = true
	d.visible = true
	_set_menu_focusable(false)
	d.focus_default()


func _on_rojan() -> void:
	if RojanSave.exists():
		_open_ask(_rojan_ask)
	else:
		_enter_rojan(false)


func _on_saga() -> void:
	if SagaSave.exists():
		_open_ask(_saga_ask)
	else:
		_enter_saga(false)


## Into the story of Aras and Sherko, told on the Rojan map.
func _enter_saga(resume: bool) -> void:
	if not resume:
		SagaSave.remove()
	RojanSave.on = false
	SagaSave.on = true
	SagaSave.keeps = true
	RojanFilm.on = true
	SceneLoader.go(Rojan.SCENE_PATH, "What Remains")


## Onto the Rojan map, from its save or from the start.
func _enter_rojan(resume: bool) -> void:
	if not resume:
		RojanSave.remove()
	RojanSave.on = true
	RojanSave.resume = resume
	RojanFilm.on = true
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
