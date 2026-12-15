class_name TouchButton
extends TouchControl
## A round multitouch button that drives an InputMap action.
##
## mode "hold": the action is held while the finger is down (RUN).
## mode "tap": the action is pressed once on touch (INTERACT, SNEAK).
## The label and icon can change at runtime (contextual action button).

signal pressed
signal released

@export var action: StringName = &""
@export var mode: String = "tap"
@export var text: String = ""
@export var icon: Texture2D
## Name of an Icons entry; drawn when `icon` is not set.
var icon_name := ""
@export var accent := Color("2f7f7a")
var active := false          # visual "on" state (e.g. sprint toggled)
var enabled := true
var cooldown := 0.0          # 0..1 remaining, drawn as a ring sweep
var dimmed := false          # usable but not affordable (e.g. low energy)
## The primary button (STRIKE) is filled with its accent; the rest are
## dark glass discs with an accent rim, so the eye finds the main action.
var primary := false
var _finger := -1
var _font: Font


func _ready() -> void:
	_font = get_theme_default_font()


func _touch_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var t := event as InputEventScreenTouch
		if t.pressed and _finger == -1 and enabled and hit(t.position):
			_finger = t.index
			_down()
			get_viewport().set_input_as_handled()
		elif not t.pressed and t.index == _finger:
			_finger = -1
			_up()
			get_viewport().set_input_as_handled()


func _down() -> void:
	Events.haptic_requested.emit("light")
	pressed.emit()
	if action != &"":
		if mode == "hold":
			Input.action_press(action)
		else:
			_push_action(true)
	queue_redraw()


func _up() -> void:
	released.emit()
	if action != &"":
		if mode == "hold":
			Input.action_release(action)
		else:
			_push_action(false)
	queue_redraw()


## Tap actions are delivered as InputEventAction through this viewport, so
## gameplay code receives them in _unhandled_input exactly like a key press.
## Deferred, because we are inside another event's dispatch here.
func _push_action(is_pressed: bool) -> void:
	var ev := InputEventAction.new()
	ev.action = action
	ev.pressed = is_pressed
	get_viewport().push_input.call_deferred(ev)


func is_held() -> bool:
	return _finger != -1


func set_content(new_text: String, new_icon: Texture2D) -> void:
	text = new_text
	icon = new_icon
	queue_redraw()


## Label size: follows the text-size setting, then shrinks until the label
## fits inside the circle (long power names at 130 % text size).
func label_font_size() -> int:
	var has_icon := icon != null or icon_name != ""
	var fs := int(clampf(radius * (0.24 if has_icon else 0.3), 12, 26) * float(Settings.get_value("ui/text_scale")))
	var max_w := radius * (1.55 if has_icon else 1.75)
	while fs > 10 and _font and _font.get_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, -1, fs).x > max_w:
		fs -= 1
	return fs


func _on_editing_changed() -> void:
	if _finger != -1:
		_finger = -1
		_up()


func _notification(what: int) -> void:
	if (what == NOTIFICATION_VISIBILITY_CHANGED and not is_visible_in_tree()) or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		if _finger != -1:
			_finger = -1
			_up()


func _draw() -> void:
	var c := size / 2.0
	var held := _finger != -1
	# pressed buttons sink a little; the hit area does not change
	var r := radius * (0.93 if held else 1.0)
	var rim := accent.lightened(0.25)
	var bg := Color(0.05, 0.05, 0.07, 0.5)
	if primary:
		bg = Color(accent.darkened(0.3), 0.78)
	if active:
		bg = Color(accent.darkened(0.1), 0.8)
	if held:
		bg = Color(accent.lightened(0.1), 0.92)
	if not enabled:
		bg = Color(0.05, 0.05, 0.07, 0.25)
	if dimmed and not held:
		bg = Color(bg, bg.a * 0.6)
	# soft drop shadow, glass body, a faint top highlight
	draw_circle(c + Vector2(0, 3), r + 1.5, Color(0, 0, 0, 0.22))
	draw_circle(c, r, bg)
	draw_circle(c - Vector2(0, r * 0.18), r * 0.78, Color(1, 1, 1, 0.05 if not held else 0.1))
	if cooldown > 0.0:
		draw_circle(c, r, Color(0, 0, 0, 0.35))
		draw_arc(c, r - 4.0, -PI * 0.5, -PI * 0.5 + TAU * cooldown, 48, Color(UITheme.CYAN, 0.9), 5.0, true)
	var ring_a := 0.85 if enabled and not dimmed else 0.3
	draw_arc(c, r - 1.0, 0, TAU, 64, Color(rim, ring_a), 3.0 if (primary or active) else 2.0, true)
	draw_arc(c, r + 1.0, 0, TAU, 64, Color(0, 0, 0, 0.35), 1.5, true)
	var alpha := (1.0 if enabled else 0.4) * (0.55 if (cooldown > 0.0 or dimmed) else 1.0)
	var tex := icon
	if tex == null and icon_name != "":
		tex = Icons.tex(icon_name, int(radius * 1.2))
	# With an icon, the label is optional (Settings > Controls > Button labels).
	var show_text := text != "" and (tex == null or bool(Settings.get_value("ui/button_labels")))
	if tex:
		var isz := r * (0.86 if not show_text else 0.6)
		var icon_y := c.y - isz / 2.0 - (r * 0.2 if show_text else 0.0)
		draw_texture_rect(tex, Rect2(c.x - isz / 2.0, icon_y, isz, isz), false, Color(1, 1, 1, alpha))
	if show_text:
		var fs := label_font_size()
		var tw := _font.get_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, -1, fs).x
		var ty := c.y + (r * 0.64 if tex else fs * 0.35)
		draw_string_outline(_font, Vector2(c.x - tw / 2.0, ty), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 4, Color(0, 0, 0, 0.6 * alpha))
		draw_string(_font, Vector2(c.x - tw / 2.0, ty), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(UITheme.CREAM, alpha))
	_draw_edit_frame()
