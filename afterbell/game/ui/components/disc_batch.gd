class_name DiscBatch
extends RefCounted
## Discs, rings and arcs drawn in one go. CanvasItem.draw_circle and draw_arc
## each cost a draw call of their own, and the touch HUD had over a hundred
## of them, as much as a third of a phone's whole budget. Shapes are laid
## over each other in the order they are added, with soft edges.

const SOFT := 0.6                ## half the width of the soft edge (px)
const SEGMENTS := 48

var _pts := PackedVector2Array()
var _cols := PackedColorArray()
var _idx := PackedInt32Array()


func disc(c: Vector2, r: float, col: Color) -> DiscBatch:
	_bands(c, [[0.0, col], [maxf(r - SOFT, 0.0), col], [r + SOFT, Color(col, 0.0)]], 0.0, TAU)
	return self


## A ring `width` wide centred on radius `r`, or a part of one.
func ring(c: Vector2, r: float, width: float, col: Color, from := 0.0, sweep := TAU) -> DiscBatch:
	var h := width * 0.5
	var none := Color(col, 0.0)
	_bands(c, [[maxf(r - h - SOFT, 0.0), none], [maxf(r - h + SOFT, 0.0), col], [r + h - SOFT, col], [r + h + SOFT, none]], from, sweep)
	return self


func is_empty() -> bool:
	return _idx.is_empty()


## Draws everything added, as one call; for use inside _draw.
func flush(on: CanvasItem) -> void:
	if not is_empty():
		RenderingServer.canvas_item_add_triangle_array(on.get_canvas_item(), _idx, _pts, _cols)
	_pts.clear()
	_cols.clear()
	_idx.clear()


func _bands(c: Vector2, bands: Array, from: float, sweep: float) -> void:
	var n := maxi(2, ceili(SEGMENTS * absf(sweep) / TAU))
	var per := bands.size()
	var base := _pts.size()
	for i in n + 1:
		var d := Vector2.from_angle(from + sweep * i / n)
		for b: Array in bands:
			_pts.append(c + d * float(b[0]))
			_cols.append(b[1])
	for i in n:
		for k in per - 1:
			var a := base + i * per + k
			_idx.append_array([a, a + 1, a + per, a + 1, a + per + 1, a + per])
