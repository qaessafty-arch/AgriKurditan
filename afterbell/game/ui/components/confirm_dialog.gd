class_name ConfirmDialog
extends PanelContainer
## A modal question with two answers. The safe answer (cancel) has focus by
## default, so pressing Enter or A on a controller never erases anything by
## accident. The dialog does not decide anything itself: it emits.
## Where both answers lead on (Continue or Start again), `with_back` adds the
## way out: a Back button, and Escape, a gamepad's B or a phone's own Back.

signal confirmed
signal cancelled
signal closed                  ## left without an answer (with_back)

var _cancel: UIButton
var _confirm: UIButton
var _back: UIButton
var _box: VBoxContainer
var _row: HBoxContainer


func setup(title_text: String, message: String, confirm_text: String, cancel_text: String, destructive := false) -> void:
	var sb := UITheme.panel_box(UITheme.SURFACE)
	sb.set_content_margin_all(28)
	add_theme_stylebox_override("panel", sb)
	custom_minimum_size = Vector2(560, 0)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 16)
	add_child(box)
	_box = box
	box.add_child(UITheme.label(title_text, UITheme.FONT_TITLE))
	var body := UITheme.label(message, UITheme.FONT_BODY, UITheme.TEXT)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(body)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	box.add_child(row)
	_row = row
	_cancel = UIButton.new(cancel_text, UIButton.Variant.PRIMARY)
	_cancel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_cancel.pressed.connect(cancel)
	row.add_child(_cancel)
	_confirm = UIButton.new(confirm_text, UIButton.Variant.SECONDARY)
	_confirm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if destructive:
		_confirm.add_theme_color_override("font_color", UITheme.RED)
	_confirm.pressed.connect(confirm)
	row.add_child(_confirm)


## A third way: out of the question, nothing done. The answers stand well
## apart, so a thumb does not start again by mistake.
func with_back() -> ConfirmDialog:
	_box.add_theme_constant_override("separation", 28)
	_row.add_theme_constant_override("separation", 40)
	_back = UIButton.new("Back")
	_back.pressed.connect(back)
	_box.add_child(_back)
	return self


func back() -> void:
	closed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if _back and is_visible_in_tree() and event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		back()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and _back and is_visible_in_tree():
		back()


func focus_default() -> void:
	_cancel.grab_focus.call_deferred()


func confirm() -> void:
	confirmed.emit()


func cancel() -> void:
	cancelled.emit()
