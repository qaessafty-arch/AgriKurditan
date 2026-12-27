class_name RaceCard
extends Control
## The race on the screen (F72): the count at the line, the place, the gate
## and the time, and a pointer to the next gate when it is out of view.

var race: RojanRace
var _font: Font


func setup(p_race: RojanRace) -> RaceCard:
	race = p_race
	name = "RaceCard"
	return self


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_font = get_theme_default_font()
	visible = false


func _process(_delta: float) -> void:
	var called: bool = race.state == "call" and race.party.slots.has(Net.my_id())
	visible = called or (race.ours and race.state in ["ready", "on"])
	if called:
		queue_redraw()
	elif visible:
		var g: Vector2 = race.gates[race.next].at
		race.rojan.minimap.race = g
		queue_redraw()


func _draw() -> void:
	var sr := Screen.safe_rect()
	var mid := sr.get_center().x
	if race.state == "call":
		_big(str(maxi(0, ceili(race.party.clock))), Vector2(mid, sr.position.y + sr.size.y * 0.3))
		return
	if race.state == "ready":
		if race._count < 3.0:
			_big(str(ceili(race._count)), Vector2(mid, sr.position.y + sr.size.y * 0.3))
		return
	var top := sr.position.y + (150.0 if Screen.is_portrait() else 66.0)
	var plate := Rect2(mid - 150.0, top, 300.0, 62.0)
	draw_style_box(HudStyle.plate(), plate)
	var place := race.place()
	draw_string(UITheme.DISPLAY, plate.position + Vector2(16, 42), Lang.figures("%d/%d" % [place, race.field()]), HORIZONTAL_ALIGNMENT_LEFT, -1, 32, HudStyle.GOLD if place == 1 else HudStyle.SOFT)
	draw_string(_font, plate.position + Vector2(110, 26), "%s %s" % [Lang.words("Gate"), Lang.figures("%d/%d" % [posmod(race.next - 1, race.gates.size()) + 1, race.gates.size()])], HORIZONTAL_ALIGNMENT_LEFT, -1, 17, HudStyle.MUTED)
	draw_string(_font, plate.position + Vector2(110, 51), Lang.figures(RaceRules.clock(race.seconds)), HORIZONTAL_ALIGNMENT_LEFT, -1, 22, HudStyle.SOFT)
	_pointer(sr)


## A cream diamond over the next gate, or at the edge of the view its way.
func _pointer(sr: Rect2) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var g: Vector2 = race.gates[race.next].at
	var at := race.rojan.terrain.ground(g) + Vector3.UP * 5.0
	var room := sr.grow(-60.0)
	var p := cam.unproject_position(at)
	if cam.is_position_behind(at):
		p = Vector2(room.end.x if p.x < room.get_center().x else room.position.x, room.get_center().y)
	p = p.clamp(room.position, room.end)
	for d: Array in [[13.0, HudStyle.CHARCOAL], [10.0, HudStyle.SOFT]]:
		var k: float = d[0]
		draw_colored_polygon(PackedVector2Array([p + Vector2(0, -k), p + Vector2(k, 0), p + Vector2(0, k), p + Vector2(-k, 0)]), d[1])
	var far := Lang.figures("%d m" % roundi(Vector2(race._was).distance_to(g)))
	draw_string_outline(_font, p + Vector2(-40, 30), far, HORIZONTAL_ALIGNMENT_CENTER, 80, 15, 5, HudStyle.CHARCOAL)
	draw_string(_font, p + Vector2(-40, 30), far, HORIZONTAL_ALIGNMENT_CENTER, 80, 15, HudStyle.SOFT)


func _big(text: String, at: Vector2) -> void:
	draw_string_outline(_font, at - Vector2(100, 0), text, HORIZONTAL_ALIGNMENT_CENTER, 200, 96, 12, HudStyle.CHARCOAL)
	draw_string(_font, at - Vector2(100, 0), text, HORIZONTAL_ALIGNMENT_CENTER, 200, 96, HudStyle.SOFT)
