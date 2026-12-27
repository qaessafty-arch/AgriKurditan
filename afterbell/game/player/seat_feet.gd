class_name SeatFeet
extends SkeletonModifier3D
## The boots of somebody on a cab's seat stand on its floor, the knees up. The
## driving clip was made for a lower car: in ours the feet hung 20 cm through
## the floor (B42). In the skeleton's space, which sits where the seat is.

const FLOOR := 0.125           ## the cab's floor over the seat's own origin, m
const ANKLE := 0.10
const AHEAD := 0.30            ## where the ankles are; the hips are at -0.31
const APART := 0.13

var _legs: Array = []
var _w := 0.0


static func put(m: CharacterModel, on: bool) -> void:
	if m == null or m.skeleton == null:
		return
	var f := m.skeleton.get_node_or_null(^"SeatFeet") as SeatFeet
	if f == null:
		if not on:
			return
		f = SeatFeet.new()
		f.name = "SeatFeet"
		for names: Array in FootLock.LEGS:
			var b: Array[int] = []
			for n: String in names:
				b.append(m.skeleton.find_bone(n))
			f._legs.append(b)
		m.skeleton.add_child(f)
	f.active = on
	f._w = 0.0


func _process_modification_with_delta(delta: float) -> void:
	_w = minf(1.0, _w + delta / 0.5)
	var sk := get_skeleton()
	for n in _legs.size():
		var b: Array[int] = _legs[n]
		var side := 1.0 if n == 0 else -1.0     # left is +X
		var foot := sk.get_bone_global_pose(b[2])
		var to := foot.origin.lerp(Vector3(side * APART, FLOOR + ANKLE, AHEAD), _w)
		FootLock.reach(sk, b, to - foot.origin)
		foot = sk.get_bone_global_pose(b[2])
		# the sole on the sloping boards, toes a little up and out
		var toe := (sk.get_bone_global_pose(b[3]).origin - foot.origin).normalized()
		var want := Vector3(side * 0.14, -0.30, 1.0).normalized()
		sk.set_bone_global_pose(b[2], Transform3D(FootLock._turn(toe, toe.slerp(want, _w)) * foot.basis, foot.origin))
