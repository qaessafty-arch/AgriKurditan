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
	var col := UITheme.MUSTARD if kind == Variant.PRIMARY else UITheme.CREAM
	add_theme_color_override("font_color", col)
	add_theme_color_override("font_hover_color", Color.WHITE)
	add_theme_color_override("font_focus_color", Color.WHITE)
	add_theme_color_override("font_pressed_color", Color.WHITE)
	add_theme_color_override("font_disabled_color", Color(UITheme.CREAM, 0.35))
