class_name EraMarker
extends Control
## The goal's sign over a history chapter's land: the diamond of the Rojan
## map, with its metres, over the nearest place the step asks for. Off with
## the same setting; gone when there.

const NEAR := 9.0
const EDGE := 74.0

var goals := Callable()          ## () -> [Vector3]
var player: Node3D
var hud: HUD


func setup(p_player: Node3D, p_hud: HUD, p_goals: Callable) -> EraMarker:
	player = p_player
	hud = p_hud
	goals = p_goals
	name = "EraMarker"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	return self


func _process(_delta: float) -> void:
	queue_redraw()


## The nearest of `all` to `from`; INF of none.
static func nearest(all: Array, from: Vector3) -> Vector3:
	var best := Vector3.INF
	for p: Vector3 in all:
		if best == Vector3.INF or p.distance_squared_to(from) < best.distance_squared_to(from):
			best = p
	return best


func _draw() -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null or not Settings.get_value("ui/way_marker"):
		return
	var to := nearest(goals.call(), player.global_position)
	if to == Vector3.INF:
		return
	var far := to.distance_to(player.global_position)
	if far < NEAR:
		return
	var view := Rect2(Vector2.ZERO, size)
	var spot := to + Vector3.UP * (2.2 + far * 0.012)
	var off: Variant = TeammateMarkers.edge_point(cam, spot, view, EDGE)
	var at: Vector2 = cam.unproject_position(spot) if off == null else off
	var quiet := clampf(at.distance_to(view.get_center()) / 90.0, 0.25, 1.0) * (0.95 if off == null else 0.6)
	if hud.toast_label.modulate.a > 0.05 and hud.toast_label.get_global_rect().grow(20.0).has_point(at):
		quiet = 0.0
	if TouchControl.any_at(get_tree(), at):
		quiet = 0.0
	modulate.a = quiet
	draw_set_transform(at, 0.0, Vector2.ONE)
	RojanMap.diamond(self, Vector2.ZERO, 7.0, HudStyle.GOLD)
	var text := Lang.figures(Rojan.distance_text(far))
	var w := UITheme.STRONG.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
	draw_string_outline(UITheme.STRONG, Vector2(-w * 0.5, 27), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, 5, Color(0, 0, 0, 0.75))
	draw_string(UITheme.STRONG, Vector2(-w * 0.5, 27), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, HudStyle.SOFT)
