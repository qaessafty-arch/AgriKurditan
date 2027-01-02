class_name RestPose
extends SkeletonModifier3D
## Sits a body on the floor with its legs crossed and its hands on its knees,
## or lays it on its back. The library has no clip of either: the hips are
## set down, the legs folded or stretched by two-bone reach, over whatever
## the clip does. PlayerSeat asks for it.

const TIME := 0.8
const HIPS := {"floor": 0.13, "bed": 0.105}
const ARMS := [["upperarm_l", "lowerarm_l", "hand_l"], ["upperarm_r", "lowerarm_r", "hand_r"]]
const BACK := ["spine_01", "spine_02", "spine_03", "neck_01", "Head"]

var how := ""                  ## "floor", "bed" or "" for up again
var down := 0.0
var _last := "floor"
var _model: CharacterModel
var _legs: Array = []
var _arms: Array = []
var _back: Array[int] = []
var _hips := -1


func setup(m: CharacterModel) -> void:
	_model = m
	name = "RestPose"
	_hips = m.skeleton.find_bone("pelvis")
	for names: Array in FootLock.LEGS:
		_legs.append(names.map(func(n: String) -> int: return m.skeleton.find_bone(n)))
	for names: Array in ARMS:
		_arms.append(names.map(func(n: String) -> int: return m.skeleton.find_bone(n)))
	for n: String in BACK:
		_back.append(m.skeleton.find_bone(n))


static func of(m: CharacterModel) -> RestPose:
	var p := m.skeleton.get_node_or_null(^"RestPose") as RestPose
	if p == null:
		p = RestPose.new()
		p.setup(m)
		m.skeleton.add_child(p)
	# after what keeps a standing man's feet on the ground, which bent the
	# knees of one lying down
	m.skeleton.move_child(p, -1)
	return p


func _process_modification_with_delta(delta: float) -> void:
	down = move_toward(down, 0.0 if how == "" else 1.0, delta / TIME)
	if how != "":
		_last = how
	if down <= 0.0 or _hips < 0:
		return
	var k := smoothstep(0.0, 1.0, down)
	var sk := get_skeleton()
	var bed := _last == "bed"
	var stood := sk.get_bone_global_pose(_hips)
	var rest := sk.get_bone_global_rest(_hips)
	var lie := Basis(Vector3.RIGHT, deg_to_rad(-88.0 if bed else -6.0)) * rest.basis
	var to := Vector3(0.0, HIPS[_last], 0.0)
	var sink := stood.origin.lerp(to, k)
	var tip := smoothstep(0.2, 1.0, down) if bed else k
	sk.set_bone_global_pose(_hips, Transform3D(Basis(stood.basis.get_rotation_quaternion().slerp(lie.get_rotation_quaternion(), tip)), sink))
	for i in _back.size():
		# straight up from the hips, the head a little forward again
		var b := _back[i]
		sk.set_bone_pose_rotation(b, sk.get_bone_pose_rotation(b).slerp(sk.get_bone_rest(b).basis.get_rotation_quaternion(), k * 0.85))
		var g := sk.get_bone_global_pose(b)
		sk.set_bone_global_pose(b, Transform3D(Basis(Vector3.RIGHT, (0.035 if not bed else (0.12 if i > 2 else 0.0)) * k) * g.basis, g.origin))
	for n in 2:
		var side := 1.0 if n == 0 else -1.0       # left is +X
		var hip := sk.get_bone_global_pose(_legs[n][0]).origin
		if bed:
			_reach(sk, _legs[n], Vector3(hip.x + side * 0.06, 0.075, hip.z + 0.84), Vector3(side * 0.3, 1.0, 0.0), k, 0.992)
			_toe(sk, _legs[n], Vector3(side * 0.35, 0.92, 0.2), k)
			var sh := sk.get_bone_global_pose(_arms[n][0]).origin
			_reach(sk, _arms[n], Vector3(sh.x + side * 0.16, 0.07, sh.z + 0.6), Vector3(side, 0.1, 0.0), k, 0.97)
		else:
			# one shin in front of the other, the knees low and wide
			_reach(sk, _legs[n], Vector3(-side * 0.15, 0.085 + 0.03 * n, 0.22 + 0.10 * n), Vector3(side, 0.05, 0.30), k, 1.0)
			_toe(sk, _legs[n], Vector3(-side, -0.2, -0.05 if n == 1 else 0.3), k)
			var knee := sk.get_bone_global_pose(_legs[n][1]).origin
			_reach(sk, _arms[n], knee + Vector3(-side * 0.05, 0.11, -0.04), Vector3(side * 0.7, -0.5, -0.5), k, 0.98)


## Bends the limb `b` so its end comes to `at`, the joint toward `pole`.
func _reach(sk: Skeleton3D, b: Array, at: Vector3, pole: Vector3, k: float, most: float) -> void:
	var a := sk.get_bone_global_pose(b[0]).origin
	var l1 := sk.get_bone_global_rest(b[0]).origin.distance_to(sk.get_bone_global_rest(b[1]).origin)
	var l2 := sk.get_bone_global_rest(b[1]).origin.distance_to(sk.get_bone_global_rest(b[2]).origin)
	var to := sk.get_bone_global_pose(b[2]).origin.lerp(a + (at - a).limit_length((l1 + l2) * minf(most, 0.995)), k)
	var joint := RifleHold.elbow_at(a, to, l1, l2, pole)
	_aim(sk, b[0], sk.get_bone_global_pose(b[1]).origin - a, joint - a)
	var j := sk.get_bone_global_pose(b[1]).origin
	_aim(sk, b[1], sk.get_bone_global_pose(b[2]).origin - j, to - j)


func _toe(sk: Skeleton3D, b: Array, along: Vector3, k: float) -> void:
	var f := sk.get_bone_global_pose(b[2])
	var toe := (sk.get_bone_global_pose(b[3]).origin - f.origin).normalized()
	sk.set_bone_global_pose(b[2], Transform3D(FootLock._turn(toe, toe.slerp(along.normalized(), k)) * f.basis, f.origin))


func _aim(sk: Skeleton3D, i: int, from: Vector3, to: Vector3) -> void:
	var g := sk.get_bone_global_pose(i)
	sk.set_bone_global_pose(i, Transform3D(FootLock._turn(from, to) * g.basis, g.origin))
