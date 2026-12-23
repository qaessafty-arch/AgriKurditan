class_name RojanAim
extends CanvasLayer
## What tells a rifleman what their shots do (Rojan): four short lines round
## the screen's centre as far apart as the next shot may stray, a cross when
## a round hits (amber for the head, red when it kills), and a mark on the
## side a shot came from, and what the hits add up to (DamageCounter).
## Flat lines, no glow.

const HIT_TIME := 0.22
const FROM_TIME := 1.4
const INK := Color(0.96, 0.95, 0.9, 0.9)
const DOWN := Color(0.86, 0.2, 0.14)
const EDGE := Color(0.05, 0.05, 0.05, 0.55)

var player: Player
var camera: Camera3D
var _view: Control
var _hit := 0.0
var _hit_color := INK
var _from: Array = []        ## [world position, seconds left]
var _gap := 12.0
var counter := DamageCounter.new()


func setup(p: Player, c: Camera3D) -> RojanAim:
	player = p
	camera = c
	name = "Aim"
	layer = 6
	p.combat.landed_hit.connect(note_hit)
	p.combat.hurt.connect(note_hurt)
	return self


func _ready() -> void:
	_view = Control.new()
	_view.name = "Marks"
	_view.set_anchors_preset(Control.PRESET_FULL_RECT)
	_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_view.draw.connect(_draw_view)
	add_child(_view)


func note_hit(target: Node3D, hit: Hit) -> void:
	_hit = HIT_TIME
	_hit_color = Color(1.0, 0.76, 0.3) if hit.crit else INK
	if target and is_instance_valid(target) and target.has_method(&"is_alive") and not target.call(&"is_alive"):
		_hit_color = DOWN
		_hit = HIT_TIME * 1.8
	if player and DamageCounter.on():
		counter.note(hit.amount, hit.point, hit.crit, _hit_color == DOWN, player.global_position.distance_to(hit.point))


func note_hurt(hit: Hit) -> void:
	if hit.source and is_instance_valid(hit.source):
		_from.append([hit.source.global_position, FROM_TIME])
		if _from.size() > 4:
			_from.pop_front()


## The marks showing now (tests).
func marks() -> Dictionary:
	return {"hit": _hit > 0.0, "color": _hit_color, "from": _from.size(), "gap": _gap}


func _process(delta: float) -> void:
	_hit = maxf(0.0, _hit - delta)
	counter.step(delta)
	for f: Array in _from:
		f[1] = float(f[1]) - delta
	_from = _from.filter(func(f: Array) -> bool: return float(f[1]) > 0.0)
	if player and camera and player.firearm:
		var want := gap_for(player.firearm.current_spread(), camera.fov, _view.size.y)
		_gap = lerpf(_gap, want, 1.0 - exp(-14.0 * delta))
	_view.queue_redraw()


## Pixels from the centre that a stray of `spread` degrees covers.
static func gap_for(spread: float, fov: float, height: float) -> float:
	return maxf(5.0, tan(deg_to_rad(spread)) / tan(deg_to_rad(fov * 0.5)) * height * 0.5)


func _line(a: Vector2, b: Vector2, c: Color, w: float) -> void:
	_view.draw_line(a, b, Color(EDGE, EDGE.a * c.a), w + 2.0, true)
	_view.draw_line(a, b, c, w, true)


## The gun's name and rounds, bottom right.
func _draw_rounds(g: Firearm, unit: float) -> void:
	var font := _view.get_theme_default_font()
	var text := "%s   %s / %d" % [str(g.def().name), "-" if g.reloading > 0.0 else str(g.ammo), g.magazine()]
	var px := roundi(19.0 * unit)
	var at := _view.size - Vector2(font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x + 26.0 * unit, 24.0 * unit)
	_view.draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, roundi(5.0 * unit), EDGE)
	_view.draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, INK)


func _draw_view() -> void:
	if player == null or camera == null or player.stats.is_down():
		return
	var c := _view.size * 0.5
	var unit := maxf(1.0, _view.size.y / 720.0)
	var gun := player.firearm
	if player.vehicle == null and not Settings.touch_controls_visible():
		_draw_rounds(gun.gun, unit)   # on touch the fire button counts them
	if not gun.scoped and gun.can_shoot() and player.vehicle == null:
		var ink := Color(INK, 0.35) if gun.gun.reloading > 0.0 else INK
		for d: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
			_line(c + d * _gap, c + d * (_gap + 8.0 * unit), ink, 2.0 * unit)
		_view.draw_circle(c, 1.5 * unit, ink)
	if _hit > 0.0:
		for d: Vector2 in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
			_line(c + d * 7.0 * unit, c + d * 15.0 * unit, Color(_hit_color, clampf(_hit / HIT_TIME * 1.5, 0.0, 1.0)), 2.5 * unit)
	counter.draw(_view, camera, unit, EDGE)
	for f: Array in _from:
		var to: Vector3 = camera.global_basis.inverse() * ((f[0] as Vector3) - player.global_position)
		var a := atan2(to.x, -to.z) - PI * 0.5
		_view.draw_arc(c, minf(_view.size.x, _view.size.y) * 0.3, a - 0.24, a + 0.24, 14, Color(0.8, 0.16, 0.1, clampf(float(f[1]), 0.0, 0.85)), 7.0 * unit, true)
