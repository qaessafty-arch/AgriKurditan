class_name CinematicCamera
extends Node3D
## A short camera track for story beats (boss intros). Takes over from the
## gameplay camera, moves through shots, then hands back. Letterbox bars
## frame it. Each shot: {from: Vector3, to: Vector3, look: Vector3 or
## Node3D, time: float, fov: float}. stop() ends it early (when the
## dialogue it plays under is closed).

signal done

const BAR := 0.11   # letterbox bar height, share of the screen

var camera: Camera3D
var playing := false
var _back: Camera3D
var _bars: CanvasLayer
var _tween: Tween


func _ready() -> void:
	top_level = true
	camera = Camera3D.new()
	camera.near = 0.08
	camera.far = 260.0
	add_child(camera)
	_bars = CanvasLayer.new()
	_bars.layer = 3
	add_child(_bars)
	for top in [true, false]:
		var r := ColorRect.new()
		r.color = Color.BLACK
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		r.anchor_right = 1.0
		r.anchor_top = 0.0 if top else 1.0
		r.anchor_bottom = 0.0 if top else 1.0
		r.offset_bottom = 0.0 if top else 0.0
		r.name = "Top" if top else "Bottom"
		_bars.add_child(r)
	_set_bars(0.0)


func _set_bars(k: float) -> void:
	var h := get_viewport().get_visible_rect().size.y * BAR * k
	var t := _bars.get_node("Top") as ColorRect
	var b := _bars.get_node("Bottom") as ColorRect
	t.offset_top = 0.0
	t.offset_bottom = h
	b.offset_top = -h
	b.offset_bottom = 0.0


static func _at(look: Variant) -> Vector3:
	if look is Node3D and is_instance_valid(look):
		return (look as Node3D).global_position
	return look if look is Vector3 else Vector3.ZERO


## Plays `shots`, then returns the view to `back`. Awaitable.
func play(shots: Array, back: Camera3D) -> void:
	_back = back
	playing = true
	camera.current = true
	_tween = create_tween()
	_tween.tween_method(_set_bars, 0.0, 1.0, 0.35)
	for s: Dictionary in shots:
		var from: Vector3 = s.from
		var to: Vector3 = s.get("to", from)
		var look: Variant = s.get("look", Vector3.ZERO)
		var fov: float = s.get("fov", 55.0)
		var t: float = s.get("time", 1.5)
		_tween.tween_callback(func() -> void:
			camera.fov = fov
			_place(from, _at(look)))
		_tween.tween_method(func(k: float) -> void:
			_place(from.lerp(to, ease(k, -1.8)), _at(look)), 0.0, 1.0, t)
	await _tween.finished
	stop()


func _place(pos: Vector3, look: Vector3) -> void:
	camera.global_position = pos
	if pos.distance_to(look) > 0.01:
		camera.look_at(look, Vector3.UP)


## Ends the track and gives the view back.
func stop() -> void:
	if not playing:
		return
	playing = false
	if _tween and _tween.is_valid():
		_tween.kill()
	_set_bars(0.0)
	if _back and is_instance_valid(_back):
		_back.current = true
	done.emit()


## The usual boss intro: a low wide shot past the player onto the boss,
## then a slow push in on the boss.
## `size` is the boss's scale against a 1.8 m person.
static func boss_shots(player_pos: Vector3, boss: Node3D, size := 2.0) -> Array:
	var bp := boss.global_position
	var dir := bp - player_pos
	dir.y = 0.0
	dir = dir.normalized() if dir.length() > 0.1 else Vector3.FORWARD
	var side := dir.cross(Vector3.UP)
	var chest := bp + Vector3.UP * 1.25 * size
	var head := bp + Vector3.UP * 1.6 * size
	return [
		{"from": player_pos - dir * 3.0 + side * 2.2 + Vector3.UP * 1.2,
			"to": player_pos - dir * 1.5 + side * 1.4 + Vector3.UP * 1.6,
			"look": chest, "time": 2.0, "fov": 50.0},
		{"from": bp - dir * (2.6 + 2.2 * size) + side * 1.2 * size + Vector3.UP * 0.5 * size,
			"to": bp - dir * (1.8 + 1.7 * size) + side * 0.6 * size + Vector3.UP * 0.8 * size,
			"look": head, "time": 2.4, "fov": 44.0},
	]
