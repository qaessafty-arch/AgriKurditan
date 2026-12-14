class_name MessageBox
extends PanelContainer
## Readable text panel for notices, signs and hints. Tap anywhere or press
## INTERACT to close. While open the game world keeps running but the player
## is held in place (the world listens to message_requested/message_closed).

var _title: Label
var _body: Label
var _hint: Label
var _opened_at := 0


func _ready() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	add_child(vb)
	_title = UITheme.label("", UITheme.FONT_TITLE - 6, UITheme.MUSTARD)
	_body = UITheme.label("", UITheme.FONT_BODY)
	_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hint = UITheme.label(tr("HINT_TAP_TO_CLOSE"), UITheme.FONT_SMALL, UITheme.MUTED)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	vb.add_child(_title)
	vb.add_child(_body)
	vb.add_child(_hint)
	Events.message_requested.connect(show_message)


func show_message(title: String, body: String) -> void:
	_title.text = title
	_title.visible = title != ""
	_body.text = body
	visible = true
	_opened_at = Time.get_ticks_msec()


func close() -> void:
	if visible:
		visible = false
		Events.message_closed.emit()


func _input(event: InputEvent) -> void:
	if not visible or Time.get_ticks_msec() - _opened_at < 250:
		return
	var tap := event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed
	if tap or event.is_action_pressed(InputActions.INTERACT):
		close()
		get_viewport().set_input_as_handled()
