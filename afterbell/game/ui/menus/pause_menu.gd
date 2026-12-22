class_name PauseMenu
extends CanvasLayer
## Pauses the game tree while open. Runs with PROCESS_MODE_ALWAYS so its own
## UI keeps working while the world is paused.

signal resume_requested
signal quit_requested
signal edit_layout_requested
signal loadout_requested
signal perf_requested

## Shows "Loadout" (skills, powers, blades, journal) when true.
var show_loadout := false
## The performance test's button: "" for none.
var perf_text := ""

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
	_dim = UITheme.dim()
	root.add_child(_dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(center)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UITheme.panel_box(UITheme.SURFACE, 20))
	center.add_child(panel)
	_main = VBoxContainer.new()
	_main.custom_minimum_size = Vector2(420, 0)
	_main.add_theme_constant_override("separation", 14)
	panel.add_child(_main)
	var title := UITheme.label("Paused", UITheme.FONT_TITLE, UITheme.MUSTARD)
	_main.add_child(title)
	_add_button("Resume", func(): resume_requested.emit(), UIButton.Variant.PRIMARY, "resume")
	if show_loadout:
		_add_button("Loadout · Quests · Map", func(): loadout_requested.emit(), UIButton.Variant.SECONDARY, "loadout")
	_add_button("Satchel", _open_satchel, UIButton.Variant.SECONDARY, "potion")
	_add_button("Bestiary", _open_bestiary, UIButton.Variant.SECONDARY, "bestiary")
	_add_button("Settings", _open_settings, UIButton.Variant.SECONDARY, "settings")
	if cheats_allowed():
		_add_button("Cheats", _open_cheats, UIButton.Variant.SECONDARY, "spark")
	if perf_text != "":
		_add_button(perf_text, func(): perf_requested.emit(), UIButton.Variant.SECONDARY, "settings")
	_add_button("Main menu", func(): quit_requested.emit(), UIButton.Variant.SECONDARY, "quit")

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


func _add_button(text: String, cb: Callable, kind := UIButton.Variant.SECONDARY, icon_id := "") -> void:
	var b := UIButton.new(text, kind)
	if icon_id != "":
		b.with_icon(icon_id)
	b.pressed.connect(cb)
	_main.add_child(b)


var bestiary: BestiaryPanel


func _open_bestiary() -> void:
	bestiary = BestiaryPanel.new()
	_main.get_parent().get_parent().get_parent().add_child(bestiary)
	bestiary.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 40)
	_main.get_parent().get_parent().visible = false
	bestiary.closed.connect(func() -> void:
		bestiary.queue_free()
		bestiary = null
		_main.get_parent().get_parent().visible = true
		(_main.get_child(1) as Button).grab_focus.call_deferred())


var satchel: SatchelPanel


func _open_satchel() -> void:
	satchel = SatchelPanel.new()
	satchel.player = get_tree().get_first_node_in_group(&"player") as Player
	_main.get_parent().get_parent().get_parent().add_child(satchel)
	satchel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 40)
	_main.get_parent().get_parent().visible = false
	satchel.closed.connect(func() -> void:
		satchel.queue_free()
		satchel = null
		_main.get_parent().get_parent().visible = true
		(_main.get_child(1) as Button).grab_focus.call_deferred())


var cheats: CheatsPanel


## The cheats panel is a development tool (TD3): offered in debug builds
## only, and never in a co-op session, where it would let one player win.
static func cheats_allowed() -> bool:
	return OS.is_debug_build() and not Net.active()


## The performance test (RojanPerfTest) is for the owner's test packages: they
## are exported with the feature "testing", a build for players without it.
static func perf_allowed() -> bool:
	return (OS.is_debug_build() or OS.has_feature("testing")) and not Net.active()


func _open_cheats() -> void:
	cheats = CheatsPanel.new()
	cheats.player = get_tree().get_first_node_in_group(&"player") as Player
	_main.get_parent().get_parent().get_parent().add_child(cheats)
	cheats.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 40)
	_main.get_parent().get_parent().visible = false
	cheats.closed.connect(func() -> void:
		cheats.queue_free()
		cheats = null
		_main.get_parent().get_parent().visible = true
		(_main.get_child(1) as Button).grab_focus.call_deferred())


func _open_settings() -> void:
	_settings.visible = true
	_main.get_parent().get_parent().visible = false


func _close_settings() -> void:
	_settings.visible = false
	_main.get_parent().get_parent().visible = true


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(InputActions.PAUSE):
		if bestiary:
			bestiary.closed.emit()
		elif cheats:
			cheats.closed.emit()
		elif satchel:
			satchel.closed.emit()
		elif _settings.visible:
			_close_settings()
		else:
			resume_requested.emit()
		get_viewport().set_input_as_handled()
