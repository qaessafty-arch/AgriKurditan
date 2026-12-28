class_name FootGround
extends SkeletonModifier3D
## Fits the feet to the ground they are on: each boot finds the height and
## the slope under it, the hips come down to the lower foot, the sole turns
## with the slope, and the toes lie flat while the heel is up. The clips were
## recorded on a level floor, so without this a boot goes 3 to 8 cm into a
## hill on one side and hangs over it on the other.
##
## Runs last on the legs, after FootLock and FeetRest have placed them. Two
## short rays a frame, and only near the camera (CharacterModel.far).

const UP := 0.55               ## m above the body's floor a ray starts
const DOWN := 0.6              ## and how far below it ends
const MOST := 0.34             ## a foot is not moved further than this up or down, m
const DROP := 0.3              ## the hips come down at most this far, m
const TILT := 0.6              ## the sole turns at most this far, radians
const QUICK := 16.0            ## how fast a foot takes a new height
const HIPS := 9.0              ## how fast the hips do
const SEATED := 0.72           ## hips lower than this share of their height: kneeling, sitting, lying
const ANKLE := 0.1            ## m from the sole to the ankle
const TOE_LOW := 0.05          ## the ball this near the ground presses the toes flat, m
const TOE_BEND := 0.95         ## the toes bend up at most this far, radians
const TOE_CURL := 0.06         ## and when nothing presses them, radians

## Set each frame by the animator: on the ground, on their own feet.
var on := false
var crouched := false          ## low, but still on their feet
var _model: CharacterModel
var _legs: Array = []          ## {b: [thigh, calf, foot, ball], up, n (skeleton space)}
var _hips := -1
var _hip_rest := 1.0
var _drop := 0.0
var _w := 0.0
var _query := PhysicsRayQueryParameters3D.new()


func setup(m: CharacterModel) -> void:
	_model = m
	name = "FootGround"
	var sk := m.skeleton
	_hips = sk.find_bone("pelvis")
	_hip_rest = sk.get_bone_global_rest(_hips).origin.y
	_query.collision_mask = 1
	for names: Array in FootLock.LEGS:
		var b: Array[int] = []
		for n: String in names:
			b.append(sk.find_bone(n))
		if b.has(-1):
			continue
		var foot := sk.get_bone_global_rest(b[2])
		_legs.append({"b": b, "up": 0.0, "n": Vector3.UP, "low": sk.get_bone_global_rest(b[3]).origin.y,
			"toe": foot.basis.inverse() * sk.get_bone_global_rest(b[3]).basis})


func _process_modification_with_delta(delta: float) -> void:
	var sk := get_skeleton()
	if sk == null or _hips < 0:
		return
	var hips := sk.get_bone_global_pose(_hips)
	var want := 1.0 if on and not _model.far and (crouched or hips.origin.y > _hip_rest * SEATED) and not _held(sk) else 0.0
	if want > 0.0 and _w <= 0.0:
		_drop = 0.0
	_w = move_toward(_w, want, delta * 6.0)
	if _w <= 0.0:
		_drop = 0.0
		for l: Dictionary in _legs:
			l.up = 0.0
			l.n = Vector3.UP
		return
	var xf := SmoothStep.at(sk)
	var inv := xf.affine_inverse()
	var quick := 1.0 - exp(-QUICK * delta)
	var low := 0.0
	for l: Dictionary in _legs:
		var spot := xf * sk.get_bone_global_pose(l.b[2]).origin
		var hit := _ground(spot, xf.origin.y)
		var up := 0.0
		var n := Vector3.UP
		if not hit.is_empty():
			up = clampf((hit.position as Vector3).y - xf.origin.y, -MOST, MOST)
			n = hit.normal
			# the ankle stands over the sole square to the slope, not straight up
			up += ANKLE * (1.0 / maxf(n.y, 0.6) - 1.0)
			var lean := Vector3.UP.angle_to(n)
			if lean > 1.0:                     # the face of a wall or a step, not a slope
				n = Vector3.UP
			elif lean > TILT:
				n = Vector3.UP.slerp(n, TILT / lean)
		l.up = lerpf(l.up, up, quick)
		# (not slerp: two normals almost the same have no axis between them, and it says so each frame)
		l.n = (l.n as Vector3).lerp((inv.basis * n).normalized(), quick).normalized()
		low = minf(low, l.up)
	_drop = lerpf(_drop, maxf(low, -DROP), 1.0 - exp(-HIPS * delta))
	hips.origin.y += _drop * _w
	sk.set_bone_global_pose(_hips, hips)
	for l: Dictionary in _legs:
		var b: Array[int] = l.b
		FootLock.reach(sk, b, Vector3(0.0, (float(l.up) - _drop) * _w, 0.0))
		var foot := sk.get_bone_global_pose(b[2])
		var turn := Basis.IDENTITY.slerp(FootLock._turn(Vector3.UP, l.n), _w)
		sk.set_bone_global_pose(b[2], Transform3D(turn * foot.basis, foot.origin))
		_toes(sk, l)


## In a saddle, on a seat or on their belly the feet have a place already.
func _held(sk: Skeleton3D) -> bool:
	for c in sk.get_children():
		if (c is RiderPose or c is RestPose or c is PronePose) and (c as SkeletonModifier3D).active and (c as SkeletonModifier3D).influence > 0.0:
			return true
	return false


func _ground(at: Vector3, floor_y: float) -> Dictionary:
	_query.from = Vector3(at.x, floor_y + UP, at.z)
	_query.to = Vector3(at.x, floor_y - DOWN, at.z)
	var body := _model.get_parent() as CollisionObject3D
	_query.exclude = [body.get_rid()] if body else []
	return get_world_3d().direct_space_state.intersect_ray(_query)


## The toes: flat on the ground while the ball carries and the heel is up,
## and nearly straight in the boot while nothing presses them.
func _toes(sk: Skeleton3D, l: Dictionary) -> void:
	var b: Array[int] = l.b
	var foot := sk.get_bone_global_pose(b[2])
	var ball := sk.get_bone_global_pose(b[3])
	var straight: Basis = foot.basis.orthonormalized() * (l.toe as Basis)
	var n: Vector3 = l.n
	var fore := _fore(straight, n)
	# how far the boot points down (+) or up (-) from the ground's own plane
	var down := asin(clampf(-fore.dot(n), -1.0, 1.0))
	var near := 1.0 - smoothstep(TOE_LOW * 0.5, TOE_LOW * 1.6, ball.origin.y - float(l.low) - float(l.up) * _w)
	var bend := clampf(down, 0.0, TOE_BEND) * near
	var now := asin(clampf(_fore(ball.basis, n).dot(n), -1.0, 1.0)) + down
	bend = maxf(bend, clampf(now, 0.0, TOE_CURL))
	var side := fore.cross(n)
	if side.length_squared() < 1e-6:
		return
	var set_to := Basis(side.normalized(), bend) * straight
	var from := ball.basis.orthonormalized()
	sk.set_bone_global_pose(b[3], Transform3D(Basis(Quaternion(from).slerp(Quaternion(set_to), _w)).scaled_local(ball.basis.get_scale()), ball.origin))


## The way the toes of `toe_basis` point: the bone's own length.
static func _fore(toe_basis: Basis, _n: Vector3) -> Vector3:
	return toe_basis.y.normalized()
