class_name WayMarker
extends Control
## The goal in the world itself: the mission's diamond or the player's own
## ring over the place, small, with the metres to it; at the screen's edge
## when it is not in view. Quiet near the middle of the view, where it
## would stand in the way of aiming, and gone when there.

const NEAR := 30.0
const EDGE := 74.0

var rojan: Rojan
var _said := 0.0


func setup(p_rojan: Rojan) -> WayMarker:
	rojan = p_rojan
	name = "WayMarker"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	return self


func _process(_delta: float) -> void:
	var on: bool = Settings.get_value("ui/way_marker") and rojan.player != null and rojan.atlas != null and rojan.atlas.goal() != Vector2.INF \
		and not rojan.player.firearm.scoped and rojan.minimap.race == Vector2.INF
	if on or visible:
		visible = on
		queue_redraw()


func _draw() -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var to := rojan.atlas.goal()
	var g := rojan.player.global_position
	var far := to.distance_to(Vector2(g.x, g.z))
	if far < NEAR:
		return
	var spot := rojan.terrain.ground(to) + Vector3.UP * (3.0 + far * 0.02)
	var view := Rect2(Vector2.ZERO, size)
	var off: Variant = TeammateMarkers.edge_point(cam, spot, view, EDGE)
	var at: Vector2 = cam.unproject_position(spot) if off == null else off
	var quiet := clampf(at.distance_to(view.get_center()) / 90.0, 0.25, 1.0) * (0.95 if off == null else 0.6)
	draw_set_transform(at, 0.0, Vector2.ONE)
	if rojan.hud.toast_label.modulate.a > 0.05 and rojan.hud.toast_label.get_global_rect().grow(20.0).has_point(at):
		quiet = 0.0      # a message is being read there
	var note := rojan.hud.notices
	if note.modulate.a > 0.05 and note.get_global_rect().grow(20.0).has_point(at):
		quiet = 0.0
	if TouchControl.any_at(get_tree(), at):
		quiet = 0.0      # the compass has it too
	modulate.a = quiet * rojan.hud.director.strength("way")
	if rojan.minimap.own != Vector2.INF:
		RojanMap.flag(self, Vector2.ZERO, 8.0)
	else:
		RojanMap.diamond(self, Vector2.ZERO, 7.0, HudStyle.GOLD)
	var text := Lang.figures(Rojan.distance_text(far))
	var font := UITheme.STRONG
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
	draw_string_outline(font, Vector2(-w * 0.5, 27), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, 5, Color(0, 0, 0, 0.75))
	draw_string(font, Vector2(-w * 0.5, 27), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, HudStyle.SOFT)
