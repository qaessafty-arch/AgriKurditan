class_name SideStep
extends SkeletonModifier3D
## Turns the stride of a walk without turning the hips after it. The
## library has no clip of a body stepping sideways, so each foot's swing is
## taken from the walk that is playing and laid along the way the body
## really moves, the knees still ahead. With it a rifleman keeps his chest
## and hips towards the aim while his feet carry him aside.
##
## Runs before FootLock, which then holds the planted foot where it is.

const PASS := 0.085            ## one foot goes by behind the other, not through it
const TOES := 0.35             ## how much of the turn the feet take
const RATE := 9.0

var turn := 0.0                ## radians from the hips to the way of travel
var _t := 0.0
var _model: CharacterModel
var _legs: Array = []          ## [[thigh, calf, foot, ball], ...]
var _pelvis := -1


func setup(m: CharacterModel) -> void:
	_model = m
	name = "SideStep"
	_pelvis = m.skeleton.find_bone(m.bone("pelvis"))
	for names: Array in FootLock.LEGS:
		var b: Array[int] = []
		for n: String in names:
			b.append(m.skeleton.find_bone(m.bone(n)))
		if not b.has(-1):
			_legs.append(b)


## Where a foot goes that the clip has at `p` (from under the hips), for a
## stride turned by `t`.
static func laid(p: Vector3, t: float) -> Vector3:
	var aside := absf(sin(t))
	var stance := p.x * lerpf(1.0, 0.75, aside)
	var out := Vector3(stance, p.y, 0.0) + Vector3(sin(t), 0.0, cos(t)) * p.z
	out.z -= PASS * sin(t) * signf(p.x)
	return out


func _process_modification_with_delta(delta: float) -> void:
	_t = lerp_angle(_t, turn, 1.0 - exp(-RATE * delta))
	var sk := get_skeleton()
	if absf(_t) < 0.02 or _pelvis < 0:
		return
	var hip := sk.get_bone_global_pose(_pelvis).origin
	for b: Array[int] in _legs:
		var f := sk.get_bone_global_pose(b[2])
		var p := Vector3(f.origin.x - hip.x, f.origin.y, f.origin.z - hip.z)
		FootLock.reach(sk, b, laid(p, _t) - p)
		var g := sk.get_bone_global_pose(b[2])
		sk.set_bone_global_pose(b[2], Transform3D(Basis(Vector3.UP, _t * TOES) * g.basis, g.origin))
