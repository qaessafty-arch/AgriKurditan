class_name Motif
extends Control
## A thin row of stepped diamonds between two hairlines: the plainest figure
## of woven work, used by itself as a border. It stands for nothing more and
## is never drawn large.

var col := UITheme.GOLD
var side := 9.0


func _init(tall := 9.0, tint := UITheme.GOLD) -> void:
	side = tall
	col = tint
	custom_minimum_size = Vector2(0, tall)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var mid := size.y * 0.5
	var h := side * 0.5
	var step := side * 2.2
	var n := int(size.x / step)
	draw_line(Vector2(0, mid), Vector2(size.x, mid), Color(col, 0.18), 1.0)
	if n < 1:
		return
	# a run in the middle, thinning out to either side
	for i in n:
		var x := size.x * 0.5 + (i - (n - 1) * 0.5) * step
		var k := clampf(1.0 - absf(x / size.x - 0.5) * 2.2, 0.0, 1.0)
		if k <= 0.02:
			continue
		var c := Vector2(x, mid)
		draw_colored_polygon(PackedVector2Array([c + Vector2(0, -h), c + Vector2(h, 0), c + Vector2(0, h), c + Vector2(-h, 0)]), Color(col, 0.55 * k))
		draw_colored_polygon(PackedVector2Array([c + Vector2(0, -h * 0.4), c + Vector2(h * 0.4, 0), c + Vector2(0, h * 0.4), c + Vector2(-h * 0.4, 0)]), Color(UITheme.INK, 0.9 * k))
