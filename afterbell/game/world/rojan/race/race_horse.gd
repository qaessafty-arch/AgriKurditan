class_name RaceHorse
extends RojanHorse
## A rival in the race (F72): the same horse the player rides, with the same
## paces, strength and ground to deal with, and somebody in its saddle who
## picks the line from gate to gate. Nothing pulls it along.

var gates: Array = []
var next := 1
var laps := 0
var nerve := 0.5               ## how freely its rider spends its strength, 0..1
var line := 0.0                ## how far to the side of a gate's middle it keeps, m
var racing := false
var behind := 0.0              ## how far behind the first it is, in gates
var done_at := 0.0
var person: CharacterModel
var _seated: RiderPose
var _animator: PlayerAnimator
var _spur := false
var _stuck := 0.0
var _tries := 0.0
var _again := false


func can_mount(_p: Player) -> bool:
	return false


## Puts `look` of `outfit` in the saddle.
func give_rider(outfit: String, look: int) -> void:
	person = CharacterModel.new()
	person.outfit = outfit
	person.outfit_variant = str(look)
	person.head = FieldClothes.others_head(outfit, look) if FieldClothes.is_field(outfit) else ""
	person.top_level = true
	add_child(person)
	_animator = PlayerAnimator.new()
	add_child(_animator)
	_animator.setup(person)
	_animator.set_mode("ride")
	_seated = RiderPose.give(person)
	_seated.begin(self, 1)


func _off_duty(delta: float) -> void:
	if not racing or gates.is_empty():
		super._off_duty(delta)
		return
	var g: Dictionary = gates[next]
	var here := Vector2(global_position.x, global_position.z)
	var to := _aim(g, here) - here
	var way := Vector3(to.x, 0.0, to.y).normalized()
	if refused != "" or _stuck > 0.0:
		if _stuck <= 0.0:     # round it, wider and by the other side each time
			_stuck = 1.4
			_tries += 1
		_stuck -= delta
		way = way.rotated(Vector3.UP, minf(0.7 + 0.35 * _tries, 2.4) * (1.0 if int(_tries) % 2 == 0 else -1.0))
	else:
		_tries = maxf(0.0, _tries - delta * 0.5)
	var turn := forward().signed_angle_to(way, Vector3.UP)
	var want := RaceRules.spur(nerve, stamina, turn, behind)
	_spur = want if want == _spur or stamina < 8.0 or stamina > 40.0 or absf(turn) > 0.5 else _spur
	ride_step(delta, way, _spur)
	if RaceRules.passed(g, here, Vector2(global_position.x, global_position.z)):
		next = (next + 1) % gates.size()
		_again = false
		if next == 1:
			laps += 1


## Where to ride for: onto the gate's own line well before it, then through.
## Past it on the wrong side of a pole, they come round and take it again.
func _aim(g: Dictionary, here: Vector2) -> Vector2:
	var way: Vector2 = g.way
	var mid: Vector2 = (g.at as Vector2) + way.orthogonal() * line
	var before := (here - mid).dot(way)
	if before > 0.5:
		_again = true
	if _again:
		var back := mid - way * 14.0
		if here.distance_to(back) > 5.0:
			return back
		_again = false
	return mid + way * (before * 0.45 if before < -8.0 else 6.0)


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	if person == null:
		return
	_seated.ride(delta)
	var s := seat()
	person.global_position = s.origin - s.basis.y.normalized() * PlayerSaddle.HIPS
	person.global_rotation = s.basis.orthonormalized().get_euler()
	_animator.update_locomotion(0.0, true, 0.0)
