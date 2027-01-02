class_name TitleScreen
extends Node
## The first screen. Rojan leads, with the player's own fighter beside the menu
## (TitleStage) and where its missions stand; then the story (Continue when a
## save exists, New, Chapters once unlocked), co-op, Settings and Credits.
## Skills, powers and blades live in the in-game Loadout (pause menu).

const SCENE_PATH := "res://scenes/title/title.tscn"

## [section heading, body]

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
var _rojan_ask: ConfirmDialog
var _saga_ask: ConfirmDialog
var _dim: ColorRect
var _version: Label


## Which entries the title screen shows. Pure, for tests.
static func menu_items() -> Array[String]:
	if Demo.on():
		return Demo.MENU
	return ["rojan", "saga", "history", "coop", "clans", "settings", "credits"]


func _ready() -> void:
	# back at the title: any co-op session is over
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
	wordmark.tooltip_text = "Afsanay Chiakan"
	column.add_child(wordmark)
	_wordmark = wordmark
	column.add_child(_spacer(8))

	_menu = GridContainer.new()
	_menu.custom_minimum_size = Vector2(420, 0)
	_menu.add_theme_constant_override("h_separation", 10)
	_menu.add_theme_constant_override("v_separation", 10)
	column.add_child(_menu)
	_build_menu()

	_version = UITheme.label(("Demo v%s" if Demo.on() else "v%s") % ProjectSettings.get_setting("application/config/version", "dev"),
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

	_credits = TitleCredits.new().setup(_show_menu)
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

	# Rojan has its own save: go on from it, or start that map again
	RojanSave.on = false
	RojanSave.resume = false
	SagaSave.on = false
	SagaSave.begin = {}
	HistorySave.keeps = false
	_rojan_ask = _ask("Open World", "You have a saved game on this map. Starting again erases it.", _enter_rojan)
	_saga_ask = _ask("Story: What Remains", "You have begun this story. Starting again erases how far you are and what you chose.", _enter_saga)

	_root.layout_direction = Control.LAYOUT_DIRECTION_LTR   # the menu stays clear of the fighter
	for p: Control in [_side, _card, _settings, _credits, _coop, _clans, _rojan_ask, _saga_ask]:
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
	_menu.columns = 1
	if not Screen.is_portrait() and _side.get_combined_minimum_size().y > minf(Screen.safe_rect().size.y, 720.0):
		_menu.columns = 2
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
	for id in MissionBook.order():
		if log.is_done(id):
			continue
		var q := QuestDB.quest(id)
		return "Open World: %s\n%s" % [q.title, log.objective_text(id) if log.is_active(id) else str(q.summary)]
	return "Open World: the demo's mission is done. The full game goes on." if Demo.on() else "Open World: the road is open and the missions are done."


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


func _build_menu() -> void:
	for item in menu_items():
		match item:
			"rojan":
				_add(UIButton.new("Open World", UIButton.Variant.PRIMARY), "map", _on_rojan)
				_about("Roam Rojan freely: missions, hunting, riding, your own land")
			"saga":
				_add(UIButton.new("Story"), "journal", _on_saga)
				_about("What Remains: Aras and Sherko, two friends and one secret")
			"history":
				_add(UIButton.new("History"), "quests", _enter_history)
				_about("Live through the great chapters of Kurdish history")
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


## One line under a game type's button: what it is.
func _about(text: String) -> void:
	var l := UITheme.label(text, UITheme.FONT_SMALL, UITheme.MUTED)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# with large letters there is room for the buttons alone
	l.visible = float(Settings.get_value("ui/text_scale")) < 1.1
	_menu.add_child(l)


func _spacer(h: int) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(0, h)
	return c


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
	hud.old_powers = false
	add_child(hud)
	hud.set_armed(true, true)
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


## Go on from the save, or start again.
func _ask(title: String, text: String, enter: Callable) -> ConfirmDialog:
	var d := ConfirmDialog.new()
	d.setup(title, text, "Start again", "Continue", true)
	d.with_back().closed.connect(_close_ask.bind(d))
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
	get_tree().quit_on_go_back = false      # a phone's Back leaves the question, not the game


## Back to the menu, with nothing begun and nothing erased.
func _close_ask(d: ConfirmDialog) -> void:
	_dim.visible = false
	d.visible = false
	_set_menu_focusable(true)
	(_menu.get_child(1 if d == _saga_ask else 0) as Control).grab_focus.call_deferred()
	# after this same press is done with, or it would close the game
	(func() -> void: get_tree().quit_on_go_back = true).call_deferred()


func _exit_tree() -> void:
	get_tree().quit_on_go_back = true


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


## Into the archive of the twelve chapters of history (docs/HISTORY.md). Each
## chapter keeps its own place, so there is nothing to ask here.
func _enter_history() -> void:
	RojanSave.on = false
	SagaSave.on = false
	HistorySave.keeps = true
	HistorySave.enter = ""
	SceneLoader.go(HistoryArchive.SCENE_PATH, "The archive")


## Onto the Rojan map, from its save or from the start.
func _enter_rojan(resume: bool) -> void:
	if not resume:
		RojanSave.remove()
	RojanSave.on = true
	RojanSave.resume = resume
	RojanFilm.on = true
	SceneLoader.go(Rojan.SCENE_PATH, "Open World")


## While a question is open the menu behind it cannot take focus, so a
## controller or keyboard cannot wander off it.
func _set_menu_focusable(on: bool) -> void:
	for b in _menu.get_children():
		(b as Control).focus_mode = Control.FOCUS_ALL if on else Control.FOCUS_NONE
