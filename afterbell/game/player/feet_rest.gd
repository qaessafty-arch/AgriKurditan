class_name FeetRest
extends SkeletonModifier3D
## The feet of somebody standing. They stay on the ground where they are while
## the body turns or comes to a stop, and when one is too far from where it
## belongs it takes a step there, one foot at a time. Without it people turn
## like figures on a plate and slide their feet together when they stop.

const STEP_TIME := 0.3
const LIFT := 0.07             ## how high a step goes, m
const FAR := 0.13              ## a foot this far from its place steps, m
const TWIST := 0.5             ## or turned this far from it, radians
const LOST := 0.75             ## further than this the body was moved, not walked
const FADE := 12.0             ## how fast it lets go once the body walks

## Set each frame by the animator.
var standing := false
var _model: CharacterModel
var _legs: Array = []          ## {b: [thigh, calf, foot, ball], at, yaw, from, from_yaw, t (0..1 of a step, 1 at rest), off, turn}
var _on := false


func setup(m: CharacterModel) -> void:
	_model = m
	name = "FeetRest"
	for names: Array in FootLock.LEGS:
		var b: Array[int] = []
		for n: String in names:
			b.append(m.skeleton.find_bone(m.bone(n)))
		if not b.has(-1):
			_legs.append({"b": b, "at": Vector3.ZERO, "yaw": 0.0, "from": Vector3.ZERO, "from_yaw": 0.0, "t": 1.0, "off": Vector3.ZERO, "turn": 0.0})


func stepping() -> bool:
	return _on and _legs.any(func(l: Dictionary) -> bool: return l.t < 1.0)


func _process_modification_with_delta(delta: float) -> void:
	var sk := get_skeleton()
	if sk == null:
		return
	var xf := sk.global_transform
	var hold := standing and not _model.far
	if not hold:
		_on = false
		var k := exp(-FADE * delta)
		for l: Dictionary in _legs:
			l.off = (l.off as Vector3) * k
			l.turn = float(l.turn) * k
			if (l.off as Vector3).length_squared() > 1e-6:
				_pose(sk, l, l.off, l.turn)
		return
	var body := xf.basis.get_euler().y
	var worst: Dictionary = {}
	var need := 1.0
	var busy := false
	for l: Dictionary in _legs:
		var home := xf * sk.get_bone_global_pose(l.b[2]).origin
		if not _on or home.distance_to(l.at) > LOST:
			# where the foot was seen last; one still in the air comes down in a step
			l.at = home + xf.basis * (l.off as Vector3)
			l.yaw = body + float(l.turn)
			l.t = 1.0
		if l.t < 1.0:
			busy = true
			continue
		var off := Vector2(home.x - l.at.x, home.z - l.at.z).length() / FAR
		off = maxf(off, absf(wrapf(body - float(l.yaw), -PI, PI)) / TWIST)
		if off > need:
			need = off
			worst = l
	_on = true
	if not busy and not worst.is_empty():
		worst.t = 0.0
		worst.from = worst.at
		worst.from_yaw = worst.yaw
	var inv := xf.basis.inverse()
	for l: Dictionary in _legs:
		var home := xf * sk.get_bone_global_pose(l.b[2]).origin
		var up := 0.0
		if l.t < 1.0:
			l.t = minf(1.0, float(l.t) + delta / STEP_TIME * clampf(need, 1.0, 1.6))
			var w := smoothstep(0.0, 1.0, l.t)
			l.at = (l.from as Vector3).lerp(home, w)
			l.yaw = lerp_angle(l.from_yaw, body, w)
			up = sin(float(l.t) * PI) * LIFT
		var d: Vector3 = l.at - home
		d.y = up
		l.off = inv * d
		l.turn = wrapf(float(l.yaw) - body, -PI, PI)
		_pose(sk, l, l.off, l.turn)


func _pose(sk: Skeleton3D, l: Dictionary, off: Vector3, turn: float) -> void:
	var b: Array[int] = l.b
	FootLock.reach(sk, b, off)
	if absf(turn) > 0.01:
		var g := sk.get_bone_global_pose(b[2])
		sk.set_bone_global_pose(b[2], Transform3D(Basis(Vector3.UP, turn) * g.basis, g.origin))
