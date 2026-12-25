class_name PlayerHandling
extends RefCounted
## The player's side of Handling on the Rojan map: what they asked for, what
## the moment is like, whether there is something to rest the gun on, and the
## gun they had before this one. PlayerFirearm keeps one and asks it.

signal changed(style: String)

const FEEL := 0.2             ## seconds between two looks for a rest
const AHEAD := 0.95           ## how far off a rock or a sill may be
const BESIDE := 0.6           ## and the edge of a wall

var chosen := Handling.NATURAL
var style := "low_ready"
var last_gun := ""
var support := false
var _f: PlayerFirearm
var _t := 0.0


func _init(firearm: PlayerFirearm) -> void:
	_f = firearm


## The next style on the button, and its name for the player.
func cycle() -> String:
	chosen = Handling.after(chosen, _f.has_scope(), _f.player.saddle.on)
	_f.set_scoped(false)
	step(1.0)
	return "Natural hold" if chosen == Handling.NATURAL else str(Handling.STYLES[chosen].name)


## A hold the player chose keeps the gun up; the natural one lowers it.
func keeps_up() -> bool:
	return chosen != Handling.NATURAL and not _f.player.saddle.on


func now() -> Dictionary:
	var p := _f.player
	return {"up": _f.is_up(), "scoped": _f.scoped, "scope": _f.has_scope(), "riding": p.saddle.armed(),
		"short": GunModels.is_short(_f.gun.id), "speed": Vector2(p.velocity.x, p.velocity.z).length(), "support": support}


func step(delta: float) -> void:
	_t -= delta
	var n := now()
	if _t <= 0.0:
		_t = FEEL
		support = (bool(n.up) or bool(n.scoped)) and float(n.speed) < Handling.STILL and _rest()
		n.support = support
	if chosen == "canted" and not bool(n.scope):
		chosen = Handling.NATURAL     # this gun has no sight to look past
	var s := Handling.style(chosen, n)
	if s != style:
		style = s
		changed.emit(style)


## Something solid at the chest with a free view over it, or the edge of a
## wall at the shoulder. Lying down the ground does it already (stance).
func _rest() -> bool:
	var p := _f.player
	var cam := p.get_viewport().get_camera_3d()
	if cam == null or p.prone or p.vehicle or p.saddle.on:
		return false
	var dir := Vector3(-cam.global_basis.z.x, 0.0, -cam.global_basis.z.z).normalized()
	var low := 0.55 if p.crouching else 0.95
	var eye := 1.05 if p.crouching else 1.5
	var at := p.global_position
	if not _clear(at + Vector3.UP * eye, dir * 2.5):
		return false
	if not _clear(at + Vector3.UP * low, dir * AHEAD):
		return true
	var side := dir.cross(Vector3.UP)
	return not _clear(at + Vector3.UP * eye + dir * 0.3, side * BESIDE) or not _clear(at + Vector3.UP * eye + dir * 0.3, -side * BESIDE)


func _clear(from: Vector3, way: Vector3) -> bool:
	var q := PhysicsRayQueryParameters3D.create(from, from + way, 1)
	q.exclude = [_f.player.get_rid()]
	return _f.player.get_world_3d().direct_space_state.intersect_ray(q).is_empty()


func times(what: String) -> float:
	return Handling.of(style, what) if _f.gun_first else 1.0
