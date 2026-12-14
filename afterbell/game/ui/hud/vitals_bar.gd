class_name VitalsBar
extends Control
## Health, stamina and energy as three slim bars with a trailing "recent
## loss" segment, so damage and spending read at a glance on a phone.

const MAX := 100.0

var health := MAX
var stamina := MAX
var energy := MAX
var _trail := [MAX, MAX, MAX]


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func set_values(h: float, s: float, e: float) -> void:
	for i in 3:
		var v: float = [h, s, e][i]
		if v > _trail[i]:
			_trail[i] = v
	health = h
	stamina = s
	energy = e
	queue_redraw()


func _process(delta: float) -> void:
	var vals := [health, stamina, energy]
	var changed := false
	for i in 3:
		if _trail[i] > vals[i]:
			_trail[i] = maxf(vals[i], _trail[i] - 60.0 * delta)
			changed = true
	if changed:
		queue_redraw()


func _draw() -> void:
	var rows := [[health, UITheme.HEALTH, 14.0], [stamina, UITheme.STAMINA, 10.0], [energy, UITheme.ENERGY, 10.0]]
	var y := 4.0
	var w := size.x
	for i in 3:
		var v: float = rows[i][0]
		var col: Color = rows[i][1]
		var h: float = rows[i][2]
		var r := Rect2(0, y, w, h)
		draw_rect(r.grow(2.0), Color(0, 0, 0, 0.45))
		draw_rect(r, Color(1, 1, 1, 0.08))
		draw_rect(Rect2(0, y, w * _trail[i] / MAX, h), Color(1, 1, 1, 0.45))
		var c := col
		if i == 1 and v < 18.0:
			c = col.lerp(UITheme.RED, 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.012))
		draw_rect(Rect2(0, y, w * v / MAX, h), c)
		y += h + 8.0
