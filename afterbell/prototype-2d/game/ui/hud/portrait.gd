class_name Portrait
extends Control
## Head-and-shoulders portrait composed from the same paper-doll layers as
## the in-world character, so it always matches the player's appearance.

var appearance: CharacterAppearance:
	set(v):
		appearance = v
		queue_redraw()


func _draw() -> void:
	var c := size / 2.0
	var r := minf(size.x, size.y) / 2.0
	draw_circle(c, r, Color("3a5a6a"))
	draw_circle(c + Vector2(0, r * 0.35), r * 0.9, Color("2f4a58"))
	if appearance == null:
		return
	var layout: Dictionary = Assets.character_layout
	var fs := Vector2(layout["frame_size"][0], layout["frame_size"][1])
	# head region of the idle-down frame 0 (row 0, column 0)
	var src := Rect2(6, 4, 52, 64)
	var scale := (r * 2.0) / src.size.x * 1.02
	var dst := Rect2(c.x - src.size.x * scale / 2.0, c.y - r * 0.92, src.size.x * scale, src.size.y * scale)
	for layer: String in layout["layers_bottom_to_top"]:
		var tex_name := layer if layer != "hair" else "hair_" + appearance.hair_style
		var tex := Assets.character_texture(tex_name)
		draw_texture_rect_region(tex, dst, src, appearance.tint_for(layer))
	draw_arc(c, r, 0, TAU, 64, UITheme.CREAM, 3.0, true)
	assert(fs.x > 0)
