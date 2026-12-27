class_name GroundArms
extends RefCounted
## Arms that rest on the ground: the elbows of somebody lying with a gun, the
## forearms and hands of somebody lying without one. All in the skeleton's
## space; the ground is the plane through its origin that looks along `up`.

const ELBOW := 0.055           ## the elbow's middle above the ground, in a sleeve, m
const WRIST := 0.045           ## the wrist's, with the palm down, m
const WRISTS := [["upperarm_l", "lowerarm_l", "hand_l"], ["upperarm_r", "lowerarm_r", "hand_r"]]


## The ground's height at `at`.
static func height(at: Vector3, up: Vector3) -> float:
	return -(up.x * at.x + up.z * at.z) / maxf(up.y, 0.3)


## `own` turned about the line from shoulder `a` to wrist `w` until the elbow
## lies on the ground, or hangs as low as it can.
static func elbow_down(a: Vector3, w: Vector3, l1: float, l2: float, own: Vector3, up: Vector3) -> Vector3:
	var dir := (w - a).normalized()
	var mid := a + dir * (own - a).dot(dir)
	var arm := own - mid
	var r := arm.length()
	if r < 0.005 or absf(l1 - l2) > l1 + l2:
		return own
	var out := arm / r
	var low := -up - dir * -up.dot(dir)
	if low.length_squared() < 1e-6:
		return own
	low = low.normalized()
	var side := out - low * out.dot(low)      # which side it was already on
	side = side.normalized() if side.length_squared() > 1e-6 else dir.cross(low)
	var above := (mid - Vector3(0.0, height(mid, up), 0.0)).y * up.y
	var down := clampf((above - ELBOW) / maxf(r * -low.dot(up), 0.001), -1.0, 1.0)
	return mid + (low * down + side * sqrt(1.0 - down * down)) * r


## How far back along the barrel `d` the hand at `w` comes, so that the elbow
## of an arm from `a` can stand on the ground under it.
static func slide(a: Vector3, w: Vector3, d: Vector3, l1: float, l2: float, up: Vector3) -> float:
	var tall := (a - Vector3(0.0, height(a, up), 0.0)).y * up.y - ELBOW
	var ahead := sqrt(maxf(0.0, l1 * l1 - tall * tall))
	var flat := (w - a) - up * (w - a).dot(up)
	var e := a - up * minf(tall, l1) + flat.normalized() * ahead
	var v := w - e
	if v.length() <= l2:
		return 0.0
	var on := v.dot(d)
	return clampf(on - sqrt(maxf(on * on - v.length_squared() + l2 * l2, 0.0)), 0.0, 0.17)


## Both forearms down before the chest, the palms on the ground. `reach`
## (-1..1): crawling, which one goes ahead. `k`: how far it is there.
static func rest(sk: Skeleton3D, arms: Array, up: Vector3, reach: float, k: float) -> void:
	for n in 2:
		var b: Array = arms[n]
		var out := 1.0 if n == 0 else -1.0     # left is +X
		var a := sk.get_bone_global_pose(b[0]).origin
		var l1 := sk.get_bone_global_rest(b[0]).origin.distance_to(sk.get_bone_global_rest(b[1]).origin)
		var l2 := sk.get_bone_global_rest(b[1]).origin.distance_to(sk.get_bone_global_rest(b[2]).origin)
		var tall := (a - Vector3(0.0, height(a, up), 0.0)).y * up.y - ELBOW
		var far := sqrt(maxf(0.0, l1 * l1 - tall * tall))
		var goes := reach * out
		var fore := Vector3(out * (0.75 - 0.35 * goes), 0.0, 0.65 + 0.45 * goes).normalized()
		fore = (fore - up * fore.dot(up)).normalized()
		var e := a - up * minf(tall, l1) + fore * far
		var along := Vector3(-out * (0.42 - 0.3 * goes), 0.0, 0.9)
		along = (along - up * along.dot(up)).normalized()
		var w := e + along * sqrt(maxf(0.0, l2 * l2 - 0.0001))
		w.y = height(w, up) + WRIST
		var now := sk.get_bone_global_pose(b[2])
		var here := now.origin
		var elbow := sk.get_bone_global_pose(b[1]).origin.lerp(e, k)
		bend(sk, b, elbow, here.lerp(w, k), now.basis.y.normalized().slerp(along, k), now.basis.x.normalized().slerp(up * -out, k))


## Points an arm's two bones at `elbow` and `wrist` and lays the hand along
## `fingers`. `out`: where the back of the right hand (the palm of the left)
## looks, both hands' local X in this rig. Every bone runs along its own +Y.
static func bend(sk: Skeleton3D, b: Array, elbow: Vector3, wrist: Vector3, fingers: Vector3, out: Vector3) -> void:
	point(sk, b[0], elbow - sk.get_bone_global_pose(b[0]).origin)
	point(sk, b[1], wrist - sk.get_bone_global_pose(b[1]).origin)
	var x := (out - fingers * out.dot(fingers)).normalized()
	set_basis(sk, b[2], Basis(x, fingers, x.cross(fingers)))


static func point(sk: Skeleton3D, i: int, to: Vector3) -> void:
	var b := sk.get_bone_global_pose(i).basis.orthonormalized()
	set_basis(sk, i, Basis(Quaternion(b.y, to.normalized())) * b)


static func set_basis(sk: Skeleton3D, i: int, b: Basis) -> void:
	var parent := sk.get_bone_parent(i)
	var pb := sk.get_bone_global_pose(parent).basis if parent >= 0 else Basis.IDENTITY
	sk.set_bone_pose_rotation(i, (pb.orthonormalized().inverse() * b.orthonormalized()).get_rotation_quaternion())
