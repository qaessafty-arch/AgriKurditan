class_name ReputationRow
extends VBoxContainer
## One of the commander's five values: its name, the number, a bar, and under
## it the reasons it moved. With `from`, the bar shows the change too.


## The bar: what stands, and in a second colour what was won or lost.
class Meter extends Control:
	var now := 0.0
	var was := 0.0

	func _init(p_now: int, p_was: int) -> void:
		now = p_now / float(Reputation.MOST)
		was = p_was / float(Reputation.MOST)
		custom_minimum_size = Vector2(120, 10)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), UITheme.PANEL_HOVER)
		draw_rect(Rect2(0, 0, size.x * minf(now, was), size.y), UITheme.TEXT)
		if not is_equal_approx(now, was):
			draw_rect(Rect2(size.x * minf(now, was), 0, size.x * absf(now - was), size.y), UITheme.ACCENT if now > was else UITheme.RED)


## `entries`: the changes to tell, oldest first. `from` < 0: no change shown.
func _init(rep: Reputation, value: String, from := -1, entries: Array = [], about := "") -> void:
	add_theme_constant_override("separation", 4)
	var now := rep.of(value)
	var was := now if from < 0 else from
	var top := HBoxContainer.new()
	add_child(top)
	var title := UITheme.label(Reputation.NAMES[value], UITheme.FONT_BODY)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(title)
	# in words as well as colour: "+8", "-3"
	top.add_child(UITheme.label(str(now) if now == was else "%d to %d  (%+d)" % [was, now, now - was], UITheme.FONT_BODY,
		UITheme.TEXT if now == was else (UITheme.INFO if now > was else UITheme.WARN)))
	add_child(Meter.new(now, was))
	if about != "":
		_line(about, UITheme.MUTED)
	for e: Dictionary in entries:
		_line("%+d  %s" % [e.by, e.why], UITheme.TEXT)


func _line(text: String, col: Color) -> void:
	var l := UITheme.label(text, UITheme.FONT_SMALL, col)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(l)
