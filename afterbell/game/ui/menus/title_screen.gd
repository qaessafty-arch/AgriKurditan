class_name TitleScreen
extends Node
## The first screen. It offers only what works now: Continue (when a save
## exists), New Game, Settings and Credits. Chapters, dimensions, weapons,
## skills, collection and multiplayer are not listed until they are built,
## so no button leads to an empty page.

const SCENE_PATH := "res://scenes/title/title.tscn"
const MAIN_SCENE := "res://scenes/main/main.tscn"

const CREDITS := """AFTERBELL

An original game. No characters, dialogue, maps or missions come from any other work.

Third-party assets, all CC0 1.0 (public domain):
Quaternius: Universal Base Characters, Universal Animation Library, Modular Character Outfits, Stylized Nature MegaKit.
ambientCG: brick, stone, wood, plaster and ground materials.

Sound effects are synthesised for this project.

Built with the Godot Engine (MIT licence)."""

var _root: Control
var _column: VBoxContainer
var _menu: VBoxContainer
var _settings: SettingsPanel
var _credits: PanelContainer
var _confirm: ConfirmDialog
var _dim: ColorRect


## Which entries the title screen shows. Pure, so tests can check it.
static func menu_items(has_save: bool) -> Array[String]:
	var items: Array[String] = []
	if has_save:
		items.append("continue")
	items.append("new")
	items.append("settings")
	items.append("credits")
	return items


func _ready() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 5
	add_child(layer)
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.theme = UITheme.build(Settings.get_value("ui/text_scale"))
	layer.add_child(_root)

	var bg := ColorRect.new()
	bg.color = Color(ThemeRegistry.global_theme().background)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(bg)

	var column := VBoxContainer.new()
	column.set_anchors_preset(Control.PRESET_CENTER_LEFT)
	column.grow_horizontal = Control.GROW_DIRECTION_END
	column.grow_vertical = Control.GROW_DIRECTION_BOTH
	column.offset_left = 80
	column.add_theme_constant_override("separation", 14)
	_root.add_child(column)
	_column = column
	column.add_child(UITheme.label("AFTERBELL", UITheme.FONT_TITLE * 2, UITheme.CREAM))
	var rule := ColorRect.new()
	rule.color = ThemeRegistry.accent(&"academy")
	rule.custom_minimum_size = Vector2(120, 3)
	column.add_child(rule)
	column.add_child(UITheme.label("Chapter One: The Courtyard", UITheme.FONT_BODY, UITheme.MUTED))
	column.add_child(_spacer(24))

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
	_root.add_child(_settings)

	_credits = _build_credits()
	_root.add_child(_credits)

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


func _build_menu() -> void:
	var has_save := GameState.has_save()
	for item in menu_items(has_save):
		match item:
			"continue":
				_add(UIButton.new("Continue", UIButton.Variant.PRIMARY), _on_continue)
			"new":
				var kind := UIButton.Variant.SECONDARY if has_save else UIButton.Variant.PRIMARY
				_add(UIButton.new("New Game", kind), _on_new)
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
	box.add_theme_constant_override("separation", 16)
	panel.add_child(box)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(scroll)
	var body := UITheme.label(CREDITS, UITheme.FONT_BODY, UITheme.CREAM)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(body)
	var back := UIButton.new("Back")
	back.custom_minimum_size = Vector2(200, 64)
	back.pressed.connect(_show_menu)
	box.add_child(back)
	return panel


## Shows one full-screen view (settings or credits) in place of the menu.
func _show(view: Control) -> void:
	_column.visible = false
	_settings.visible = view == _settings
	_credits.visible = view == _credits


func _show_menu() -> void:
	_settings.visible = false
	_credits.visible = false
	_column.visible = true
	var first := _menu.get_child(0) as Control
	if first:
		first.grab_focus.call_deferred()


func _on_continue() -> void:
	GameState.resume_requested = true
	_enter_game()


func _on_new() -> void:
	if GameState.has_save():
		_dim.visible = true
		_confirm.visible = true
		_confirm.focus_default()
	else:
		_start_new()


func _hide_confirm() -> void:
	_dim.visible = false
	_confirm.visible = false
	_show_menu()


func _start_new() -> void:
	GameState.delete_save()
	GameState.resume_requested = false
	_enter_game()


func _enter_game() -> void:
	get_tree().change_scene_to_file(MAIN_SCENE)
