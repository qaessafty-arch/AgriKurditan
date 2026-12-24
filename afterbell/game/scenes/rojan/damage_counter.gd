class_name DamageCounter
extends RefCounted
## What the player's rounds did, in numbers: each hit's damage rises from
## where it landed, and beside the crosshair the hits are added up until
## there is a pause. A kill says so, with the distance when it was far.
## Only this player's own hits; drawn by RojanAim. Flat figures, no glow.

const RISE := 0.95             ## seconds a number is up
const PAUSE := 2.4             ## seconds without a hit before the sum clears
const MOST := 14
const FAR := 80.0              ## metres from which a kill gives its distance
const PLAIN := Color(0.96, 0.95, 0.9)
const HEAD := Color(1.0, 0.76, 0.3)
const KILL := Color(1.0, 0.42, 0.32)

var numbers: Array[Dictionary] = []   ## {at, text, color, age, side, big}
var total := 0.0
var hits := 0
var last := ""                 ## the line under the sum
var last_color := PLAIN
var _quiet := 0.0
var _side := 1.0


static func on() -> bool:
	return bool(Settings.get_value("gameplay/damage_numbers"))


func note(amount: float, at: Vector3, head: bool, killed: bool, distance: float) -> void:
	total += amount
	hits += 1
	_quiet = PAUSE
	_side = -_side
	numbers.append({"at": at, "text": str(maxi(1, roundi(amount))), "color": KILL if killed else HEAD if head else PLAIN,
		"age": 0.0, "side": _side, "big": head or killed})
	if numbers.size() > MOST:
		numbers.pop_front()
	last = "Head shot" if head else ""
	last_color = HEAD
	if killed:
		last = "Head shot, down" if head else "Down"
		last_color = KILL
		if distance >= FAR:
			last += "  %d m" % roundi(distance)


## Whether any figure is still up.
func busy() -> bool:
	return not numbers.is_empty() or _quiet > 0.0


func step(delta: float) -> void:
	for n in numbers:
		n.age = float(n.age) + delta
	numbers = numbers.filter(func(n: Dictionary) -> bool: return float(n.age) < RISE)
	if _quiet > 0.0:
		_quiet -= delta
		if _quiet <= 0.0:
			total = 0.0
			hits = 0
			last = ""


func draw(view: Control, camera: Camera3D, unit: float, edge: Color) -> void:
	var font := view.get_theme_default_font()
	for n in numbers:
		var t := float(n.age) / RISE
		var at: Vector3 = n.at
		if camera.is_position_behind(at):
			continue
		var out := 1.0 - (1.0 - t) * (1.0 - t)
		var p := camera.unproject_position(at) * view.size / Vector2(camera.get_viewport().get_visible_rect().size)
		p += Vector2(float(n.side) * (16.0 + 22.0 * out), -14.0 - 46.0 * out) * unit
		var pop := 1.0 + 0.35 * maxf(0.0, 1.0 - t * 7.0)
		_text(view, font, p, n.text, roundi((25.0 if n.big else 20.0) * unit * pop), Color(n.color as Color, clampf((1.0 - t) * 2.5, 0.0, 1.0)), edge, true)
	if hits == 0:
		return
	var a := clampf(_quiet * 2.0, 0.0, 1.0)
	var c := view.size * 0.5 + Vector2(46.0, 38.0) * unit
	_text(view, font, c, str(roundi(total)) + ("   %d hits" % hits if hits > 1 else ""), roundi(20.0 * unit), Color(PLAIN, a), edge, false)
	if last != "":
		_text(view, font, c + Vector2(0.0, 21.0 * unit), last, roundi(16.0 * unit), Color(last_color, a), edge, false)


static func _text(view: Control, font: Font, at: Vector2, text: String, px: int, color: Color, edge: Color, centred: bool) -> void:
	if centred:
		at.x -= font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x * 0.5
	view.draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, maxi(3, px / 5), Color(edge, edge.a * color.a))
	view.draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, color)
