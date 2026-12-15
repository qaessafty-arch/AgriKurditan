class_name VitalsBar
extends Control
## The player card: a level medallion ringed by XP progress, then health,
## stamina and energy as rounded bars with a trailing "recent loss" segment,
## so damage and spending read at a glance on a phone.
## Values are fractions 0..1 (as sent by Events.player_vitals_changed).

const MAX := 1.0

var health := MAX
var stamina := MAX
var energy := MAX
var _trail := [MAX, MAX, MAX]
var level := 1
var xp_fraction := 0.0
var _font: Font
const MEDAL_R := 26.0


func _ready() -> void:
	_font = get_theme_default_font()


func set_xp(_xp: int, p_level: int, into: int, span: int) -> void:
	level = p_level
	xp_fraction = clampf(float(into) / maxf(1.0, float(span)), 0.0, 1.0)
	queue_redraw()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func set_values(h: float, s: float, e: float) -> void:
	h = clampf(h, 0.0, MAX)
	s = clampf(s, 0.0, MAX)
	e = clampf(e, 0.0, MAX)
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
			_trail[i] = maxf(vals[i], _trail[i] - 0.6 * delta)
			changed = true
	if changed:
		queue_redraw()


func _draw() -> void:
	# level medallion with the XP ring
	var mc := Vector2(MEDAL_R + 3.0, size.y * 0.5)
	draw_circle(mc + Vector2(0, 2), MEDAL_R + 2.0, Color(0, 0, 0, 0.3))
	draw_circle(mc, MEDAL_R, Color(0.06, 0.055, 0.08, 0.82))
	draw_arc(mc, MEDAL_R - 2.5, 0, TAU, 48, Color(1, 1, 1, 0.12), 4.0, true)
	if xp_fraction > 0.0:
		draw_arc(mc, MEDAL_R - 2.5, -PI * 0.5, -PI * 0.5 + TAU * xp_fraction, 48, UITheme.MUSTARD, 4.0, true)
	if _font:
		var t := str(level)
		var fs := 22 if level < 100 else 17
		var tw := _font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		draw_string(_font, mc + Vector2(-tw * 0.5, 8), t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, UITheme.CREAM)
		var lw := _font.get_string_size("LV", HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
		draw_string(_font, mc + Vector2(-lw * 0.5, -11), "LV", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, UITheme.MUSTARD)
	# bars on a soft plate to the right of the medallion
	var x0 := MEDAL_R * 2.0 + 12.0
	var w := size.x - x0 - 6.0
	var plate := StyleBoxFlat.new()
	plate.bg_color = Color(0.03, 0.035, 0.05, 0.42)
	plate.set_corner_radius_all(8)
	draw_style_box(plate, Rect2(x0 - 6.0, 6.0, w + 12.0, size.y - 12.0))
	var rows := [[health, UITheme.HEALTH, 13.0], [stamina, UITheme.STAMINA, 7.0], [energy, UITheme.ENERGY, 7.0]]
	var y := 12.0
	for i in 3:
		var v: float = rows[i][0]
		var col: Color = rows[i][1]
		var h: float = rows[i][2]
		var c := col
		if i == 1 and v < 0.18:
			c = col.lerp(UITheme.RED, 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.012))
		_bar(Rect2(x0, y, w, h), Color(0, 0, 0, 0.4))
		_bar(Rect2(x0, y, w * _trail[i] / MAX, h), Color(1, 1, 1, 0.4))
		_bar(Rect2(x0, y, w * v / MAX, h), c)
		y += h + 5.0


func _bar(r: Rect2, c: Color) -> void:
	if r.size.x < 1.0:
		return
	var sb := StyleBoxFlat.new()
	sb.bg_color = c
	sb.set_corner_radius_all(int(r.size.y * 0.5))
	sb.anti_aliasing = true
	draw_style_box(sb, r)
