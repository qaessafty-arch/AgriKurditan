class_name RojanGlasses
extends CanvasLayer
## The binoculars, and watching animals (docs/HUNTING.md). Raised from the
## pack, with a key or the button: the view comes nearer and names the animal
## in the middle, how far it is and what it is doing. What is watched unaware,
## with the glasses or near by with bare eyes, goes into the hunting journal.
##
## Alone only, like the tracks. Nothing here changes what an animal does.

signal watched_one(animal: RojanAnimal, doing: String)

const ZOOM := [5.0, 9.0]
const FAR := 470.0             ## with the glasses; RojanWildlife wakes nothing further off
const NEAR := 75.0             ## with bare eyes
const EVERY := 0.5
const HOLD := 0.4              ## seconds the gamepad's first person button is held for the glasses
const DOING := {RojanAnimal.State.DRINK: "drink", RojanAnimal.State.REST: "rest", RojanAnimal.State.FLEE: "run", RojanAnimal.State.GUARD: "warn",
	RojanAnimal.State.STALK: "hunt", RojanAnimal.State.EAT: "hunt", RojanAnimal.State.CHASE: "hunt", RojanAnimal.State.ALERT: "watch", RojanAnimal.State.LISTEN: "watch"}
const WORDS := {"feed": "feeding", "drink": "drinking", "rest": "lying down", "watch": "keeping watch", "walk": "walking", "run": "running", "warn": "warning someone off", "hunt": "hunting"}

var rojan: Rojan
var up := false
var step := 0
var target: RojanAnimal
var _mask: Control
var _name: Label
var _said: Label
var _t := 0.0
var _held := -1.0             ## how long it is held so far


func setup(p_rojan: Rojan) -> RojanGlasses:
	rojan = p_rojan
	name = "Glasses"
	layer = 4
	return self


func _ready() -> void:
	_mask = Control.new()
	_mask.set_anchors_preset(Control.PRESET_FULL_RECT)
	_mask.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mask.draw.connect(_draw_mask)
	_mask.visible = false
	add_child(_mask)
	var col := VBoxContainer.new()
	col.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 70)
	col.grow_horizontal = Control.GROW_DIRECTION_BOTH
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mask.add_child(col)
	_name = UITheme.label("", UITheme.FONT_BODY, UITheme.TEXT)
	_said = UITheme.label("", UITheme.FONT_SMALL, UITheme.MUTED)
	for l: Label in [_name, _said]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col.add_child(l)
	rojan.wildlife.journal.learned.connect(func(line: String) -> void: rojan.hud.toast(line, 3.0))
	rojan.wildlife.handed_in.connect(func(_n: int) -> void: _settle())
	rojan.wildlife.lodge.interacted.connect(func(_p: Node) -> void: _settle())


## The lodge pays for what was learned.
func _settle() -> void:
	var pay := rojan.wildlife.journal.settle()
	if pay > 0 and rojan.market:
		rojan.market.earn(pay, "For what you learned")


func has_them() -> bool:
	return rojan.pack == null or not rojan.pack.stores or rojan.pack.pack.count("binoculars") > 0


func raise(on: bool) -> bool:
	var p := rojan.player
	if on and (not has_them() or p.vehicle or p.saddle.on or not p.is_alive() or p.firearm.scoped):
		if not has_them():
			rojan.hud.toast("You have no binoculars. The market sells them", 2.5)
		return false
	if on == up:
		return true
	up = on
	step = 0
	rojan.rig.scope = ZOOM[0] if on else 1.0
	_mask.visible = on
	_mask.queue_redraw()
	return true


## On a gamepad every button is taken: the one for first person, held for a
## moment, raises the binoculars; a short press still does what it did.
func _input(event: InputEvent) -> void:
	if not event is InputEventJoypadButton or not event.is_action(InputActions.VIEW) or not rojan.player or not rojan.player.input_enabled \
			or (rojan.land and rojan.land.planner.active()):
		return
	get_viewport().set_input_as_handled()
	if event.is_pressed():
		_held = 0.0
	elif _held >= 0.0:
		_held = -1.0
		FirstPerson.toggle()


func _hold(delta: float) -> void:
	if _held >= 0.0:
		_held += delta
		if _held > HOLD:
			_held = -1.0
			press()


func _unhandled_input(event: InputEvent) -> void:
	if not rojan.player or not rojan.player.input_enabled:
		return
	if event.is_action_pressed(InputActions.GLASSES):
		press()
	elif up and event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		step = 1 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 0
		rojan.rig.scope = ZOOM[step]
		get_viewport().set_input_as_handled()


## One press raises them, the next looks closer, the third puts them away.
func press() -> void:
	if not up:
		raise(true)
	elif step == 0:
		step = 1
		rojan.rig.scope = ZOOM[1]
	else:
		raise(false)


func _process(delta: float) -> void:
	var p := rojan.player
	if p == null or rojan.building:
		return
	_hold(delta)
	if up and (not p.input_enabled or p.vehicle or p.saddle.on or not p.is_alive() or p.firearm.scoped or Vector2(p.velocity.x, p.velocity.z).length() > 4.5):
		var gun := p.firearm.scoped
		raise(false)
		if gun:
			p.firearm.set_scoped(true)
	_t -= delta
	if _t > 0.0:
		return
	_t = EVERY
	WildAir.cloak = rojan.pack != null and rojan.pack.stores and rojan.pack.pack.count("field_cloak") > 0
	target = looked_at()
	_say()
	if target == null:
		return
	if rojan.tracks:
		rojan.tracks.seen_one(target)
	var what := doing(target)
	if target.state not in [RojanAnimal.State.FLEE, RojanAnimal.State.ALERT, RojanAnimal.State.LISTEN] or what == "run":
		rojan.wildlife.journal.watched(target.species, 0.0 if what == "run" else EVERY, what)
		watched_one.emit(target, what)
	if what == "drink":
		rojan.wildlife.journal.place("water", target.species, Vector2(target.global_position.x, target.global_position.z))


static func doing(a: RojanAnimal) -> String:
	return str(DOING.get(a.state, a.activity if a.activity != "" else "watch"))


## The living animal nearest the middle of the view, if it can be seen there.
func looked_at() -> RojanAnimal:
	var cam := rojan.get_viewport().get_camera_3d()
	if cam == null:
		return null
	var eye := cam.global_position
	var ahead := -cam.global_basis.z
	var far := (FAR if up else NEAR) * (0.45 if WildAir.weather == "fog" else 1.0)
	var best := 0.9975 if up else 0.93
	var out: RojanAnimal = null
	for a in rojan.wildlife.near(eye, far):
		var to := a.aim_point() - eye
		var dot := to.normalized().dot(ahead)
		if dot > best and RojanSoldier.clear_terrain(eye, a.aim_point() + Vector3.UP * 0.3):
			best = dot
			out = a
	return out


func _say() -> void:
	if not up:
		return
	_name.text = ""
	_said.text = "Look for animals at the wood's edge, by water and on the ridges"
	if target:
		var known := rojan.wildlife.journal.level(target.species) > 0
		_name.text = target.display_name() if known else "An animal you have not met before"
		_said.text = "%s, %d m" % [str(WORDS.get(doing(target), "keeping watch")).capitalize(), roundi(target.global_position.distance_to(rojan.player.global_position))]


## Two round windows with black about them.
func _draw_mask() -> void:
	var s := _mask.size
	var r := minf(s.y * 0.47, s.x * 0.3)
	var mid := s * 0.5
	var off := r * 0.62 if s.x > s.y else 0.0
	var ink := Color(0.01, 0.01, 0.012)
	var n := 64
	# above and below the two circles, slice by slice
	var x := 0.0
	var wide := s.x / (n * 3)
	while x < s.x:
		var c := x + wide * 0.5
		var open := 0.0
		for side: float in [-off, off]:
			var d := absf(c - mid.x - side)
			if d < r:
				open = maxf(open, sqrt(r * r - d * d))
		_mask.draw_rect(Rect2(x, 0.0, wide + 1.0, mid.y - open), ink)
		_mask.draw_rect(Rect2(x, mid.y + open, wide + 1.0, s.y - mid.y - open), ink)
		x += wide
	for k in 9:          # the soft edge of the glass
		for side: float in [-off, off]:
			var inner := acos(clampf(off / r, 0.0, 1.0)) if off > 0.0 else 0.0
			var a0 := (PI + inner if side < 0.0 else -PI + inner) if off > 0.0 else 0.0
			var from := inner if side < 0.0 else PI + inner
			if off == 0.0:
				from = a0
			_mask.draw_arc(mid + Vector2(side, 0.0), r - 1.5 - k * 3.0, from, from + TAU - inner * 2.0, 72, Color(ink, 0.5 * (1.0 - k / 9.0)), 3.5, true)
	for sgn: float in [-1.0, 1.0]:
		_mask.draw_line(mid + Vector2(sgn * r * 0.05, 0), mid + Vector2(sgn * r * 0.13, 0), Color(ink, 0.8), 1.5, true)
	_mask.draw_line(mid + Vector2(0, r * 0.05), mid + Vector2(0, r * 0.13), Color(ink, 0.8), 1.5, true)


func _exit_tree() -> void:
	WildAir.cloak = false
