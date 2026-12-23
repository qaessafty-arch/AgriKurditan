class_name PanelHeader
extends HBoxContainer
## The top of every menu page: its title and the way back, the same
## everywhere. Extra words (a count, points) go between the two.

var back: UIButton


func _init(title_text: String, on_back: Callable, back_text := "Back") -> void:
	add_theme_constant_override("separation", 16)
	var title := UITheme.label(title_text, UITheme.FONT_TITLE)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(title)
	back = UIButton.new(back_text)
	back.custom_minimum_size = Vector2(150, 60)
	back.pressed.connect(on_back)
	add_child(back)


## A small line beside the title.
func note() -> Label:
	var l := UITheme.label("", UITheme.FONT_SMALL, UITheme.MUTED)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(l)
	move_child(l, 1)
	return l
