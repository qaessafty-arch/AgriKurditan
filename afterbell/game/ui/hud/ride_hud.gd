class_name RideHud
extends Control
## What the player sees while riding or driving, and nothing otherwise
## (F47, F105): a speed dial at the left, a second dial at the right and a
## plate between them. For a car the second dial is the engine's turning
## with the gear in it, and the plate has the ground, a warning, the car from
## above with its tyres, its lamps and its body. For a horse it is the
## breath; for the eagle the compass with the height. Fed by
## Events.ride_changed with plain values, so it knows nothing of horses or
## cars. The dials stand the same way in every language; the words follow it.
##
## Keys of the state: title, mode, speed (km/h), health 0..1; optional top
## (km/h, the dial's end), rev 0..1, gear, low, flat [4 bools], stamina 0..1,
## tired, steer -1 (left) .. 1, hold (it stands by itself on a hill),
## altitude (m), heading (degrees), chips [[word, on]...], warn (a
## line in amber).

const SIZE := Vector2(460, 124)
const DIAL := 56.0               ## radius of a dial's plate
const LEFT := Vector2(DIAL, 68)
const RIGHT := Vector2(SIZE.x - DIAL, 68)
const SHOULDER := 38.0           ## where the plate between them begins
const FROM := 0.75 * PI          ## a dial's zero, and how far it sweeps
const SWEEP := 1.5 * PI
const RED_FROM := 0.90
const LOW_HEALTH := 0.35
const SIGNS := {"Engine": "engine", "Lights": "lamp", "Handbrake": "handbrake"}
## The car from above: its body, the windscreen and the rear window.
const CAR := [Vector2(-5, -17), Vector2(5, -17), Vector2(8, -13), Vector2(8, 14), Vector2(6, 17), Vector2(-6, 17), Vector2(-8, 14), Vector2(-8, -13)]
const BOAT := [Vector2(0, -20), Vector2(5, -13), Vector2(8, -4), Vector2(8, 16), Vector2(-8, 16), Vector2(-8, -4), Vector2(-5, -13)]
const COCKPIT := [Vector2(-5, -3), Vector2(5, -3), Vector2(5, 11), Vector2(-5, 11)]
const GLASS := [Vector2(-6.5, -6), Vector2(6.5, -6), Vector2(5, -1), Vector2(-5, -1)]
const REAR := [Vector2(-5, 10), Vector2(5, 10), Vector2(6, 13), Vector2(-6, 13)]
const TYRE_AT := [Vector2(1, -1), Vector2(-1, -1), Vector2(1, 1), Vector2(-1, 1)]   ## as CarHurt.flat counts them

var state := {}
var _speed := 0.0
var _rev := 0.0
var _heading := 0.0
var _steer := 0.0
var _drawn := Vector3.INF
var _fresh := true
var _shape := PackedVector2Array()
var _edge := PackedVector2Array()


func _init() -> void:
	name = "RideHud"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = SIZE
	_shape = outline()
	_edge = _shape.duplicate()
	_edge.append(_shape[0])


func _ready() -> void:
	visible = false
	Events.ride_changed.connect(set_state)


func set_state(d: Dictionary) -> void:
	state = d
	visible = not d.is_empty()
	if not visible:
		_fresh = true
		return
	if _fresh:
		_fresh = false
		_speed = float(d.get("speed", 0.0))
		_rev = float(d.get("rev", 0.0))
		_heading = float(d.get("heading", 0.0))
		_steer = float(d.get("steer", 0.0))
	queue_redraw()


## The needles run after what is told ten times a second.
func _process(delta: float) -> void:
	if not visible:
		return
	var k: float = 1.0 if Settings.get_value("ui/reduced_motion") else 1.0 - exp(-9.0 * delta)
	_speed = lerpf(_speed, float(state.get("speed", 0.0)), k)
	_rev = lerpf(_rev, clampf(float(state.get("rev", 0.0)), 0.0, 1.0), k)
	_heading += wrapf(float(state.get("heading", 0.0)) - _heading, -180.0, 180.0) * k
	_steer = lerpf(_steer, clampf(float(state.get("steer", 0.0)), -1.0, 1.0), k)
	var now := Vector3(_speed, _rev * 100.0, _heading + _steer * 25.0)
	if _apart(now, _drawn) > 0.35:
		_drawn = now
		queue_redraw()


static func _apart(a: Vector3, b: Vector3) -> float:
	if not b.is_finite():
		return INF
	var d := (a - b).abs()
	return maxf(d.x, maxf(d.y, d.z))


## Where the plate sits: low in the middle, or under the cards when tall.
static func spot(portrait: bool, sr: Rect2) -> Vector2:
	if portrait:
		return Vector2(sr.get_center().x - SIZE.x * 0.5, sr.position.y + 270.0)
	return Vector2(sr.get_center().x - SIZE.x * 0.5, sr.end.y - SIZE.y - 12.0)


## Two discs and what joins them, as one line round.
static func outline() -> PackedVector2Array:
	var out := PackedVector2Array()
	var a := asin((LEFT.y - SHOULDER) / DIAL)       # where the shoulder meets a disc
	for i in 25:
		out.append(LEFT + Vector2.from_angle(lerpf(PI * 0.5, TAU - a, i / 24.0)) * DIAL)
	for i in 25:
		out.append(RIGHT + Vector2.from_angle(lerpf(PI + a, TAU + PI * 0.5, i / 24.0)) * DIAL)
	return out


## The end of a speed dial for something this fast: a round number.
static func dial_end(top: float) -> float:
	return maxf(20.0, ceilf(top * 1.04 / 20.0) * 20.0)


## The heading as the wind's name; 0 is north (-Z), 90 east.
static func compass(deg: float) -> String:
	return ["N", "NE", "E", "SE", "S", "SW", "W", "NW"][posmod(roundi(deg / 45.0), 8)]


# --- drawing ------------------------------------------------------------------

func _draw() -> void:
	if state.is_empty():
		return
	var strong: bool = Settings.get_value("ui/high_contrast")
	draw_colored_polygon(_shape, Color(HudStyle.CHARCOAL, 0.94 if strong else 0.70))
	draw_polyline(_edge, Color(HudStyle.SOFT, 0.6 if strong else 0.22), 1.5, true)
	var b := DiscBatch.new()
	var top := dial_end(float(state.get("top", 60.0)))
	_scale(b, LEFT, int(top / 20.0) * 2, _speed / top, HudStyle.SOFT, 2.0)
	var second := _second(b)
	b.flush(self)
	_centred(LEFT + Vector2(0, 13), str(roundi(_speed)), 36, HudStyle.SOFT, DIAL * 1.5, UITheme.DISPLAY)
	_centred(LEFT + Vector2(0, 34), "km/h", 14, HudStyle.MUTED, DIAL * 1.4)
	_centred(RIGHT + Vector2(0, 13), second[0], 36, HudStyle.SOFT, DIAL * 1.5, UITheme.DISPLAY)
	_centred(RIGHT + Vector2(0, 34), second[1], 14, HudStyle.MUTED, DIAL * 1.4)
	_middle()


## The dial's rim: its marks, how far it stands and the end of that.
func _scale(b: DiscBatch, at: Vector2, marks: int, share: float, col: Color, red_from: float) -> void:
	var r := DIAL - 9.0
	b.ring(at, r, 5.0, Color(HudStyle.SOFT, 0.16), FROM, SWEEP)
	if red_from < 1.0:
		b.ring(at, r, 5.0, Color(HudStyle.RED, 0.75), FROM + SWEEP * red_from, SWEEP * (1.0 - red_from))
	var k := clampf(share, 0.0, 1.0)
	if k > 0.004:
		b.ring(at, r, 5.0, HudStyle.RED if k > red_from else col, FROM, SWEEP * k)
	for i in marks + 1:
		var long := i % 2 == 0
		b.ring(at, r - (7.0 if long else 6.0), 6.0 if long else 3.0, Color(HudStyle.SOFT, 0.7 if long else 0.4), FROM + SWEEP * i / marks - 0.012, 0.024)
	var tip := Vector2.from_angle(FROM + SWEEP * k)
	b.disc(at + tip * r, 5.0, HudStyle.CHARCOAL).disc(at + tip * r, 3.5, HudStyle.GOLD)


## The right-hand dial; hands back its large figure and the word under it.
func _second(b: DiscBatch) -> Array:
	if state.has("gear"):
		_scale(b, RIGHT, 8, _rev, HudStyle.SOFT, RED_FROM)
		return [str(state.gear), "Low gear" if state.get("low", false) else "Gear"]
	if state.has("altitude"):
		var r := DIAL - 9.0
		b.ring(RIGHT, r, 5.0, Color(HudStyle.SOFT, 0.16))
		for i in 8:
			# the rose turns under a mark that stands still at the top
			var a := deg_to_rad(i * 45.0 - _heading) - PI * 0.5
			b.ring(RIGHT, r, 5.0, HudStyle.GOLD if i == 0 else Color(HudStyle.SOFT, 0.75 if i % 2 == 0 else 0.4), a - 0.05, 0.10)
		b.disc(RIGHT + Vector2(0, -DIAL + 3.0), 3.0, HudStyle.SOFT)
		return [str(roundi(float(state.altitude))), "%s  %s" % [compass(_heading), Lang.words("m")]]
	var has := state.has("stamina")
	var share := float(state.stamina) if has else float(state.get("health", 1.0))
	_scale(b, RIGHT, 8, share, HudStyle.WARN if state.get("tired", false) else (HudStyle.OLIVE if has else HudStyle.SOFT), 2.0)
	return [str(roundi(share * 100.0)), "Stamina" if has else "Health"]


## Between the dials: what it is doing or what is wrong, its signs, its body.
func _middle() -> void:
	var from := LEFT.x + DIAL + 6.0
	var wide := RIGHT.x - DIAL - 6.0 - from
	var mid := SIZE.x * 0.5
	var warn := str(state.get("warn", ""))
	_centred(Vector2(mid, SHOULDER + 24.0), warn if warn != "" else str(state.get("mode", "")), 19, HudStyle.WARN if warn != "" else HudStyle.SOFT, wide, UITheme.DISPLAY)
	var health := clampf(float(state.get("health", 1.0)), 0.0, 1.0)
	if state.has("gear"):
		_wheel_mark(mid, wide)
		_car(Vector2(mid, SHOULDER + 51.0), health)
	else:
		_paces(Vector2(mid, SHOULDER + 49.0))
	var bar := Rect2(from + 4.0, SIZE.y - 12.0, wide - 8.0, 4.0)
	draw_rect(bar, Color(HudStyle.SOFT, 0.16))
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * health, bar.size.y)), HudStyle.RED if health < LOW_HEALTH else HudStyle.SOFT)


## How far over the wheel is: a line from the middle along the plate's edge.
func _wheel_mark(mid: float, wide: float) -> void:
	var y := SHOULDER + 4.0
	var half := wide * 0.36
	draw_line(Vector2(mid - half, y), Vector2(mid + half, y), Color(HudStyle.SOFT, 0.2), 3.0)
	if absf(_steer) > 0.02:
		draw_line(Vector2(mid, y), Vector2(mid + half * _steer, y), HudStyle.GOLD, 3.0)
	draw_line(Vector2(mid, y - 3.0), Vector2(mid, y + 3.0), Color(HudStyle.SOFT, 0.7), 2.0)


## The car from above between its signs: a flat tyre is red, a battered body
## amber, then red.
func _car(at: Vector2, health: float) -> void:
	var body := HudStyle.RED if health < LOW_HEALTH else (HudStyle.WARN if health < 0.7 else HudStyle.SOFT)
	var flat: Array = state.get("flat", [])
	for i in (0 if state.get("boat", false) else 4):
		var bad: bool = i < flat.size() and flat[i]
		var c := at + (TYRE_AT[i] as Vector2) * Vector2(10.5, 9.5)
		draw_set_transform(c, _steer * 0.6 if i < 2 else 0.0)       # the front ones as they are turned
		draw_rect(Rect2(Vector2(-2.5, -4.5), Vector2(5, 9)), HudStyle.RED if bad else Color(HudStyle.SOFT, 0.85))
	draw_set_transform(Vector2.ZERO)
	if state.get("boat", false):
		draw_colored_polygon(_moved(BOAT, at), body)
		draw_colored_polygon(_moved(COCKPIT, at), HudStyle.CHARCOAL)
		_health_word(at, health, body)
		return
	draw_colored_polygon(_moved(CAR, at), body)
	draw_colored_polygon(_moved(GLASS, at), HudStyle.CHARCOAL)
	draw_colored_polygon(_moved(REAR, at), HudStyle.CHARCOAL)
	_health_word(at, health, body)


func _health_word(at: Vector2, health: float, body: Color) -> void:
	_centred(at + Vector2(74, 6), "%d%%" % roundi(health * 100.0), 16, body, 44.0, UITheme.DISPLAY)
	var x := [-74.0, -38.0, 38.0]
	var n := 0
	for c: Array in state.get("chips", []):
		if n >= x.size():
			break
		var col := Color(HudStyle.SOFT, 0.34)
		if c[1]:
			col = HudStyle.WARN if c[0] == "Handbrake" else HudStyle.FRIEND
		elif c[0] == "Handbrake" and state.get("hold", false):
			col = Color(HudStyle.SOFT, 0.8)      # held by itself, on a hill
		elif c[0] == "Engine":
			col = HudStyle.WARN      # an engine that stands still is news
		draw_texture_rect(Icons.tex(str(SIGNS.get(c[0], "gear")), 48), Rect2(at + Vector2(x[n] - 12.0, -12.0), Vector2(24, 24)), false, col)
		n += 1


static func _moved(shape: Array, by: Vector2) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p: Vector2 in shape:
		out.append(p + by)
	return out


## A mount's paces as steps, the present one lit.
func _paces(at: Vector2) -> void:
	var chips: Array = state.get("chips", [])
	if chips.is_empty():
		return
	var each := 38.0
	var x := at.x - chips.size() * each * 0.5
	for i in chips.size():
		var tall := 7.0 + 5.0 * i if state.has("stamina") and not state.has("altitude") else 9.0
		draw_rect(Rect2(x + i * each + 3.0, at.y + 11.0 - tall, each - 6.0, tall), HudStyle.GOLD if chips[i][1] else Color(HudStyle.SOFT, 0.2))


## Words in the middle of `at`, in the language, no wider than `wide`.
func _centred(at: Vector2, text: String, px: int, col: Color, wide: float, font: Font = null) -> void:
	if text == "":
		return
	var f: Font = font if font else get_theme_default_font()
	var said := Lang.figures(text)
	var fs := px
	var w := f.get_string_size(said, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	while w > wide and fs > 12:
		fs -= 1
		w = f.get_string_size(said, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	draw_string(f, at - Vector2(w * 0.5, 0), said, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)
