class_name FootLock
extends SkeletonModifier3D
## Plants the feet. Animation retargeted onto a body with other leg
## proportions swings the foot along an arc, so even at the right playback
## rate the planted foot skates. While a foot is down this pins the ball of
## the foot where it touched the ground and bends the leg (two-bone IK) to
## keep it there; once the clip lifts the foot, the pin lets go and the
## correction fades out during the swing, where nobody sees it.
##
## Runs after the AnimationTree has posed the skeleton (a modifier is
## applied last). Cheap: two legs, a few vector ops each, no raycasts.

## Library (UAL) names of each leg's bones, mapped through the model.
const LEGS := [["thigh_l", "calf_l", "foot_l", "ball_l"], ["thigh_r", "calf_r", "foot_r", "ball_r"]]
## Height above the lowest the balls have lately been at which a ball
## counts as on the ground. (Clips plant the ball a few cm above its rest
## height, and differently per clip, so the floor is learnt as they play.)
const PLANT_HEIGHT := 0.045
## A pinned ball lets go only once it rises this high. The gap to
## PLANT_HEIGHT keeps the pin through the roll onto the toe; without it a
## sprinting foot, which spends its short contact just above PLANT_HEIGHT,
## skated through toe-off (0.9 m/s at a steady 60 fps).
const RELEASE_HEIGHT := 0.08
## How fast the learnt floor creeps up when no foot comes that low (m/s).
const FLOOR_RISE := 0.08
## A pin further than this from the animated foot lets go (sharp turns,
## stops), so the leg never stretches into a strange pose.
const MAX_REACH := 0.32
## How fast a released correction fades (per second).
const FADE := 14.0

var model: CharacterModel
## Off when airborne, swimming, giant or not moving (set by the player).
var planting := false

var _legs: Array = []   # per leg: {b: [thigh, calf, foot, ball], pin, off}
var _low := INF          # learnt planted height of the balls (skeleton space)


func setup(m: CharacterModel) -> void:
	model = m
	var sk := m.skeleton
	_legs.clear()
	for names: Array in LEGS:
		var b: Array[int] = []
		for n: String in names:
			b.append(sk.find_bone(m.bone(n)))
		if b.has(-1):
			continue
		_legs.append({
			"b": b,
			"pin": Vector3.INF,
			"off": Vector3.ZERO,
		})


func _process_modification_with_delta(delta: float) -> void:
	var sk := get_skeleton()
	if sk == null:
		return
	var xf := sk.global_transform
	var inv := xf.affine_inverse()
	var s := maxf(xf.basis.get_scale().y, 0.001)
	if not planting:
		_low = INF
	else:
		_low += FLOOR_RISE * delta
		for leg: Dictionary in _legs:
			_low = minf(_low, sk.get_bone_global_pose(leg.b[3]).origin.y)
	for leg: Dictionary in _legs:
		var b: Array[int] = leg.b
		var ball := sk.get_bone_global_pose(b[3]).origin
		var world := xf * ball
		var limit := RELEASE_HEIGHT if leg.pin != Vector3.INF else PLANT_HEIGHT
		var down := planting and ball.y < _low + limit
		var want := Vector3.ZERO
		if down:
			if leg.pin == Vector3.INF:
				leg.pin = world
			var d: Vector3 = leg.pin - world
			d.y = 0.0
			if d.length() > MAX_REACH * s:
				leg.pin = world   # too far: plant afresh here
				d = Vector3.ZERO
			want = d
			leg.off = want
		else:
			leg.pin = Vector3.INF
			leg.off = (leg.off as Vector3).lerp(Vector3.ZERO, clampf(FADE * delta, 0.0, 1.0))
			want = leg.off
		if want.length_squared() > 1e-8:
			# the offset in skeleton space (rotation and scale of the body)
			reach(sk, b, inv.basis * want)


## Bends thigh and calf so the foot moves by `off` (skeleton space), the
## knee staying in its plane and the foot keeping its animated rotation.
static func reach(sk: Skeleton3D, b: Array[int], off: Vector3) -> void:
	var u := sk.get_bone_global_pose(b[0])
	var l := sk.get_bone_global_pose(b[1])
	var f := sk.get_bone_global_pose(b[2])
	var a := u.origin.distance_to(l.origin)
	var c := l.origin.distance_to(f.origin)
	var target := f.origin + off
	var to_t := target - u.origin
	var dist := clampf(to_t.length(), absf(a - c) + 0.001, a + c - 0.001)
	if to_t.length_squared() < 1e-8:
		return
	var dir := to_t.normalized()
	# keep the knee on the side it already bends towards
	var knee_now := l.origin - u.origin
	var side := knee_now - dir * knee_now.dot(dir)
	if side.length_squared() < 1e-8:
		return
	side = side.normalized()
	var cos_h := clampf((a * a + dist * dist - c * c) / (2.0 * a * dist), -1.0, 1.0)
	var knee := u.origin + dir * (a * cos_h) + side * (a * sqrt(1.0 - cos_h * cos_h))
	var foot := u.origin + dir * dist
	var r1 := _turn(l.origin - u.origin, knee - u.origin)
	var nu := Transform3D(r1 * u.basis, u.origin)
	sk.set_bone_global_pose(b[0], nu)
	var l2 := sk.get_bone_global_pose(b[1])
	var r2 := _turn(r1 * (f.origin - l.origin), foot - l2.origin)
	sk.set_bone_global_pose(b[1], Transform3D(r2 * l2.basis, l2.origin))
	var f2 := sk.get_bone_global_pose(b[2])
	sk.set_bone_global_pose(b[2], Transform3D(f.basis, f2.origin))


## The shortest rotation taking direction `from` to direction `to`.
static func _turn(from: Vector3, to: Vector3) -> Basis:
	var a := from.normalized()
	var t := to.normalized()
	var axis := a.cross(t)
	var sl := axis.length()
	if sl < 1e-6:
		return Basis.IDENTITY
	return Basis(axis / sl, atan2(sl, a.dot(t)))
