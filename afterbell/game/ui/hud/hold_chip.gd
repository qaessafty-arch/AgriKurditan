class_name HoldChip
extends Control
## The way the gun is held, in a word beside its card (Rojan), and on a touch
## screen the card itself as a control: a tap on the word changes the hold, a
## tap on the card takes out the gun before this one, a swipe along it the
## next or the one before.

const SIZE := Vector2(118, 40)
const SWIPE := 40.0

var hud: HUD
var firearm: PlayerFirearm
var _finger := -1
var _from := Vector2.ZERO
var _font: Font


func setup(p_hud: HUD, p_firearm: PlayerFirearm) -> HoldChip:
	hud = p_hud
	firearm = p_firearm
	name = "HoldChip"
	return self


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE     # touches: _input, like the minimap
	size = SIZE
	_font = get_theme_default_font()
	firearm.handling.changed.connect(func(_s: String) -> void: queue_redraw())


func _process(_delta: float) -> void:
	var card := hud.weapon_card
	visible = card.is_visible_in_tree()
	modulate.a = card.modulate.a      # it belongs to the card, and goes with it
	if not visible:
		return
	var r := Rect2(card.position, WeaponCard.SIZE * card.scale)
	var low := r.position.y > Screen.safe_rect().get_center().y
	position = r.position + (Vector2(0.0, -SIZE.y - 6.0) if low else Vector2(r.size.x + 8.0, 0.0))


func word() -> String:
	return str(Handling.STYLES[firearm.handling.style].name)


func _draw() -> void:
	draw_style_box(HudStyle.plate(), Rect2(Vector2.ZERO, SIZE))
	var own := firearm.handling.chosen != Handling.NATURAL
	draw_string(_font, Vector2(0, 26), Lang.words(word()), HORIZONTAL_ALIGNMENT_CENTER, SIZE.x, 16, HudStyle.SOFT if own else HudStyle.MUTED)


func _input(event: InputEvent) -> void:
	var t := event as InputEventScreenTouch
	if t == null or not is_visible_in_tree() or not firearm.player.input_enabled:
		return
	var at := get_canvas_transform().affine_inverse() * t.position
	var card := Rect2(hud.weapon_card.global_position, WeaponCard.SIZE * hud.weapon_card.scale)
	if t.pressed:
		if get_global_rect().grow(4.0).has_point(at):
			firearm.change_hold()
			get_viewport().set_input_as_handled()
		elif card.has_point(at) and _finger == -1:
			_finger = t.index
			_from = at
			get_viewport().set_input_as_handled()
	elif t.index == _finger:
		_finger = -1
		get_viewport().set_input_as_handled()
		if absf(at.x - _from.x) >= SWIPE:
			firearm.swap_next(1 if at.x < _from.x else -1)
		elif at.distance_to(_from) < 16.0:
			firearm.swap_last()
