extends Control
## Title screen: new game, settings, quit.

var _menu: VBoxContainer
var _settings: SettingsPanel


func _ready() -> void:
	theme = UITheme.build(Settings.get_value("ui/text_scale"))
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg := TextureRect.new()
	var grad := Gradient.new()
	grad.set_color(0, Color("2f4a58"))
	grad.set_color(1, Color("1b1924"))
	var gt := GradientTexture2D.new()
	gt.gradient = grad
	gt.fill_from = Vector2(0.5, 0.0)
	gt.fill_to = Vector2(0.5, 1.0)
	bg.texture = gt
	bg.stretch_mode = TextureRect.STRETCH_SCALE
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var school := TextureRect.new()
	school.texture = Assets.prop_texture("building_main_hall")
	school.modulate = Color(0.55, 0.6, 0.75, 0.55)
	school.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	school.set_anchors_preset(Control.PRESET_FULL_RECT)
	school.offset_top = 160
	add_child(school)

	var row := HBoxContainer.new()
	row.set_anchors_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 80
	row.offset_right = -80
	row.alignment = BoxContainer.ALIGNMENT_BEGIN
	add_child(row)
	_menu = VBoxContainer.new()
	_menu.alignment = BoxContainer.ALIGNMENT_CENTER
	_menu.add_theme_constant_override("separation", 14)
	_menu.custom_minimum_size = Vector2(420, 0)
	row.add_child(_menu)
	var title := UITheme.label("AFTERBELL", 96, UITheme.MUSTARD)
	title.add_theme_color_override("font_outline_color", UITheme.INK)
	title.add_theme_constant_override("outline_size", 12)
	_menu.add_child(title)
	_menu.add_child(UITheme.label(tr("TITLE_TAGLINE"), UITheme.FONT_BODY, UITheme.CREAM))
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 24)
	_menu.add_child(spacer)
	_button(tr("BTN_NEW_GAME"), _new_game)
	_button(tr("MENU_SETTINGS"), _open_settings)
	if not OS.has_feature("ios"):  # iOS apps must not quit themselves
		_button(tr("BTN_QUIT"), func(): get_tree().quit())
	(_menu.get_child(3) as Button).grab_focus.call_deferred()

	_settings = SettingsPanel.new()
	_settings.visible = false
	_settings.set_anchors_preset(Control.PRESET_FULL_RECT)
	_settings.offset_left = 60
	_settings.offset_right = -60
	_settings.offset_top = 30
	_settings.offset_bottom = -30
	_settings.closed.connect(func():
		_settings.visible = false
		_menu.visible = true)
	add_child(_settings)


func _button(text: String, cb: Callable) -> void:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, 76)
	b.pressed.connect(cb)
	_menu.add_child(b)


func _new_game() -> void:
	GameState.new_game()
	get_tree().change_scene_to_file("res://scenes/world/world.tscn")


func _open_settings() -> void:
	_menu.visible = false
	_settings.visible = true
