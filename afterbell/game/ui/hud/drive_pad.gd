class_name DrivePad
extends Node
## The touch screen while driving (F107): a wheel, two arrows or the phone's
## own tilt to steer (controls/drive_steer), and two pedals, in place of the
## stick and the round GO and BRAKE. "stick" keeps what was there before.
## The HUD asks it to stand its controls; it takes away the ones it replaces.

const TILT := deg_to_rad(28.0)     ## the lean that is full lock, at a sensitivity of 1
const TILT_REST := deg_to_rad(2.0) ## a lean this small is a hand that shakes

var wheel := TouchWheel.new()
var gas := TouchPedal.new(InputActions.SHOOT, "gas", 1.75)
var brake := TouchPedal.new(InputActions.ATTACK, "brake", 1.4)
var on := false                ## in a vehicle, with pedals
var _lean := 0.0
var _tilting := false


func setup(root: Control) -> DrivePad:
	name = "DrivePad"
	wheel.layout_id = "wheel"
	gas.layout_id = "gas"
	brake.layout_id = "brake"
	for c in parts():
		c.visible = false
		root.add_child(c)
	return self


func parts() -> Array[TouchControl]:
	return [wheel, gas, brake]


static func way() -> String:
	return str(Settings.get_value("controls/drive_steer"))


## Where each stands: the wheel, the pedals and the round buttons that stay:
## [centre, half its size]. Shrinks until it fits between the edges and the
## panel, as HudPlaces does.
static func places(portrait: bool, sr: Rect2, s: float, left_handed: bool) -> Dictionary:
	var L := _at(portrait, sr, s, left_handed)
	while s > 0.55 and not fits(L, portrait, sr):
		s -= 0.05
		L = _at(portrait, sr, s, left_handed)
	return L


static func fits(L: Dictionary, portrait: bool, sr: Rect2) -> bool:
	var inner := sr.grow(-HudPlaces.EDGE_GAP)
	var taken: Array = HudPlaces.panels(portrait, sr, 1.0, true).values()
	taken.append(Rect2(RideHud.spot(portrait, sr), RideHud.SIZE))
	var boxes: Array[Rect2] = []
	for e: Array in L.values():
		var box := Rect2(e[0] - e[1], e[1] * 2.0)
		if not inner.encloses(box) or taken.any(func(t: Rect2) -> bool: return t.intersects(box)):
			return false
		if boxes.any(func(o: Rect2) -> bool: return o.grow(HudPlaces.MIN_GAP - 1.0).intersects(box)):
			return false
		boxes.append(box)
	return true


static func _at(portrait: bool, sr: Rect2, s: float, left_handed: bool) -> Dictionary:
	var narrow := portrait or sr.size.x < 1120.0      # the round ones over the pedals, not beside them
	var j := Vector2(sr.position.x + (156.0 if narrow else 178.0) * s, sr.end.y - (190.0 if portrait else 166.0) * s)
	var a := Vector2(sr.end.x - 78.0 * s, sr.end.y - 132.0 * s)
	var small := Vector2(40, 40) * s
	var L := {
		"wheel": [j, Vector2(124, 124) * s],
		"gas": [a, TouchPedal.half(56.0, 1.75) * s],
		"brake": [a + Vector2(-132, 20) * s, TouchPedal.half(56.0, 1.4) * s],
	}
	if narrow:
		L["jump"] = [a + Vector2(-20, -168) * s, small * 1.12]
		L["dodge"] = [a + Vector2(-132, -112) * s, small]
		L["reload"] = [a + Vector2(-132, -204) * s, small]
	else:
		L["jump"] = [a + Vector2(-246, 52) * s, small * 1.12]
		L["dodge"] = [a + Vector2(-246, -52) * s, small]
		L["reload"] = [a + Vector2(-152, -112) * s, small]
	if left_handed:
		for k: String in L:
			L[k][0] = Vector2(sr.position.x + sr.end.x - L[k][0].x, L[k][0].y)
	return L


## Stands the controls for this ride, or puts them away. `touch`: there are
## buttons on the screen at all.
func place(h: HUD, touch: bool, portrait: bool, sr: Rect2) -> void:
	on = touch and not h.editing and h.pedals() and way() != "stick"
	_tilting = on and way() == "tilt"
	for c in parts():
		c.visible = on
	if not on:
		_lean = 0.0
		return
	var L := places(portrait, sr, float(Settings.get_value("ui/button_scale")), bool(Settings.get_value("ui/left_handed")))
	wheel.visible = not _tilting
	wheel.arrows = way() == "arrows"
	for c in parts():
		c.place(L[c.layout_id][0], L[c.layout_id][1].x)
	h.joystick.visible = false
	h.btn_shoot.visible = false
	h.btn_attack.visible = false
	for b: TouchButton in [h.btn_jump, h.btn_dodge, h.btn_reload]:
		b.stand(L[b.layout_id][0], L[b.layout_id][1].x / TouchButton.DRAWN)
		b.visible = b != h.btn_reload or not wheel.visible or wheel.arrows      # the wheel's middle is the horn


func release() -> void:
	wheel.release()
	gas.release()
	brake.release()
	if _tilting:
		TouchWheel.steer(0.0)


## How far over the phone is leant, as a share of full lock, -1 .. 1 to the
## right; `g` is what the phone feels pull it down, x to its right side.
static func leant(g: Vector3, sensitivity: float) -> float:
	if g.length() < 1.0:
		return 0.0                 # no such sensor
	var a := asin(clampf(g.x / g.length(), -1.0, 1.0))
	return signf(a) * clampf((absf(a) - TILT_REST) / (TILT / sensitivity - TILT_REST), 0.0, 1.0)


func _process(delta: float) -> void:
	if not _tilting:
		return
	var g := Input.get_gravity()
	if g == Vector3.ZERO:
		g = Input.get_accelerometer()      # a phone without the finer sensor
	_lean = lerpf(_lean, leant(g, float(Settings.get_value("controls/steer_sensitivity"))), 1.0 - exp(-14.0 * delta))
	TouchWheel.steer(_lean)
