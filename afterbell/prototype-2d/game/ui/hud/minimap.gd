class_name Minimap
extends Control
## North-up minimap drawn from the map image (one pixel per cell) around a
## tracked node. Cheap: one texture region and a few primitives per frame,
## no second viewport.

var map_texture: Texture2D
var tracked: Node2D
var cells_visible := Vector2(30, 19)
var tile := 64.0


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _process(_delta: float) -> void:
	if tracked:
		queue_redraw()


func _draw() -> void:
	var rect := Rect2(Vector2.ZERO, size)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.1, 0.09, 0.14, 0.85)
	sb.set_corner_radius_all(12)
	draw_style_box(sb, rect)
	if map_texture == null or tracked == null:
		return
	var inner := rect.grow(-5)
	var cell := tracked.global_position / tile
	var src := Rect2(cell - cells_visible / 2.0, cells_visible)
	var tex_size := Vector2(map_texture.get_size())
	# clip the source to the texture and shrink the destination to match
	var clipped := src.intersection(Rect2(Vector2.ZERO, tex_size))
	if clipped.size.x > 0 and clipped.size.y > 0:
		var k := inner.size / src.size
		var dst := Rect2(inner.position + (clipped.position - src.position) * k, clipped.size * k)
		draw_texture_rect_region(map_texture, dst, clipped, Color(1, 1, 1, 0.92))
	# player marker: arrow pointing in the facing direction
	var p := inner.get_center()
	var dir := Vector2.UP
	if tracked is CharacterBody2D and (tracked as CharacterBody2D).velocity.length() > 5.0:
		dir = (tracked as CharacterBody2D).velocity.normalized()
	var side := dir.orthogonal()
	var pts := PackedVector2Array([p + dir * 9, p - dir * 6 + side * 6, p - dir * 3, p - dir * 6 - side * 6])
	draw_colored_polygon(pts, UITheme.MUSTARD)
	draw_polyline(pts + PackedVector2Array([pts[0]]), UITheme.INK, 2.0, true)
	var border := StyleBoxFlat.new()
	border.draw_center = false
	border.border_color = Color(1, 1, 1, 0.25)
	border.set_border_width_all(2)
	border.set_corner_radius_all(12)
	draw_style_box(border, rect)
