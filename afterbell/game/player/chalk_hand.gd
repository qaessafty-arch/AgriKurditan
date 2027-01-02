class_name ChalkHand
extends SkeletonModifier3D
## A man's right hand at a board, wherever the chalk is (RojanFilm).

const TIME := 0.5

var at := Vector3.INF          ## the chalk's tip in the world; INF: the arm hangs
var hold := 0.0
var reached := INF             ## metres from the wrist, as it came out, to the chalk
var _last := Vector3.ZERO
var _b := []
var _len := []


static func of(m: CharacterModel) -> ChalkHand:
	var h := ChalkHand.new()
	h.name = "ChalkHand"
	h._b = ["upperarm_r", "lowerarm_r", "hand_r"].map(func(n: String) -> int: return m.skeleton.find_bone(n))
	var p := h._b.map(func(b: int) -> Vector3: return m.skeleton.get_bone_global_rest(b).origin)
	h._len = [p[0].distance_to(p[1]), p[1].distance_to(p[2])]
	m.skeleton.add_child(h)
	return h


func _process_modification_with_delta(delta: float) -> void:
	hold = move_toward(hold, 0.0 if at == Vector3.INF else 1.0, delta / TIME)
	if at != Vector3.INF:
		_last = at
	if hold <= 0.0 or -1 in _b:
		return
	var sk := get_skeleton()
	var inv := sk.global_transform.affine_inverse()
	var tip := inv * _last
	var a := sk.get_bone_global_pose(_b[0]).origin
	var own := sk.get_bone_global_pose(_b[2]).origin
	# the wrist lies behind the fingers, and a little under them
	var wrist := own.lerp(tip + (a - tip).normalized() * 0.13 + Vector3(0.0, -0.05, 0.0), smoothstep(0.0, 1.0, hold))
	WheelHands._aim(sk, _b[0], _b[1], RifleHold.elbow_at(a, wrist, _len[0], _len[1], Vector3(-0.6, -1.0, -0.1)))
	WheelHands._aim(sk, _b[1], _b[2], wrist)
	reached = sk.get_bone_global_pose(_b[2]).origin.distance_to(tip)
	var kids := sk.get_bone_children(_b[2])
	if not kids.is_empty():
		var g := sk.get_bone_global_pose(_b[2])
		var way := (sk.get_bone_global_pose(kids[0]).origin - g.origin).normalized()
		g.basis = FootLock._turn(way, way.lerp((tip - g.origin).normalized(), hold)) * g.basis
		sk.set_bone_global_pose(_b[2], g)
