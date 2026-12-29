extends RefCounted
## The "rides" part of rojan_playthrough.gd: horse, eagle and off-roader by
## the base, played with nothing but fingers on the screen's own buttons,
## the way a phone does (F47; the eagle once flew in every test and not on
## the owner's phone).

var _rj: Rojan
var _t: Node
var bad := false


func _init(rj: Rojan, node: Node) -> void:
	_rj = rj
	_t = node


func _say(what: String, ok: bool, more := "") -> void:
	print("PLAY %s: %s%s" % [what, ok, " " + more if more != "" else ""])
	bad = bad or not ok


func _wait(seconds: float) -> void:
	for i in int(seconds * Engine.physics_ticks_per_second):
		await _t.get_tree().physics_frame


func _finger(at: Vector2, down: bool, index: int) -> void:
	var t := InputEventScreenTouch.new()
	t.index = index
	t.pressed = down
	t.position = at
	_t.get_viewport().push_input(t, true)


## Holds a button for a time. False when it is not there to be pressed.
func _press(b: TouchControl, seconds := 0.08) -> bool:
	if not b.is_visible_in_tree():
		return false
	var at := b.get_global_rect().get_center()
	_finger(at, true, 1)
	await _wait(seconds)
	_finger(at, false, 1)
	await _wait(0.05)
	return true


## Pushes the stick for a time.
func _stick(v: Vector2, seconds: float) -> void:
	var j := _rj.hud.joystick
	var at := j.get_global_rect().get_center()
	_finger(at, true, 0)
	var d := InputEventScreenDrag.new()
	d.index = 0
	d.position = at + v * j.radius
	_t.get_viewport().push_input(d, true)
	await _wait(seconds)
	_finger(d.position, false, 0)
	await _wait(0.05)


func _get_on(m: RideMount) -> void:
	_rj.player.teleport_to(m.beside(1) + Vector3.UP * 0.2)
	# a loaded machine takes longer over both: seen, then done, not timed
	for i in 40:
		await _wait(0.2)
		if m.door.enabled and _rj.player.is_on_floor() and _rj.hud.btn_interact.is_visible_in_tree() and i >= 3:
			break
	var pressed: bool = await _press(_rj.hud.btn_interact)
	for i in 40:
		await _wait(0.2)
		if _rj.player.saddle.riding():
			break
	_say("touch: on the " + m.kind, pressed and _rj.player.saddle.riding())


func play() -> void:
	Settings.set_value("ui/touch_controls", "on", false)
	_rj.hud._layout()
	var pl := _rj.player
	var hud := _rj.hud
	await _wait(1.0)
	var h := _rj.rides.horse
	await _get_on(h)
	var was := h.global_position
	await _stick(Vector2(0, -1), 3.0)
	_say("touch: the horse goes", was.distance_to(h.global_position) > 5.0, "%.0f m, %.1f m/s %s" % [was.distance_to(h.global_position), h.speed, h.refused])
	await _wait(2.5)
	await _press(hud.btn_interact)
	await _wait(1.6)
	_say("touch: off the horse", not pl.saddle.on)
	_rj.rides.wild.befriend()          # it is wild until it is won (F117)
	var e := _rj.rides.eagle
	await _get_on(e)
	var from := e.global_position
	var fly: bool = await _press(hud.btn_jump)
	await _wait(7.0)
	_say("touch: one press of FLY", fly and e.phase == "air" and e.height > 12.0, "%s, %.0f m up" % [e.phase, e.height])
	await _stick(Vector2(0, -1), 6.0)
	_say("touch: it flies on", e.height > 10.0 and from.distance_to(e.global_position) > 60.0, "%.0f m off, %.0f m up" % [from.distance_to(e.global_position), e.height])
	var up := e.height
	await _press(hud.btn_jump, 3.0)
	_say("touch: CLIMB held", e.height > up + 8.0, "%.0f m up" % e.height)
	up = e.height
	await _press(hud.btn_crouch, 1.5)
	_say("touch: DIVE held", e.height < up, "%.0f m up, %.0f m/s" % [e.height, e.speed])
	var land: bool = await _press(hud.btn_dodge)
	for i in 40:
		if e.phase == "ground":
			break
		if e.phase == "air":
			await _press(hud.btn_dodge)
		await _wait(1.0)
	_say("touch: LAND", land and e.phase == "ground", e.refused)
	await _wait(1.0)
	await _press(hud.btn_interact)
	await _wait(1.6)
	_say("touch: off the eagle", not pl.saddle.on)
	var c := _rj.car as Offroader
	pl.teleport_to(c.global_position + -c.global_basis.x * 1.9 + Vector3.UP * 0.4)
	await _wait(0.8)
	await _press(hud.btn_interact)
	await _wait(1.2)
	_say("touch: in the off-roader", pl.vehicle == c)
	from = c.global_position
	await _press(hud.drive_pad.gas, 3.0)
	_say("touch: gas pedal held", c.global_position.distance_to(from) > 4.0, "%.0f m" % c.global_position.distance_to(from))
	# the wheel's rim dragged a quarter round with one finger, gas with another
	var gas := hud.drive_pad.gas.get_global_rect()
	var rim := hud.drive_pad.wheel.get_global_rect()
	var out := Vector2.UP * rim.size.x * 0.42
	_finger(gas.get_center(), true, 5)
	_finger(rim.get_center() + out, true, 6)
	for i in 6:
		var d := InputEventScreenDrag.new()
		d.index = 6
		d.position = rim.get_center() + out.rotated(0.26 * (i + 1))
		d.relative = d.position - (rim.get_center() + out.rotated(0.26 * i))
		_t.get_viewport().push_input(d, true)
		await _wait(0.1)
	_say("touch: the wheel turned right", hud.drive_pad.wheel.output > 0.2 and absf(c.steering) > 0.02, "%.2f, wheels %.2f" % [hud.drive_pad.wheel.output, c.steering])
	_finger(rim.get_center(), false, 6)
	_finger(gas.get_center(), false, 5)
	var fast := c.linear_velocity.length()
	await _press(hud.drive_pad.brake, 1.0)
	_say("touch: brake pedal held", c.linear_velocity.length() < fast * 0.6, "%.1f to %.1f m/s" % [fast, c.linear_velocity.length()])
	await _wait(1.0)
	await _press(hud.btn_interact)
	await _wait(1.0)
	_say("touch: out of it", pl.vehicle == null)
