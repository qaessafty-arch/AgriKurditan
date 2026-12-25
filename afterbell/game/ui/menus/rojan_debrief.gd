class_name RojanDebrief
extends CanvasLayer
## After a mission: each of the five values that moved, from what to what,
## with every reason under it. The world waits (Rojan alone only).

signal closed

var title := ""
var rep: Reputation
var go_on: UIButton
var rows: VBoxContainer
var _was_paused := false


func setup(p_title: String, p_rep: Reputation) -> RojanDebrief:
	title = p_title
	rep = p_rep
	name = "Debrief"
	return self


func _ready() -> void:
	layer = 28
	process_mode = Node.PROCESS_MODE_ALWAYS
	_was_paused = get_tree().paused
	get_tree().paused = true
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.theme = UITheme.build(Settings.get_value("ui/text_scale"))
	add_child(root)
	root.add_child(UITheme.dim(0.8))
	var sr := Screen.safe_rect()
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UITheme.panel_box(UITheme.SURFACE))
	var wide := minf(sr.size.x - 40.0, 760.0)
	var high := minf(sr.size.y - 40.0, 660.0)
	panel.position = sr.get_center() - Vector2(wide, high) * 0.5
	panel.size = Vector2(wide, high)
	root.add_child(panel)
	var all := VBoxContainer.new()
	all.add_theme_constant_override("separation", 12)
	panel.add_child(all)
	all.add_child(UITheme.heading("Debrief"))
	var head := UITheme.label(title, UITheme.FONT_TITLE)
	head.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	all.add_child(head)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	all.add_child(scroll)
	rows = VBoxContainer.new()
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rows.add_theme_constant_override("separation", 14)
	scroll.add_child(rows)
	var entries := rep.unshown()
	for v in Reputation.VALUES:
		var mine := entries.filter(func(e: Dictionary) -> bool: return e.value == v)
		if not mine.is_empty():
			rows.add_child(ReputationRow.new(rep, v, rep.before(v, entries), mine))
	go_on = UIButton.new("Continue", UIButton.Variant.PRIMARY)
	go_on.pressed.connect(close)
	all.add_child(go_on)
	go_on.grab_focus.call_deferred()


func close() -> void:
	if is_queued_for_deletion():
		return
	get_tree().paused = _was_paused
	closed.emit()
	queue_free()


## Left with the map while open: the next screen must not start paused.
func _exit_tree() -> void:
	if not is_queued_for_deletion():
		get_tree().paused = _was_paused


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(InputActions.PAUSE):
		close()
		get_viewport().set_input_as_handled()
