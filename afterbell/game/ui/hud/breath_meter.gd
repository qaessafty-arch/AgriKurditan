class_name BreathMeter
extends Control
## The breath meter (P1 ocean): a row of air bubbles above the vitals that
## shows only while the swimmer is short of air, pops bubble by bubble and
## flashes red when the air is gone.

const BUBBLES := 10

var frac := 1.0
var _t := 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(BUBBLES * 22, 26)
	visible = false


func set_frac(f: float) -> void:
	frac = clampf(f, 0.0, 1.0)
	visible = frac < 0.999
	queue_redraw()


func _process(delta: float) -> void:
	if visible:
		_t += delta
		queue_redraw()


func _draw() -> void:
	var r := 8.0
	var gap := 22.0
	var left := frac * BUBBLES
	var empty := frac <= 0.0
	for i in BUBBLES:
		var c := Vector2(r + 2 + i * gap, size.y * 0.5)
		var fill := clampf(left - i, 0.0, 1.0)
		var base := Color(0.1, 0.16, 0.2, 0.55)
		draw_circle(c, r + 1.5, base)
		if fill > 0.0:
			draw_circle(c, r * (0.35 + 0.65 * fill), Color(0.62, 0.9, 1.0, 0.9))
			draw_circle(c + Vector2(-r * 0.3, -r * 0.3), r * 0.22, Color(1, 1, 1, 0.8))
		elif empty:
			var a := 0.5 + 0.5 * sin(_t * 10.0)
			draw_circle(c, r * 0.6, Color(0.9, 0.2, 0.15, 0.5 + 0.4 * a))
