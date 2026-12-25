class_name PlayerLow
extends RefCounted
## Lying down (Rojan): crouch and keep hold of the button to go flat, press
## it again to come up to a crouch, jump to stand. Flat, a player is hard to
## see and to hit, shoots steadier, and only crawls. While flat the player
## also counts as crouching, so all that asks about keeping low still holds.

signal changed(level: int)

const HOLD := 0.38             ## seconds the button is held before going flat
const CRAWL := 0.85            ## m/s
const HEIGHT := 0.62           ## of the body's capsule
const TURN := 3.0

var prone := false
var _p: Player
var _held := -1.0              ## seconds the button has been down, below 0 = up
var _stands := false           ## let go early, this press stands us up
var _told := false
var _level := 0


func _init(p: Player) -> void:
	_p = p


## 0 standing, 1 crouched, 2 flat.
func level() -> int:
	return 2 if prone else (1 if _p.crouching else 0)


func press() -> void:
	_held = 0.0
	_stands = false
	if prone:
		get_up()
		_held = -1.0
	elif _p.crouching:
		_stands = true          # unless it is held
	else:
		_p.set_crouch(true)
		if not _told and _p.crouching:
			_told = true
			Events.toast_requested.emit("Keep holding to lie down")


func release() -> void:
	if _held >= 0.0 and _stands:
		_p.set_crouch(false)
	_held = -1.0


## Flat on the ground, if there is ground and nothing else is going on.
func lie() -> bool:
	if prone:
		return true
	if _p.dead or not _p.is_on_floor() or _p.traversal.busy() or _p.hold_mode != "" or _p.vehicle or _p.saddle.on or _p.seat.on \
			or _p.mount_rider.riding() or _p.is_dodging() or not _p.set_crouch(true):
		return false
	prone = true
	_shape(HEIGHT)
	_p.animator.set_mode("ground")
	return true


## From flat to a crouch.
func get_up() -> void:
	if not prone:
		return
	prone = false
	_shape(Player.CROUCH_HEIGHT)
	if _p.crouching and _p.animator.mode == "ground":
		_p.animator.set_mode("crouch")


func _shape(h: float) -> void:
	(_p._body_shape.shape as CapsuleShape3D).height = h
	_p._body_shape.position.y = h * 0.5


func step(delta: float) -> void:
	if _held >= 0.0:
		_held += delta
		if _held >= HOLD:
			_held = -1.0
			lie()
	if prone and (not _p.crouching or _p.vehicle or _p.saddle.on or _p.seat.on or _p.dead):
		prone = false
	var pose := _p.model.skeleton.get_node_or_null(^"PronePose") as PronePose if _p.model and _p.model.skeleton else null
	if prone or pose:
		if pose == null:
			pose = PronePose.of(_p.model)
		pose.on = prone
		pose.pace = Vector2(_p.velocity.x, _p.velocity.z).length() if prone else 0.0
	if level() != _level:
		_level = level()
		changed.emit(_level)
