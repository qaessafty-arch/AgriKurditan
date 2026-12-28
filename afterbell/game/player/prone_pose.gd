class_name PronePose
extends SkeletonModifier3D
## Lays a body on its front, propped on its elbows, and crawls it. The
## library has no clip of it: the hips are lowered and tipped forward, the
## back and neck raised to look ahead, and the knees drawn up in turn to
## the side as it moves. The skeleton itself stays upright, so RifleHold,
## which runs next, puts the rifle to the shoulder as ever.

const DOWN_TIME := 0.75
const HIPS_UP := 0.13          ## the hips' height above the ground, metres
const BACK := [["spine_01", 0.1], ["spine_02", 0.13], ["spine_03", 0.1], ["neck_01", 0.36], ["Head", 0.5]]
const STRIDE := 0.62           ## metres crawled in one drawing-up of a knee

var on := false
var down := 0.0                ## how far it has got, 0..1
var pace := 0.0                ## m/s along the ground
var _went := 0.0
var _model: CharacterModel
var _b := {}
var _legs: Array = []
var _arms: Array = []
var _lean := 0.0
var _up := Vector3.UP          ## the ground's, in the skeleton's space
var _query := PhysicsRayQueryParameters3D.new()


func setup(m: CharacterModel) -> void:
	_model = m
	name = "PronePose"
	for e: Array in BACK:
		_b[e[0]] = m.skeleton.find_bone(e[0])
	_query.collision_mask = 1
	for names: Array in GroundArms.WRISTS:
		_arms.append(names.map(func(n: String) -> int: return m.skeleton.find_bone(n)))
	_b["pelvis"] = m.skeleton.find_bone("pelvis")
	for names: Array in FootLock.LEGS:
		var b: Array[int] = []
		for n: String in names:
			b.append(m.skeleton.find_bone(n))
		_legs.append(b)


## Adds one to `m` ahead of everything that corrects the pose, once.
static func of(m: CharacterModel) -> PronePose:
	var p := m.skeleton.get_node_or_null(^"PronePose") as PronePose
	if p == null:
		p = PronePose.new()
		p.setup(m)
		m.skeleton.add_child(p)
		m.skeleton.move_child(p, 0)
	return p


func _process_modification_with_delta(delta: float) -> void:
	down = move_toward(down, 1.0 if on else 0.0, delta / DOWN_TIME)
	var hold := RojanKit.hold_of(_model)
	if hold:
		hold.lying = down
		hold.floor_up = _up
	if down <= 0.0:
		return
	var k := smoothstep(0.0, 1.0, down)
	var sk := get_skeleton()
	_went += pace * delta
	var phase := _went / STRIDE * PI
	var moving := clampf(absf(pace) / 0.4, 0.0, 1.0)
	_lean = lerpf(_lean, sin(phase) * moving, 1.0 - exp(-10.0 * delta))
	# the legs as the clip has them, before the hips take them along
	var stood := sk.get_bone_global_pose(_b["pelvis"])
	var flat := Basis(Vector3.UP, 0.1 * _lean) * Basis(Vector3.RIGHT, deg_to_rad(86.0)) * Basis(Vector3.UP, 0.12 * _lean)
	var rest := sk.get_bone_global_rest(_b["pelvis"])
	var lying := Transform3D(flat * rest.basis, Vector3(0.0, HIPS_UP, -0.42))
	# down by way of the knees: the hips sink first, then tip
	var sink := stood.origin.lerp(lying.origin, k)
	sink.y = lerpf(stood.origin.y, lying.origin.y, smoothstep(0.0, 0.85, down))
	var tip := smoothstep(0.25, 1.0, down)
	var b := Basis(stood.basis.get_rotation_quaternion().slerp(lying.basis.get_rotation_quaternion(), tip))
	sk.set_bone_global_pose(_b["pelvis"], Transform3D(b, sink))
	for e: Array in BACK:
		# straight from the hips, whatever bend the clip had there
		var i: int = _b[e[0]]
		sk.set_bone_pose_rotation(i, sk.get_bone_pose_rotation(i).slerp(sk.get_bone_rest(i).basis.get_rotation_quaternion(), tip))
		var g := sk.get_bone_global_pose(i)
		sk.set_bone_global_pose(i, Transform3D(Basis(Vector3.RIGHT, -float(e[1]) * tip) * g.basis, g.origin))
	for n in _legs.size():
		var side := 1.0 if n == 0 else -1.0     # left is +X
		_leg(sk, _legs[n], side, tip, maxf(0.0, _lean * side) * tip)
	# the whole of him along the ground, not level over a slope
	_feel(sk, delta)
	var hips := sk.get_bone_global_pose(_b["pelvis"])
	sk.set_bone_global_pose(_b["pelvis"], Transform3D(Basis.IDENTITY.slerp(FootLock._turn(Vector3.UP, _up), tip), Vector3.ZERO) * hips)
	GroundArms.rest(sk, _arms, _up, _lean, smoothstep(0.35, 1.0, down))


## Which way the ground under him looks: his length and his width of it.
func _feel(sk: Skeleton3D, delta: float) -> void:
	var xf := SmoothStep.at(sk)
	var at: Array[Vector3] = []
	for v: Vector3 in [Vector3(0.0, 0.0, 0.45), Vector3(0.0, 0.0, -1.1), Vector3(0.3, 0.0, 0.0), Vector3(-0.3, 0.0, 0.0)]:
		var p := xf * v
		_query.from = p + Vector3.UP * 0.7
		_query.to = p + Vector3.DOWN * 0.9
		var body := _model.get_parent() as CollisionObject3D
		_query.exclude = [body.get_rid()] if body else []
		var hit := get_world_3d().direct_space_state.intersect_ray(_query)
		at.append(xf.affine_inverse() * (hit.position as Vector3) if not hit.is_empty() else v)
	var n := (at[0] - at[1]).cross(at[2] - at[3]).normalized()
	n = Vector3.UP.slerp(n, minf(1.0, 0.6 / maxf(Vector3.UP.angle_to(n), 0.001)))
	_up = _up.slerp(n, 1.0 - exp(-12.0 * delta)).normalized()


## One leg, out straight behind and a little apart; `up` draws the knee up
## to the side.
func _leg(sk: Skeleton3D, b: Array, side: float, tip: float, up: float) -> void:
	if tip <= 0.0:
		return
	var hip := sk.get_bone_global_pose(b[0]).origin
	var l1 := sk.get_bone_global_rest(b[0]).origin.distance_to(sk.get_bone_global_rest(b[1]).origin)
	var l2 := sk.get_bone_global_rest(b[1]).origin.distance_to(sk.get_bone_global_rest(b[2]).origin)
	var ankle := Vector3(hip.x + side * (0.13 + 0.12 * up), 0.1, hip.z - (l1 + l2) * lerpf(0.985, 0.62, up))
	var now := sk.get_bone_global_pose(b[2]).origin
	var to := now.lerp(ankle, tip)
	to.y = maxf(to.y, 0.08)
	var knee := RifleHold.elbow_at(hip, to, l1, l2, Vector3(side, 0.12, 0.0))
	_aim(sk, b[0], sk.get_bone_global_pose(b[1]).origin - hip, knee - hip, side * tip * 0.5)
	var k := sk.get_bone_global_pose(b[1]).origin
	_aim(sk, b[1], sk.get_bone_global_pose(b[2]).origin - k, to - k, 0.0)
	# toes out along the ground
	var f := sk.get_bone_global_pose(b[2])
	var toe := (sk.get_bone_global_pose(b[3]).origin - f.origin).normalized()
	var turn := FootLock._turn(toe, toe.lerp(Vector3(side * 0.6, -0.35, -0.75).normalized(), tip).normalized())
	sk.set_bone_global_pose(b[2], Transform3D(turn * f.basis, f.origin))


func _aim(sk: Skeleton3D, i: int, from: Vector3, to: Vector3, roll: float) -> void:
	var g := sk.get_bone_global_pose(i)
	sk.set_bone_global_pose(i, Transform3D(FootLock._turn(from, to) * Basis(from.normalized(), -roll) * g.basis, g.origin))
