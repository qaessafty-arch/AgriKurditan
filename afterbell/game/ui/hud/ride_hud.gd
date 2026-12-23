class_name RideHud
extends Control
## What the player sees while riding or driving, and nothing otherwise
## (F47): a dark plate with the speed, what the mount is doing, its health
## and its breath; for a car the gear, the lamps, the handbrake and the
## engine; in the air the height and the heading. Fed by Events.ride_changed
## with plain values, so it knows nothing of horses or cars. On foot, with a
## ride left some way off, it shows the one button that calls it.
##
## Keys of the state: title, mode, speed (km/h), health 0..1; optional
## stamina 0..1, tired, altitude (m), heading (degrees), gear, chips
## [[word, on]...], warn (a line in amber), keys (the keyboard's line).

const LINE := Color("f0e4c81f")
const ACCENT := Color("3d8bff")
const WARN := Color("e0b35a")
const SIZE := Vector2(440, 92)

var state := {}
var btn_call: TouchButton
var _font: Font
var _bold: Font
var _speed := 0.0


func _init() -> void:
	name = "RideHud"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = SIZE


func _ready() -> void:
	_font = get_theme_default_font()
	_bold = _font
	visible = false
	Events.ride_changed.connect(set_state)


func set_state(d: Dictionary) -> void:
	state = d
	visible = not d.is_empty()
	if visible:
		_speed = lerpf(_speed, float(d.get("speed", 0.0)), 0.5)
		queue_redraw()
	else:
		_speed = 0.0


## Where the plate sits: low in the middle, or under the cards when tall.
static func spot(portrait: bool, sr: Rect2) -> Vector2:
	if portrait:
		return Vector2(sr.get_center().x - SIZE.x * 0.5, sr.position.y + 270.0)
	return Vector2(sr.get_center().x - SIZE.x * 0.5, sr.end.y - SIZE.y - 14.0)


func _text(at: Vector2, s: String, px: int, c: Color, align := HORIZONTAL_ALIGNMENT_LEFT, w := -1.0) -> void:
	draw_string(_font, at, s, align, w, px, c)


func _bar(at: Vector2, w: float, frac: float, c: Color) -> void:
	draw_rect(Rect2(at, Vector2(w, 5)), Color(1, 1, 1, 0.12))
	draw_rect(Rect2(at, Vector2(w * clampf(frac, 0.0, 1.0), 5)), c)


func _draw() -> void:
	if state.is_empty() or _font == null:
		return
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(UITheme.SHADE, 0.62)
	sb.border_color = LINE
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(10)
	draw_style_box(sb, Rect2(Vector2.ZERO, SIZE))
	var white := Color(0.95, 0.95, 0.94)
	var grey := Color(0.74, 0.75, 0.76)
	# speed, large, at the left
	_text(Vector2(14, 50), str(roundi(_speed)), 40, white, HORIZONTAL_ALIGNMENT_RIGHT, 74)
	_text(Vector2(14, 74), "km/h", 15, grey, HORIZONTAL_ALIGNMENT_RIGHT, 74)
	draw_line(Vector2(104, 14), Vector2(104, SIZE.y - 14), LINE, 1.0)
	# what it is doing
	var warn := str(state.get("warn", ""))
	_text(Vector2(120, 32), warn if warn != "" else str(state.get("mode", "")), 21, WARN if warn != "" else white)
	var right := ""
	if state.has("gear"):
		right = "Gear %s" % state.gear
	elif state.has("altitude"):
		right = "%d m  %s" % [roundi(state.altitude), compass(float(state.get("heading", 0.0)))]
	if right != "":
		_text(Vector2(230, 32), right, 19, white, HORIZONTAL_ALIGNMENT_RIGHT, SIZE.x - 246)
	var w := 150.0
	_text(Vector2(120, 54), "Health" if not state.has("gear") else "Body", 14, grey)
	_bar(Vector2(120, 61), w, float(state.get("health", 1.0)), UITheme.HEALTH if float(state.get("health", 1.0)) < 0.35 else Color(0.82, 0.83, 0.84))
	if state.has("stamina"):
		_text(Vector2(284, 54), "Stamina", 14, grey)
		_bar(Vector2(284, 61), w - 10.0, float(state.stamina), WARN if state.get("tired", false) else ACCENT)
	var x := 120.0
	for c: Array in state.get("chips", []):
		_text(Vector2(x, 83), str(c[0]), 14, ACCENT if c[1] else Color(grey, 0.55))
		x += _font.get_string_size(str(c[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x + 16.0


## The heading as the wind's name; 0 is north (-Z), 90 east.
static func compass(deg: float) -> String:
	return ["N", "NE", "E", "SE", "S", "SW", "W", "NW"][posmod(roundi(deg / 45.0), 8)]
