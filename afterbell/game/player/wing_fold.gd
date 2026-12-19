class_name WingFold
extends SkeletonModifier3D
## Tucks the hero's wings against her back while she sits in a car, where
## spread they would poke out through the doors. Shrinks each wing's root
## bone; runs after the AnimationTree like any modifier. Does nothing on a
## model without wings.

const ROOTS := ["l_wing01_063", "r_wing01_069"]
const TUCKED := 0.18

var _roots: Array[int] = []


func setup() -> void:
	var sk := get_skeleton()
	if sk == null:
		return
	for n: String in ROOTS:
		var i := sk.find_bone(n)
		if i >= 0:
			_roots.append(i)


func has_wings() -> bool:
	return not _roots.is_empty()


func _process_modification() -> void:
	var sk := get_skeleton()
	if sk == null:
		return
	for i in _roots:
		sk.set_bone_pose_scale(i, Vector3.ONE * TUCKED)
