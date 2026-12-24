class_name TeammateMarkers
extends Control
## Co-op (P4 multiplayer HUD): an arrow at the screen edge for each friend
## who is off screen or behind the camera, with their name and distance.
## Friends in view need none: their name tag floats over them.

const EDGE := 56.0

var world: NetWorld


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)


var _drawn := false


## Drawn anew only while there are friends, and once more when the last goes.
func _process(_delta: float) -> void:
	var some := is_instance_valid(world) and not world.remotes.is_empty()
	if some or _drawn:
		queue_redraw()
	_drawn = some


## Where to draw a marker for a world point, or null when it is in view.
## Pure apart from the camera, so tests can drive it.
static func edge_point(cam: Camera3D, p: Vector3, view: Rect2, edge := EDGE) -> Variant:
	# a view smaller than twice the edge (a tiny window) keeps a margin that fits
	edge = minf(edge, minf(view.size.x, view.size.y) * 0.5)
	var behind := cam.is_position_behind(p)
	var s := cam.unproject_position(p)
	if not behind and view.grow(-edge).has_point(s):
		return null
	var c := view.get_center()
	var dir := s - c
	if behind:
		dir = -dir   # unproject mirrors points behind the camera
	if dir.length() < 1.0:
		dir = Vector2.DOWN
	var inner := view.grow(-edge)
	var half := inner.size / 2.0
	var k := minf(half.x / maxf(absf(dir.x), 0.001), half.y / maxf(absf(dir.y), 0.001))
	return c + dir * k


func _draw() -> void:
	if world == null or not is_instance_valid(world):
		return
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var player: Node3D = world.region.get(&"player")
	var view := Rect2(Vector2.ZERO, size)
	var font := get_theme_default_font()
	for id: int in world.remotes:
		var r: RemotePlayer = world.remotes[id]
		var head := r.global_position + Vector3.UP * 1.7
		var at: Variant = edge_point(cam, head, view)
		if at == null:
			continue
		var pt: Vector2 = at
		var dir := (pt - view.get_center()).normalized()
		var col := Color(0.75, 0.92, 1.0, 0.95) if r.health > 0.0 else Color(0.6, 0.6, 0.6, 0.9)
		var tip := pt + dir * 18.0
		var side := Vector2(-dir.y, dir.x) * 12.0
		draw_colored_polygon(PackedVector2Array([tip, pt - dir * 6.0 + side, pt - dir * 6.0 - side]), col)
		var d := int(round(player.global_position.distance_to(r.global_position))) if player else 0
		var text := "%s  %dm" % [r.display_name, d]
		var tw := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
		var tp := (pt - dir * 30.0 - Vector2(tw / 2.0, -6.0)).clamp(Vector2(8, 24), size - Vector2(tw + 8, 8))
		draw_string_outline(font, tp, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, 6, Color(0, 0, 0, 0.8))
		draw_string(font, tp, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, col)
