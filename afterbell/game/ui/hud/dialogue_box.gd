class_name DialogueBox
extends Control
## Story lines at the bottom of the screen: speaker, text revealed letter
## by letter, then a tap (or INTERACT / ATTACK / JUMP) for the next line.
## Gameplay waits on `finished`.
##
## A line is [speaker, text], or a choice:
##   {"speaker": s, "text": t, "choices": [{"id": "spare", "text": "...",
##    "then": [lines...], "effects": {...}}, ...]}
## The player picks one; its `then` lines play next and `chose` fires with
## the option (DialogueEffects applies its effects). `picked` keeps every
## choice id made in this conversation, in order.

signal finished
signal chose(option: Dictionary)

var picked: Array[String] = []
var _choices: VBoxContainer
var _choice_lines := 0

const CHARS_PER_S := 55.0
const SPEAKER_COLORS := {"Wren": "6fd6ff", "Marsh": "e0b35a", "Teo": "8fc05a", "The Curator": "e86a5a"}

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
	_speaker = UITheme.label("", 20, UITheme.ACCENT)
	v.add_child(_speaker)
	_text = UITheme.label("", 22, UITheme.TEXT)
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(_text)
	_choices = VBoxContainer.new()
	_choices.add_theme_constant_override("separation", 6)
	_choices.visible = false
	v.add_child(_choices)
	_hint = UITheme.label("tap to continue", UITheme.FONT_SMALL, UITheme.MUTED)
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
	if has_choices():
		_close_choices()
	lines = p_lines.duplicate()
	index = -1
	picked = []
	visible = true
	_next()


func has_choices() -> bool:
	return _choices != null and _choices.visible


## Picks option `i` of the open choice (touch, gamepad and tests).
func pick(i: int) -> void:
	if not has_choices():
		return
	var l: Dictionary = lines[index]
	var opts: Array = l.choices
	if i < 0 or i >= opts.size():
		return
	var opt: Dictionary = opts[i]
	picked.append(String(opt.get("id", str(i))))
	var then: Array = opt.get("then", [])
	for k in then.size():
		lines.insert(index + 1 + k, then[k])
	_close_choices()
	chose.emit(opt)
	_next()


func _close_choices() -> void:
	for c in _choices.get_children():
		c.queue_free()
	_choices.visible = false
	_hint.visible = true
	if _choice_lines > 0:
		position.y += 58.0 * _choice_lines
		size.y -= 58.0 * _choice_lines
		_choice_lines = 0


func _open_choices(opts: Array) -> void:
	_choices.visible = true
	_hint.visible = false
	for i in opts.size():
		var b := UIButton.new(String((opts[i] as Dictionary).get("text", "...")), UIButton.Variant.SECONDARY)
		b.custom_minimum_size.y = 52
		b.pressed.connect(pick.bind(i))
		_choices.add_child(b)
	_choice_lines = opts.size()
	position.y -= 58.0 * _choice_lines
	size.y += 58.0 * _choice_lines
	(_choices.get_child(0) as Button).grab_focus.call_deferred()


func _next() -> void:
	index += 1
	if index >= lines.size():
		visible = false
		lines = []
		finished.emit()
		return
	var speaker := ""
	var text := ""
	if lines[index] is Dictionary:
		var d: Dictionary = lines[index]
		speaker = String(d.get("speaker", ""))
		text = String(d.get("text", ""))
		if not (d.get("choices", []) as Array).is_empty():
			_open_choices(d.choices)
	else:
		var l: Array = lines[index]
		speaker = String(l[0])
		text = String(l[1])
	_speaker.text = speaker if speaker != "" else "Wren"
	_speaker.add_theme_color_override("font_color", Color(SPEAKER_COLORS[_speaker.text]) if SPEAKER_COLORS.has(_speaker.text) else UITheme.ACCENT)
	_text.text = text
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
	if has_choices():
		return   # a choice must be picked, not skipped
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
	if not visible or has_choices():
		return
	for a in [InputActions.INTERACT, InputActions.ATTACK, InputActions.JUMP]:
		if event.is_action_pressed(a):
			advance()
			get_viewport().set_input_as_handled()
			return
