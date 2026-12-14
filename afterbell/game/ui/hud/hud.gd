class_name HUD
extends CanvasLayer
## The in-game heads-up display.
##
##   top-left      portrait, name, health, stamina, current objective
##   top-right     pause, day + clock, money, minimap
##   bottom-left   virtual joystick (touch devices)
##   bottom-right  contextual ACTION button, RUN, SNEAK (touch devices)
##
## It is driven only by Events signals and two references handed over by the
## world (the tracked player and the minimap image). Positions respect the
## device safe area (notches, rounded corners, gesture bars), scale with the
## button-size setting, and can be dragged in layout-edit mode.

signal layout_edit_finished

const MARGIN := 18.0

var player: Node2D
var joystick: TouchJoystick
var action_button: TouchButton
var run_button: TouchButton
var sneak_button: TouchButton
var pause_button: TouchButton
var minimap: Minimap
var message_box: MessageBox

var _root: Control
var _top_left: PanelContainer
var _top_right: VBoxContainer
var _portrait: Portrait
var _name_label: Label
var _health: StatBar
var _stamina: StatBar
var _objective: Label
var _clock_label: Label
var _day_label: Label
var _money_label: Label
var _prompt_panel: PanelContainer
var _prompt_label: Label
var _edit_overlay: Control
var _touch: Array[TouchControl] = []
var _prompt: Dictionary = {}


func _ready() -> void:
	layer = 10
	_root = Control.new()
	_root.name = "Root"
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.theme = UITheme.build(Settings.get_value("ui/text_scale"))
	add_child(_root)
	_build_top_left()
	_build_top_right()
	_build_touch_controls()
	_build_prompt()
	message_box = MessageBox.new()
	message_box.name = "MessageBox"
	_root.add_child(message_box)
	_build_edit_overlay()

	Events.player_vitals_changed.connect(_on_vitals)
	Events.objective_changed.connect(_on_objective)
	Events.money_changed.connect(_on_money)
	Events.interaction_prompt_changed.connect(_on_prompt)
	Events.player_mode_changed.connect(_on_mode)
	Events.settings_changed.connect(_on_settings_changed)
	GameClock.minute_changed.connect(func(_m): _update_clock())
	get_viewport().size_changed.connect(_layout)
	_on_objective(tr(GameState.objective_key) if GameState.objective_key != "" else "")
	_on_money(GameState.money)
	_update_clock()
	_layout.call_deferred()


func set_player(p: Node2D) -> void:
	player = p
	minimap.tracked = p
	_portrait.appearance = GameState.appearance
	_name_label.text = GameState.player_name


func set_map_image(img: Image) -> void:
	minimap.map_texture = ImageTexture.create_from_image(img)


# ---------------------------------------------------------------------------
# Construction
# ---------------------------------------------------------------------------
func _build_top_left() -> void:
	_top_left = PanelContainer.new()
	_top_left.name = "Status"
	_top_left.add_theme_stylebox_override("panel", UITheme.panel_box(UITheme.PANEL, 18))
	_root.add_child(_top_left)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 12)
	_top_left.add_child(hb)
	_portrait = Portrait.new()
	_portrait.custom_minimum_size = Vector2(84, 84)
	hb.add_child(_portrait)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 5)
	vb.custom_minimum_size = Vector2(230, 0)
	hb.add_child(vb)
	_name_label = UITheme.label("", UITheme.FONT_BODY, UITheme.CREAM)
	vb.add_child(_name_label)
	_health = StatBar.new()
	_health.fill_color = UITheme.HEALTH
	_health.custom_minimum_size = Vector2(220, 14)
	vb.add_child(_health)
	_stamina = StatBar.new()
	_stamina.fill_color = UITheme.STAMINA
	_stamina.custom_minimum_size = Vector2(220, 10)
	vb.add_child(_stamina)
	_objective = UITheme.label("", UITheme.FONT_SMALL, UITheme.MUSTARD)
	_objective.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_objective.custom_minimum_size = Vector2(230, 0)
	vb.add_child(_objective)


func _build_top_right() -> void:
	_top_right = VBoxContainer.new()
	_top_right.name = "WorldInfo"
	_top_right.add_theme_constant_override("separation", 8)
	_top_right.alignment = BoxContainer.ALIGNMENT_BEGIN
	_root.add_child(_top_right)
	var info := PanelContainer.new()
	info.add_theme_stylebox_override("panel", UITheme.panel_box(UITheme.PANEL, 14))
	_top_right.add_child(info)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 14)
	info.add_child(hb)
	_day_label = UITheme.label("", UITheme.FONT_SMALL, UITheme.MUTED)
	_clock_label = UITheme.label("", UITheme.FONT_BODY + 2, UITheme.CREAM)
	_money_label = UITheme.label("", UITheme.FONT_BODY, UITheme.MUSTARD)
	hb.add_child(_day_label)
	hb.add_child(_clock_label)
	hb.add_child(_money_label)
	minimap = Minimap.new()
	minimap.name = "Minimap"
	minimap.custom_minimum_size = Vector2(240, 150)
	_top_right.add_child(minimap)

	pause_button = TouchButton.new()
	pause_button.name = "Pause"
	pause_button.layout_id = "pause"
	pause_button.icon = Assets.ui_icon("pause")
	pause_button.pressed.connect(func(): Events.pause_requested.emit())
	_root.add_child(pause_button)


func _build_touch_controls() -> void:
	joystick = TouchJoystick.new()
	joystick.name = "Joystick"
	joystick.layout_id = "joystick"
	_root.add_child(joystick)

	action_button = TouchButton.new()
	action_button.name = "Action"
	action_button.layout_id = "action"
	action_button.action = InputActions.INTERACT
	action_button.accent = UITheme.TEAL
	action_button.enabled = false
	_root.add_child(action_button)

	run_button = TouchButton.new()
	run_button.name = "Run"
	run_button.layout_id = "run"
	run_button.action = InputActions.RUN
	run_button.mode = "hold"
	run_button.text = tr("BTN_RUN")
	run_button.icon = Assets.ui_icon("run")
	run_button.accent = Color("b8862f")
	_root.add_child(run_button)

	sneak_button = TouchButton.new()
	sneak_button.name = "Sneak"
	sneak_button.layout_id = "sneak"
	sneak_button.action = InputActions.SNEAK
	sneak_button.text = tr("BTN_SNEAK")
	sneak_button.icon = Assets.ui_icon("sneak")
	sneak_button.accent = Color("6a4a8a")
	_root.add_child(sneak_button)
	_touch = [joystick, action_button, run_button, sneak_button]
	_refresh_action_button()


func _build_prompt() -> void:
	# Keyboard/gamepad prompt, shown when touch controls are hidden.
	_prompt_panel = PanelContainer.new()
	_prompt_panel.visible = false
	_root.add_child(_prompt_panel)
	_prompt_label = UITheme.label("", UITheme.FONT_BODY, UITheme.CREAM)
	_prompt_panel.add_child(_prompt_label)


func _build_edit_overlay() -> void:
	_edit_overlay = PanelContainer.new()
	_edit_overlay.visible = false
	_root.add_child(_edit_overlay)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 16)
	_edit_overlay.add_child(hb)
	hb.add_child(UITheme.label(tr("LAYOUT_EDIT_HINT"), UITheme.FONT_BODY))
	var reset := Button.new()
	reset.text = tr("BTN_RESET")
	reset.pressed.connect(func():
		Settings.reset_layout()
		_layout())
	hb.add_child(reset)
	var done := Button.new()
	done.text = tr("BTN_DONE")
	done.pressed.connect(end_layout_edit)
	hb.add_child(done)


# ---------------------------------------------------------------------------
# Layout
# ---------------------------------------------------------------------------
## Safe-area insets in viewport units: left, top, right, bottom.
func safe_insets() -> Vector4:
	var vp := _root.get_viewport_rect().size
	var win := Vector2(DisplayServer.window_get_size())
	if win.x <= 0 or win.y <= 0:
		return Vector4.ZERO
	var safe := Rect2(DisplayServer.get_display_safe_area())
	var screen := Vector2(DisplayServer.screen_get_size())
	if safe.size.x <= 0 or screen.x <= 0 or not (OS.has_feature("mobile")):
		return Vector4.ZERO
	var k := vp / win
	return Vector4(safe.position.x * k.x, safe.position.y * k.y,
		(screen.x - safe.end.x) * k.x, (screen.y - safe.end.y) * k.y)


func _layout() -> void:
	if not is_inside_tree():
		return
	var vp := _root.get_viewport_rect().size
	var ins := safe_insets()
	var left := MARGIN + ins.x
	var top := MARGIN * 0.75 + ins.y
	var right := MARGIN + ins.z
	var bottom := MARGIN + ins.w
	var tablet := Settings.device_profile() == "tablet"
	var k := float(Settings.get_value("ui/button_scale")) * (0.9 if tablet else 1.0)

	_top_left.position = Vector2(left, top)
	_top_left.reset_size()
	_top_right.reset_size()
	_top_right.position = Vector2(vp.x - right - _top_right.size.x, top)
	pause_button.place(Vector2(_top_right.position.x - 40 * k - 14, top + 34 * k), 32 * k)

	var touch := Settings.touch_controls_visible()
	for c in _touch:
		c.visible = touch
	joystick.zone = Rect2(0, vp.y * 0.35, vp.x * 0.45, vp.y * 0.65)
	joystick.place(Vector2(left + 120 * k, vp.y - bottom - 120 * k), 96 * k)
	var a := Vector2(vp.x - right - 112 * k, vp.y - bottom - 112 * k)
	action_button.place(a, 70 * k)
	run_button.place(a + Vector2(-158, 24) * k, 50 * k)
	sneak_button.place(a + Vector2(-34, -150) * k, 44 * k)

	message_box.custom_minimum_size = Vector2(minf(720, vp.x * 0.6), 0)
	message_box.reset_size()
	message_box.position = Vector2((vp.x - message_box.size.x) / 2.0, vp.y - bottom - message_box.size.y - (20 if touch else 70))
	_place_prompt()
	_edit_overlay.reset_size()
	_edit_overlay.position = Vector2((vp.x - _edit_overlay.size.x) / 2.0, vp.y * 0.42)


func _place_prompt() -> void:
	var vp := _root.get_viewport_rect().size
	_prompt_panel.reset_size()
	_prompt_panel.position = Vector2((vp.x - _prompt_panel.size.x) / 2.0, vp.y - _prompt_panel.size.y - 40)


# ---------------------------------------------------------------------------
# Signal handlers
# ---------------------------------------------------------------------------
func _on_vitals(v: Dictionary) -> void:
	_health.value = float(v["health"]) / float(v["health_max"])
	_stamina.value = float(v["stamina"]) / float(v["stamina_max"])
	_stamina.warning = bool(v["exhausted"])


func _on_objective(text: String) -> void:
	_objective.text = ("▸ " + text) if text != "" else ""
	_objective.visible = text != ""


func _on_money(amount: int) -> void:
	_money_label.text = "$%d" % amount


func _update_clock() -> void:
	_day_label.text = tr(GameClock.weekday_key())
	_clock_label.text = GameClock.time_string()


func _on_prompt(prompt: Dictionary) -> void:
	_prompt = prompt
	_refresh_action_button()
	var show_text := not prompt.is_empty() and not Settings.touch_controls_visible()
	_prompt_panel.visible = show_text
	if show_text:
		_prompt_label.text = "[E]  " + str(prompt["text"])
		_place_prompt()


func _refresh_action_button() -> void:
	if _prompt.is_empty():
		action_button.enabled = false
		action_button.set_content("", Assets.ui_icon("hand"))
	else:
		action_button.enabled = true
		action_button.set_content(str(_prompt["text"]), Assets.ui_icon(str(_prompt.get("icon", "hand"))))


func _on_mode(mode: String) -> void:
	sneak_button.active = mode == "sneak"
	sneak_button.queue_redraw()
	if mode == "sit":
		action_button.enabled = true
		action_button.set_content(tr("PROMPT_STAND"), Assets.ui_icon("sit"))
	elif mode == "walk" or mode == "run" or mode == "sneak":
		_refresh_action_button()


func _on_settings_changed() -> void:
	_root.theme = UITheme.build(Settings.get_value("ui/text_scale"))
	run_button.text = tr("BTN_RUN")
	sneak_button.text = tr("BTN_SNEAK")
	_update_clock()
	_layout.call_deferred()


# ---------------------------------------------------------------------------
# Layout editing
# ---------------------------------------------------------------------------
func begin_layout_edit() -> void:
	for c in _touch:
		c.visible = true
		c.set_editing(true)
	_edit_overlay.visible = true
	_layout()


func end_layout_edit() -> void:
	for c in _touch:
		c.set_editing(false)
	_edit_overlay.visible = false
	_layout()
	layout_edit_finished.emit()


func is_editing_layout() -> bool:
	return _edit_overlay.visible
