class_name TouchButton
extends TouchControl
## A round multitouch button that drives an InputMap action.
##
## mode "hold": the action is held while the finger is down (RUN).
## mode "tap": the action is pressed once on touch (INTERACT, SNEAK).
## The icon can change at runtime (contextual action button).
##
## Stage 2 look: every button is the same flat dark disc with a thin white
## rim and a white line icon; only the primary button is filled, with
## HudStyle.OLIVE_DEEP. `text` is the action's name (FLY, DIVE, TALK...): it is
## kept for tests and accessibility, and drawn only when the player turns on
## Settings > Accessibility > Action names on buttons. No highlights, glows or gradients.

## The disc is drawn smaller than what the thumb may hit (TouchControl.hit),
## so the screen is freer and nothing is harder to press.
const DRAWN := 0.88
const DRAWN_FIRST := 0.8

signal pressed
signal released
## The finger holding the button moved (a fire button also aims).
signal dragged(relative: Vector2)

@export var action: StringName = &""
@export var mode: String = "tap"
@export var text: String = ""
@export var icon: Texture2D
## Name of an Icons entry; drawn when `icon` is not set.
var icon_name := ""
## A short count shown in a chip on the rim (potions left); not a label.
var badge := ""
## 0..1 progress of a held press, a gold sweep.
var progress := 0.0
var active := false          # visual "on" state (e.g. sprint toggled)
var enabled := true
var cooldown := 0.0          # 0..1 remaining, drawn as a ring sweep
var dimmed := false          # usable but not affordable (e.g. low energy)
## The primary button (STRIKE) is the only filled one, so the eye finds the
## main action.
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
	elif event is InputEventScreenDrag and (event as InputEventScreenDrag).index == _finger and _finger != -1:
		dragged.emit((event as InputEventScreenDrag).relative)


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
	while fs > 10 and _font and _font.get_string_size(Lang.words(text), HORIZONTAL_ALIGNMENT_CENTER, -1, fs).x > max_w:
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


## The body colour for the current state (public for tests).
func body_color() -> Color:
	var held := _finger != -1
	var fill := Color(HudStyle.OLIVE_DEEP, 0.88) if primary else Color(HudStyle.CHARCOAL, 0.5)
	if held:
		fill = Color(fill.lightened(0.18), minf(1.0, fill.a + 0.2))
	if not enabled:
		fill.a *= 0.5
	elif dimmed and not held:
		fill.a *= 0.6
	return fill


## The rim colour and width: thin white; gold and thicker when toggled on.
func rim() -> Array:
	var on_a := 0.75 if enabled and not dimmed else 0.3
	if active:
		return [Color(HudStyle.GOLD, on_a + 0.15), 3.0]
	if primary:
		return [Color(HudStyle.SOFT, on_a * 0.35), 2.0]
	return [Color(HudStyle.SOFT, on_a * 0.6), 2.0]


func _draw() -> void:
	var c := size / 2.0
	var held := _finger != -1
	# pressed buttons sink a little; the hit area does not change
	var r := radius * (DRAWN_FIRST if primary else DRAWN) * (0.94 if held else 1.0)
	# a flat offset shadow keeps the disc readable over snow and sand
	var shape := DiscBatch.new()
	shape.disc(c + Vector2(0, 2), r, Color(0, 0, 0, 0.16)).disc(c, r, body_color())
	if cooldown > 0.0:
		shape.disc(c, r, Color(0, 0, 0, 0.35)).ring(c, r - 3.5, 4.0, Color(HudStyle.SOFT, 0.85), -PI * 0.5, TAU * cooldown)
	if progress > 0.0:
		shape.ring(c, r - 3.5, 4.0, HudStyle.GOLD, -PI * 0.5, TAU * clampf(progress, 0.0, 1.0))
	var rm := rim()
	shape.ring(c, r - 1.0, rm[1], rm[0]).flush(self)
	var alpha := (1.0 if enabled else 0.4) * (0.55 if (cooldown > 0.0 or dimmed) else 1.0)
	var tex := icon
	if tex == null and icon_name != "":
		tex = Icons.tex(icon_name, int(radius * 1.2))
	# Icon only; the action's name is drawn only when the player asks for it.
	var show_text := text != "" and (tex == null or bool(Settings.get_value("ui/action_names")))
	var ink := Color(HudStyle.SOFT, alpha)
	if tex:
		var isz := r * (0.9 if not show_text else 0.62)
		if primary and not show_text:
			isz = r * 0.8
		var icon_y := c.y - isz / 2.0 - (r * 0.2 if show_text else 0.0)
		draw_texture_rect(tex, Rect2(c.x - isz / 2.0, icon_y, isz, isz), false, ink)
	if show_text:
		var fs := label_font_size()
		var tw := _font.get_string_size(Lang.words(text), HORIZONTAL_ALIGNMENT_CENTER, -1, fs).x
		var ty := c.y + (r * 0.64 if tex else fs * 0.35)
		draw_string_outline(_font, Vector2(c.x - tw / 2.0, ty), Lang.words(text), HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 4, Color(0, 0, 0, 0.6 * alpha))
		draw_string(_font, Vector2(c.x - tw / 2.0, ty), Lang.words(text), HORIZONTAL_ALIGNMENT_LEFT, -1, fs, ink)
	if badge != "" and _font:
		_draw_badge(c, r)
	_draw_edit_frame()


## A small count chip on the upper right of the rim.
func _draw_badge(c: Vector2, r: float) -> void:
	var fs := int(clampf(r * 0.42, 13, 18))
	var said := Lang.figures(badge)
	var tw := _font.get_string_size(said, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var h := fs + 6.0
	var w := maxf(h, tw + 10.0)
	var at := c + Vector2(cos(-PI * 0.25), sin(-PI * 0.25)) * r
	var box := Rect2(at - Vector2(w, h) * 0.5, Vector2(w, h))
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(HudStyle.SOFT, 0.95)
	sb.set_corner_radius_all(int(h * 0.5))
	sb.anti_aliasing = true
	draw_style_box(sb, box)
	draw_string(_font, Vector2(box.get_center().x - tw * 0.5, box.get_center().y + fs * 0.36), said, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, HudStyle.CHARCOAL)
