class_name EraShells
extends Node3D
## The besiegers' guns: a flash and smoke at the battery, the ball in the air,
## and stone thrown up where it lands. Solid shot, which breaks and does not
## burst. While something is being carried through it they come faster and
## near to the player; one who keeps moving is not hit.

signal near_miss                 ## it landed close enough to knock a load down

const REACH := 3.4
const FLIGHT := 1.5              ## seconds of warning in the air
const SPEED := 340.0

var guns: Array = []             ## Vector3: the muzzles
var field := Rect2()             ## where the balls fall
var target: Node3D
var every := 0.0                 ## seconds between shots; 0: silent
var hunting := false
var fired := 0
var ground := Callable()
var _left := 6.0
var _rng := RandomNumberGenerator.new()


func _init() -> void:
	name = "Shells"
	_rng.seed = 1610


func _process(delta: float) -> void:
	if every <= 0.0 or guns.is_empty() or target == null:
		return
	_left -= delta
	if _left <= 0.0:
		_left = (4.6 if hunting else every) * _rng.randf_range(0.8, 1.25)
		fire()


## Where the next ball comes down: at the player's heels while they carry
## something through it, and otherwise somewhere along the east walls.
func aim() -> Vector2:
	var p := Vector2(target.global_position.x, target.global_position.z)
	if hunting:
		return p + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(0.0, 2.2)
	for i in 12:
		var q := Vector2(_rng.randf_range(field.position.x, field.end.x), _rng.randf_range(field.position.y, field.end.y))
		if q.distance_to(p) > 14.0:
			return q
	return field.get_center()


func fire() -> void:
	fired += 1
	var gun: Vector3 = guns[_rng.randi() % guns.size()]
	_puff(gun)
	var at := aim()
	var heard := target.global_position.distance_to(gun) / SPEED
	_later(heard, func() -> void: Sfx.play_ui(&"shot_shotgun_far", -9.0))
	_later(maxf(0.1, FLIGHT - 0.9), func() -> void: Sfx.play_ui(&"whoosh_1", -8.0))
	_later(FLIGHT, land_at.bind(at))


func _later(t: float, what: Callable) -> void:
	var tw := create_tween()
	tw.tween_interval(maxf(0.01, t))
	tw.tween_callback(what)


func land_at(at: Vector2) -> void:
	var y: float = ground.call(at.x, at.y) if ground.is_valid() else 0.0
	var p := Vector3(at.x, y, at.y)
	var far := target.global_position.distance_to(p)
	if far < 130.0:
		Blast._earth(self, p, Color(0.44, 0.40, 0.35))
		VFX.dust(self, p + Vector3.UP * 0.4, 1.8, Color(0.60, 0.54, 0.46))
	Sfx.play_at(&"slam", p, 4.0, _rng.randf_range(0.75, 0.9))
	Sfx.play_at(&"impact_stone", p, 4.0, 0.7)
	if far < 40.0:
		Events.camera_shake_requested.emit(clampf(0.8 - far / 50.0, 0.05, 0.7))
	if far < REACH:
		near_miss.emit()


func _puff(at: Vector3) -> void:
	VFX.dust(self, at + Vector3.UP, 5.0, Color(0.72, 0.71, 0.69))
