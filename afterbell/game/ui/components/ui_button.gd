class_name UIButton
extends Button
## The one button style for menus. Primary marks the main action of a screen
## (only one per screen); secondary is everything else. Pressed, hover, focus
## and disabled states come from UITheme.

enum Variant { PRIMARY, SECONDARY }

var variant: Variant = Variant.SECONDARY


func _init(label_text := "", kind: Variant = Variant.SECONDARY) -> void:
	text = label_text
	variant = kind
	custom_minimum_size = Vector2(0, 72)
	focus_mode = Control.FOCUS_ALL
	alignment = HORIZONTAL_ALIGNMENT_CENTER
	if kind == Variant.PRIMARY:
		var fill := UITheme.panel_box(UITheme.ACCENT_DEEP, UITheme.RADIUS_SMALL)
		var lit := fill.duplicate() as StyleBoxFlat
		lit.bg_color = UITheme.ACCENT_DEEP.lightened(0.12)
		var down := fill.duplicate() as StyleBoxFlat
		down.bg_color = UITheme.ACCENT_DEEP.darkened(0.2)
		add_theme_stylebox_override("normal", fill)
		add_theme_stylebox_override("hover", lit)
		add_theme_stylebox_override("pressed", down)
		add_theme_stylebox_override("hover_pressed", down)
	var col := UITheme.TEXT
	add_theme_color_override("font_color", col)
	add_theme_color_override("font_hover_color", Color.WHITE)
	add_theme_color_override("font_focus_color", Color.WHITE)
	add_theme_color_override("font_pressed_color", Color.WHITE)
	add_theme_color_override("font_hover_pressed_color", Color.WHITE)
	add_theme_color_override("font_disabled_color", Color(UITheme.TEXT, 0.35))


## A menu row: the icon and the words from the left edge, so a column of
## them reads as a list. Used by the title and the pause menu alike.
func with_icon(icon_id: String) -> UIButton:
	icon = Icons.tex(icon_id, int(28 * float(Settings.get_value("ui/text_scale"))))
	add_theme_constant_override("h_separation", 14)
	alignment = HORIZONTAL_ALIGNMENT_LEFT
	return self


## One of a set to choose from: the chosen one keeps the pressed look (a
## golden ground); the others stay readable instead of looking disabled.
func set_chosen(on: bool) -> void:
	toggle_mode = true
	set_pressed_no_signal(on)
