class_name CrouchPose
extends SkeletonModifier3D
## A crouch that stands on the ground. The library's clips were made on other
## legs: on ours both boots hang two to five centimetres over the floor, and
## the back is bent so far that the eyes look at the feet and a gun at the
## ready is in the face. The hips come down, each boot is set on the floor
## when he stays where he is, and the back is straightened.

const TIME := 0.2
const FLOAT := 0.018           ## how high the lower boot of the clips hangs, m
const BACK := [["spine_01", 0.2], ["spine_02", 0.22], ["spine_03", 0.14], ["neck_01", -0.06], ["Head", -0.1]]
const MOST := 0.12             ## a boot is not moved further than this, m

## Set each frame by the animator.
var on := false
var still := false
var down := 0.0
var _set := 0.0                ## how far the boots of somebody still are set down
var _back: Array = []
var _legs: Array = []
var _hips := -1


func setup(m: CharacterModel) -> void:
	name = "CrouchPose"
	var sk := m.skeleton
	_hips = sk.find_bone("pelvis")
	for e: Array in BACK:
		_back.append([sk.find_bone(e[0]), e[1]])
	for names: Array in FootLock.LEGS:
		var b: Array[int] = []
		for n: String in names:
			b.append(sk.find_bone(n))
		_legs.append([b, sk.get_bone_global_rest(b[3]).origin.y])


func _process_modification_with_delta(delta: float) -> void:
	down = move_toward(down, 1.0 if on else 0.0, delta / TIME)
	_set = move_toward(_set, 1.0 if on and still else 0.0, delta / TIME)
	if down <= 0.0:
		return
	var sk := get_skeleton()
	var prone := sk.get_node_or_null(^"PronePose") as PronePose
	var k := smoothstep(0.0, 1.0, down) * (1.0 - (prone.down if prone else 0.0))
	if k <= 0.0:
		return
	var hips := sk.get_bone_global_pose(_hips)
	hips.origin.y -= FLOAT * k
	sk.set_bone_global_pose(_hips, hips)
	for l: Array in _legs:
		var over := sk.get_bone_global_pose(l[0][3]).origin.y - float(l[1])
		if _set > 0.0 and absf(over) > 0.001:
			FootLock.reach(sk, l[0], Vector3(0.0, -clampf(over, -MOST, MOST) * _set * k, 0.0))
	for e: Array in _back:
		var g := sk.get_bone_global_pose(e[0])
		sk.set_bone_global_pose(e[0], Transform3D(Basis(Vector3.RIGHT, -float(e[1]) * k) * g.basis, g.origin))
