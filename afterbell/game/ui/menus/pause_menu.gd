class_name PauseMenu
extends CanvasLayer
## Pauses the game tree while open. Runs with PROCESS_MODE_ALWAYS so its own
## UI keeps working while the world is paused.

signal resume_requested
signal quit_requested
signal edit_layout_requested

var _main: VBoxContainer
var _settings: SettingsPanel
var _dim: ColorRect


func _ready() -> void:
	layer = 30
	process_mode = Node.PROCESS_MODE_ALWAYS
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.theme = UITheme.build(Settings.get_value("ui/text_scale"))
	add_child(root)
	_dim = ColorRect.new()
	_dim.color = Color(0.05, 0.04, 0.08, 0.62)
	_dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(_dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(center)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UITheme.panel_box(Color(0.08, 0.075, 0.11, 0.96), 20))
	center.add_child(panel)
	_main = VBoxContainer.new()
	_main.custom_minimum_size = Vector2(420, 0)
	_main.add_theme_constant_override("separation", 14)
	panel.add_child(_main)
	var title := UITheme.label(tr("MENU_PAUSED"), UITheme.FONT_TITLE, UITheme.MUSTARD)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_main.add_child(title)
	_add_button(tr("BTN_RESUME"), func(): resume_requested.emit())
	_add_button(tr("MENU_SETTINGS"), _open_settings)
	_add_button(tr("BTN_QUIT_TITLE"), func(): quit_requested.emit())

	_settings = SettingsPanel.new()
	_settings.allow_layout_edit = true
	_settings.visible = false
	_settings.set_anchors_preset(Control.PRESET_FULL_RECT)
	_settings.offset_left = 60
	_settings.offset_right = -60
	_settings.offset_top = 30
	_settings.offset_bottom = -30
	_settings.closed.connect(_close_settings)
	_settings.edit_layout_requested.connect(func(): edit_layout_requested.emit())
	root.add_child(_settings)
	(_main.get_child(1) as Button).grab_focus.call_deferred()


func _add_button(text: String, cb: Callable) -> void:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, 72)
	b.pressed.connect(cb)
	_main.add_child(b)


func _open_settings() -> void:
	_settings.visible = true
	_main.get_parent().get_parent().visible = false


func _close_settings() -> void:
	_settings.visible = false
	_main.get_parent().get_parent().visible = true


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(InputActions.PAUSE):
		if _settings.visible:
			_close_settings()
		else:
			resume_requested.emit()
		get_viewport().set_input_as_handled()
