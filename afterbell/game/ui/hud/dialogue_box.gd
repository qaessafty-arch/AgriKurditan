class_name DialogueBox
extends Control
## Story lines at the bottom of the screen: speaker, text revealed letter
## by letter, then a tap (or INTERACT / ATTACK / JUMP) for the next line.
## Gameplay waits on `finished`.

signal finished

const CHARS_PER_S := 55.0
const SPEAKER_COLORS := {"Wren": "6fd6ff", "Marsh": "e0b35a", "Teo": "8fc05a", "The Curator": "e0b35a"}

var lines: Array = []
var index := -1
var _shown := 0.0
var _panel: PanelContainer
var _speaker: Label
var _text: Label
var _hint: Label
var _cooldown := 0.0


func _init() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP


func _ready() -> void:
	_panel = PanelContainer.new()
	_panel.add_theme_stylebox_override("panel", UITheme.panel_box())
	_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	_panel.add_child(v)
	_speaker = UITheme.label("", 20, UITheme.MUSTARD)
	v.add_child(_speaker)
	_text = UITheme.label("", 22, UITheme.CREAM)
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(_text)
	_hint = UITheme.label("tap to continue", 14, UITheme.MUTED)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	v.add_child(_hint)


func place(sr: Rect2, portrait: bool) -> void:
	var w := minf(sr.size.x - 40, 900)
	var h := 190.0 if portrait else 160.0
	position = Vector2(sr.get_center().x - w * 0.5, (sr.position.y + sr.size.y * 0.5) if portrait else sr.end.y - h - 24)
	size = Vector2(w, h)


func is_open() -> bool:
	return visible


func play(p_lines: Array) -> void:
	lines = p_lines
	index = -1
	visible = true
	_next()


func _next() -> void:
	index += 1
	if index >= lines.size():
		visible = false
		lines = []
		finished.emit()
		return
	var l: Array = lines[index]
	_speaker.text = String(l[0])
	_speaker.add_theme_color_override("font_color", Color(SPEAKER_COLORS.get(String(l[0]), "d9c9ff")))
	_text.text = String(l[1])
	_text.visible_characters = 0
	_shown = 0.0
	_cooldown = 0.15
	Sfx.play_ui(&"dialogue_blip", -12.0)


func advance() -> void:
	if not visible or _cooldown > 0.0:
		return
	if _text.visible_characters >= 0 and _text.visible_characters < _text.text.length():
		_text.visible_characters = -1
		return
	_next()


func _process(delta: float) -> void:
	if not visible:
		return
	_cooldown -= delta
	if _text.visible_characters >= 0:
		_shown += delta * CHARS_PER_S
		_text.visible_characters = int(_shown)
		if _text.visible_characters >= _text.text.length():
			_text.visible_characters = -1


func _gui_input(event: InputEvent) -> void:
	if (event is InputEventScreenTouch and event.pressed) or (event is InputEventMouseButton and event.pressed):
		advance()
		accept_event()


func _input(event: InputEvent) -> void:
	if not visible:
		return
	for a in [InputActions.INTERACT, InputActions.ATTACK, InputActions.JUMP]:
		if event.is_action_pressed(a):
			advance()
			get_viewport().set_input_as_handled()
			return
