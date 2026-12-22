class_name RifleHold
extends SkeletonModifier3D
## Puts a rifle in both hands. After the animation has posed the body, the
## chest turns towards the aim, the rifle goes to the shoulder (`raised`) or
## across the front (at the ready), and both arms are bent to reach its grip
## and fore-end (two-bone IK). Shots kick it, reloading works the bolt.
##
## Works in the skeleton's own space, where every Rojan body faces +Z and
## its left is +X. The rifle mesh hangs from RojanKit's chest attachment.

const TURN := 1.25                 ## furthest the chest and arms follow, radians
const RAISE_RATE := 6.0
const READY_DIR := Vector3(0.74, -0.46, 0.49)
## Along the barrel, as shares of the rifle's length from its middle.
const GRIP := -0.17
const FORE := 0.10
const BOLT := -0.11

var aim_dir := Vector3.FORWARD     ## world: where the barrel should point
var raised := false                ## at the shoulder, else at the ready
var reloading := 0.0               ## 0..1 through a reload, 0 = not
var held := true                   ## false hands the arms back to the clip
var up := 0.0                      ## how far it is raised now, 0..1
var _kick := 0.0
var _rifle: MeshInstance3D
var _carry := Transform3D.IDENTITY
var _centre := Vector3.ZERO
var _length := 1.1
var _b := {}                       ## bone name -> index
var _reach := {}                   ## "l"/"r" -> [upper arm, forearm] lengths


## Adds the hold to `model`, whose rifle hangs in `at` (rifle_attachment).
static func give(model: CharacterModel, at: BoneAttachment3D) -> RifleHold:
	var h := RifleHold.new()
	h.name = "RifleHold"
	h._rifle = at.get_node("Rifle") as MeshInstance3D
	h._carry = h._rifle.transform
	if h._rifle.mesh:
		var a := h._rifle.mesh.get_aabb()
		h._centre = a.get_center()
		h._length = a.size.x
	h.learn(model)
	model.skeleton.add_child(h)
	return h


## Finds the bones and measures the arms of `model`.
func learn(model: CharacterModel) -> void:
	var sk := model.skeleton
	for n: String in ["spine_02", "spine_03", "Head", "clavicle_l", "clavicle_r", "upperarm_l", "upperarm_r", "lowerarm_l", "lowerarm_r", "hand_l", "hand_r"]:
		_b[n] = sk.find_bone(model.bone(n))
	for s: String in ["l", "r"]:
		var a0 := sk.get_bone_global_rest(_b["upperarm_" + s]).origin
		var a1 := sk.get_bone_global_rest(_b["lowerarm_" + s]).origin
		var a2 := sk.get_bone_global_rest(_b["hand_" + s]).origin
		_reach[s] = [a0.distance_to(a1), a1.distance_to(a2)]


func fire() -> void:
	_kick = 1.0


## Where the muzzle is now, in the world.
func muzzle() -> Vector3:
	return _rifle.global_transform * (_centre + Vector3(_length * 0.5, 0.0, 0.0))


func _process_modification_with_delta(delta: float) -> void:
	if _rifle == null or not is_instance_valid(_rifle):
		return
	influence = move_toward(influence, 1.0 if held else 0.0, delta * 7.0)
	if influence <= 0.001:
		_rifle.transform = _carry
		return
	up = move_toward(up, 1.0 if raised and reloading <= 0.0 else 0.0, delta * RAISE_RATE)
	_kick = move_toward(_kick, 0.0, delta * 7.0)
	var sk := get_skeleton()
	var u := smoothstep(0.0, 1.0, up)
	var want := (sk.global_basis.inverse() * aim_dir).normalized()
	var yaw := clampf(atan2(want.x, want.z), -TURN, TURN)
	var pitch := clampf(asin(clampf(want.y, -1.0, 1.0)), -0.9, 0.9)
	# the chest takes most of the turn and a little of the tilt
	_turn(sk, _b["spine_02"], Basis(Vector3.UP, (yaw * 0.75 - 0.22) * u) * Basis(Vector3.RIGHT, -pitch * 0.35 * u))
	_turn(sk, _b["Head"], Basis(Vector3.UP, (yaw * 0.2 + 0.2) * u) * Basis(Vector3.RIGHT, (0.12 - pitch * 0.4) * u) * Basis(Vector3.BACK, -0.14 * u))
	var chest := sk.get_bone_global_pose(_b["spine_03"])
	var shoulder := sk.get_bone_global_pose(_b["upperarm_r"]).origin
	var aim := Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch))
	var ready := READY_DIR.normalized()
	if reloading > 0.0:
		ready = Vector3(0.45, 0.28, 0.85).normalized()
	var d := ready.slerp(aim, u).normalized()
	d = d.rotated(d.cross(Vector3.UP).normalized(), 0.07 * _kick)
	var side := d.cross(Vector3.UP).normalized()     # the shooter's right
	var top := side.cross(d).normalized()
	var butt := shoulder + Vector3(0.035, 0.075, 0.03)
	var at_aim := butt + aim * (_length * 0.5 - 0.05 * _kick)
	var at_ready := chest.origin + Vector3(-0.01, -0.13 if reloading <= 0.0 else -0.02, 0.25)
	var mid := at_ready.lerp(at_aim, u)
	var rifle := Transform3D(Basis(d, top, side), mid)
	var on := func(x: float, y: float, z: float) -> Vector3:
		return rifle * Vector3(x * _length, y, z)
	# the trigger hand from behind and the right, the other cupped underneath
	var r_at: Vector3 = on.call(GRIP, -0.045, 0.035)
	if reloading > 0.0:
		r_at = (on.call(BOLT, 0.02, 0.07) as Vector3) - d * 0.07 * absf(sin(reloading * TAU * 1.5))
	var r_fingers := (d * 0.86 - side * 0.32 - top * 0.38).normalized()
	_arm(sk, "r", r_at - r_fingers * 0.085, r_fingers, side, Vector3(-0.55, -1.0, -0.35))
	var l_at: Vector3 = on.call(FORE, 0.0, 0.03)
	var l_fingers := (d * 0.72 + side * 0.5 + top * 0.42).normalized()
	_arm(sk, "l", l_at - l_fingers * 0.085, l_fingers, top, Vector3(0.5, -1.0, 0.1))
	var hung := chest.affine_inverse() * Transform3D(rifle.basis, mid - rifle.basis * _centre)
	_rifle.transform = _carry.interpolate_with(hung, influence)


## Turns bone `i` by `by`, given in the skeleton's axes.
func _turn(sk: Skeleton3D, i: int, by: Basis) -> void:
	_set_global_basis(sk, i, by * sk.get_bone_global_pose(i).basis)


func _set_global_basis(sk: Skeleton3D, i: int, b: Basis) -> void:
	var parent := sk.get_bone_parent(i)
	var pb := sk.get_bone_global_pose(parent).basis if parent >= 0 else Basis.IDENTITY
	sk.set_bone_pose_rotation(i, (pb.orthonormalized().inverse() * b.orthonormalized()).get_rotation_quaternion())


## Bends one arm so its wrist is at `wrist`, the elbow towards `pole`, the
## fingers along `fingers`. `out` is where the back of the right hand (the
## palm of the left) looks: both hands' local X in this rig.
func _arm(sk: Skeleton3D, s: String, wrist: Vector3, fingers: Vector3, out: Vector3, pole: Vector3) -> void:
	var ua: int = _b["upperarm_" + s]
	var la: int = _b["lowerarm_" + s]
	var a := sk.get_bone_global_pose(ua)
	var elbow := elbow_at(a.origin, wrist, _reach[s][0], _reach[s][1], pole)
	_point(sk, ua, elbow - a.origin)
	_point(sk, la, wrist - elbow)
	# every bone of the arm runs along its own +Y
	var x := (out - fingers * out.dot(fingers)).normalized()
	_set_global_basis(sk, _b["hand_" + s], Basis(x, fingers, x.cross(fingers)))


func _point(sk: Skeleton3D, i: int, to: Vector3) -> void:
	var b := sk.get_bone_global_pose(i).basis.orthonormalized()
	_set_global_basis(sk, i, Basis(Quaternion(b.y, to.normalized())) * b)


## The elbow of an arm from `a` to `w` with bones l1, l2, bent to `pole`.
## Out of reach, the arm is straight.
static func elbow_at(a: Vector3, w: Vector3, l1: float, l2: float, pole: Vector3) -> Vector3:
	var to := w - a
	var d := clampf(to.length(), absf(l1 - l2) + 0.001, l1 + l2 - 0.001)
	var dir := to.normalized()
	var along := (l1 * l1 - l2 * l2 + d * d) / (2.0 * d)
	var out := (pole - dir * pole.dot(dir)).normalized()
	return a + dir * along + out * sqrt(maxf(0.0, l1 * l1 - along * along))
