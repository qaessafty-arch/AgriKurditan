class_name RojanScope
extends CanvasLayer
## The rifle scope's view (Rojan): the screen goes black outside a round
## eyepiece with a thin crosshair and range ticks below the centre. Drawn
## only while the player's firearm is scoped. Flat black lines, no glow.

var firearm: PlayerFirearm
var _view: Control


func _ready() -> void:
	layer = 5
	_view = Control.new()
	_view.name = "Eyepiece"
	_view.set_anchors_preset(Control.PRESET_FULL_RECT)
	_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_view.draw.connect(_draw_view)
	add_child(_view)


func _process(_delta: float) -> void:
	var on := firearm != null and is_instance_valid(firearm) and firearm.scoped
	if _view.visible != on:
		_view.visible = on
	if on:
		_view.queue_redraw()


func _draw_view() -> void:
	var sz := _view.size
	var c := sz * 0.5
	var r := minf(sz.x, sz.y) * 0.46
	var black := Color(0.02, 0.02, 0.02)
	# the mask: four bands round the square that holds the circle, then the
	# corners of that square filled by a ring of thick arcs
	_view.draw_rect(Rect2(0, 0, c.x - r, sz.y), black)
	_view.draw_rect(Rect2(c.x + r, 0, sz.x - c.x - r, sz.y), black)
	_view.draw_rect(Rect2(c.x - r, 0, r * 2.0, c.y - r), black)
	_view.draw_rect(Rect2(c.x - r, c.y + r, r * 2.0, sz.y - c.y - r), black)
	var ring := r * 0.45
	_view.draw_arc(c, r + ring * 0.5, 0.0, TAU, 96, black, ring, true)
	# crosshair: thin lines with thicker posts toward the rim
	var thin := maxf(1.0, r / 260.0)
	var thick := thin * 4.0
	_view.draw_line(c + Vector2(-r, 0), c + Vector2(r, 0), black, thin, true)
	_view.draw_line(c + Vector2(0, -r), c + Vector2(0, r), black, thin, true)
	for d: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.DOWN]:
		_view.draw_line(c + d * r * 0.55, c + d * r, black, thick, true)
	# range ticks under the centre
	for i in range(1, 5):
		var y := c.y + r * 0.08 * i
		var w := r * (0.05 if i % 2 == 0 else 0.03)
		_view.draw_line(Vector2(c.x - w, y), Vector2(c.x + w, y), black, thin, true)
