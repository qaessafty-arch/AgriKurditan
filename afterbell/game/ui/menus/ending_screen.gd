class_name EndingScreen
extends CanvasLayer
## After Chapter Twelve: the epilogue and a slow credit roll.

signal finished

const EPILOGUE := [
	"The Afterbell rang once, backwards, and ten old worlds remembered how to move.",
	"In the Cedar Forest the heroes finally came, and the guardian met them as the tablets say. On Crete the bronze giant walked his shore again, and the sun over the western sands went down for the first time in two hundred years.",
	"Snow melted in the Frost Reach. The Simurgh flew. The year turned at the standing stones, the blossoms landed, the rain came to the East, and in the House of Bats two brothers walked out into a sunrise.",
	"Koschei's story ended the way every child knew it would. Teo says he looked relieved.",
	"Professor Marsh did not come back through the First Gate. She stayed to read the archive aloud, so that every tale in it could be told again. Wren keeps her chalk in a jar on the windowsill of the north tower.",
	"Wexmoor Academy rings its bells at the wrong times now. Everyone agrees it is an improvement.",
]


func _ready() -> void:
	layer = 40
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.theme = UITheme.build(Settings.get_value("ui/text_scale"))
	add_child(root)
	var bg := ColorRect.new()
	bg.color = Color(0.02, 0.02, 0.035)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(bg)
	var w := minf(860, root.get_viewport_rect().size.x - 60)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 26)
	v.custom_minimum_size = Vector2(w, 0)
	v.position = Vector2((root.get_viewport_rect().size.x - w) * 0.5, root.get_viewport_rect().size.y)
	root.add_child(v)
	var t := UITheme.label("null-mythology", 64, UITheme.MUSTARD)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	for line in EPILOGUE:
		var l := UITheme.label(line, UITheme.FONT_BODY, UITheme.CREAM)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.custom_minimum_size = Vector2(w, 0)
		v.add_child(l)
	for entry: Array in TitleScreen.CREDITS:
		var h := UITheme.label(String(entry[0]).to_upper(), UITheme.FONT_SMALL, UITheme.MUSTARD)
		h.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(h)
		var b := UITheme.label(entry[1], UITheme.FONT_SMALL, UITheme.MUTED)
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.custom_minimum_size = Vector2(w, 0)
		v.add_child(b)
	var end := UITheme.label("Thank you for playing.", UITheme.FONT_TITLE, UITheme.CREAM)
	end.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(end)
	var tw := create_tween()
	tw.tween_interval(0.1)
	tw.tween_callback(func() -> void:
		var travel := root.get_viewport_rect().size.y * 0.5 + v.size.y
		var roll := create_tween()
		roll.tween_property(v, "position:y", v.position.y - travel, travel / 45.0)
		roll.tween_interval(2.0)
		roll.tween_callback(func() -> void: finished.emit()))
	Sfx.play_ui(&"toll", -4.0)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(InputActions.PAUSE) or event.is_action_pressed(InputActions.INTERACT) or event.is_action_pressed(&"ui_accept"):
		finished.emit()
		get_viewport().set_input_as_handled()
