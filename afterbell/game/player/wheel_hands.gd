class_name WheelHands
extends SkeletonModifier3D
## The driver's hands on an off-roader's steering wheel, going round with it.
## The wheel turns further than arms do, so past a point the hands stay and
## it slides through them.

const RIM := 0.185             ## the wheel's radius where it is held, metres
const REST := 0.35             ## radians above level, each side
const FOLLOW := 1.05           ## how far the hands go round with it

var car: Offroader
var hold := 0.0
var _b := {}
var _len := {}


static func of(m: CharacterModel) -> WheelHands:
	var w := m.skeleton.get_node_or_null(^"WheelHands") as WheelHands
	if w:
		return w
	w = WheelHands.new()
	w.name = "WheelHands"
	for s: String in ["l", "r"]:
		var i := [m.skeleton.find_bone("upperarm_" + s), m.skeleton.find_bone("lowerarm_" + s), m.skeleton.find_bone("hand_" + s)]
		w._b[s] = i
		var p := i.map(func(b: int) -> Vector3: return m.skeleton.get_bone_global_rest(b).origin)
		w._len[s] = [p[0].distance_to(p[1]), p[1].distance_to(p[2])]
	m.skeleton.add_child(w)
	return w


## Takes hold of `c`'s wheel, or lets go (null).
static func take(m: CharacterModel, c: Car) -> void:
	SeatFeet.put(m, c is Offroader)
	if m == null or m.skeleton == null or (c == null and m.skeleton.get_node_or_null(^"WheelHands") == null):
		return
	var w := of(m)
	w.car = c as Offroader
	w.active = w.car != null
	w.hold = 0.0


## Where on the wheel (its own plane, metres) the hand on side `s` (1 left)
## is when the wheel has been turned by `by`.
static func grip(s: int, by: float) -> Vector2:
	var a := (PI - REST if s == 1 else REST) + clampf(by, -FOLLOW, FOLLOW)
	return Vector2(cos(a), sin(a)) * RIM


func _process_modification_with_delta(delta: float) -> void:
	if car == null or not is_instance_valid(car) or not car.is_inside_tree():
		return
	hold = minf(1.0, hold + delta / 0.6)
	var sk := get_skeleton()
	var inv := sk.global_transform.affine_inverse()
	var wheel := car.wheel_plane()
	for s: int in [1, -1]:
		var l := "l" if s == 1 else "r"
		var at := grip(s, -car.steering * Offroader.WHEEL_TURN)
		var to := inv * (wheel * Vector3(at.x, at.y, 0.0))
		var b: Array = _b[l]
		var a := sk.get_bone_global_pose(b[0]).origin
		var own := sk.get_bone_global_pose(b[2]).origin
		# the wrist lies a little short of the rim, below it
		var wrist := to + (a - to).normalized() * 0.075 + Vector3(0.0, -0.015, 0.0)
		wrist = own.lerp(wrist, smoothstep(0.0, 1.0, hold))
		var elbow := RifleHold.elbow_at(a, wrist, _len[l][0], _len[l][1], Vector3(0.5 * s, -1.0, -0.15))
		_aim(sk, b[0], b[1], elbow)
		_aim(sk, b[1], b[2], wrist)
		# the fingers over the rim, away from the driver
		var g := sk.get_bone_global_pose(b[2])
		var kid := sk.get_bone_children(b[2])
		if not kid.is_empty():
			var way := (sk.get_bone_global_pose(kid[0]).origin - g.origin).normalized()
			var want := (to + Vector3(-0.02 * s, 0.03, 0.02) - g.origin).normalized()
			g.basis = FootLock._turn(way, way.lerp(want, hold)) * g.basis
			sk.set_bone_global_pose(b[2], g)


static func _aim(sk: Skeleton3D, bone: int, child: int, to: Vector3) -> void:
	var g := sk.get_bone_global_pose(bone)
	g.basis = FootLock._turn(sk.get_bone_global_pose(child).origin - g.origin, to - g.origin) * g.basis
	sk.set_bone_global_pose(bone, g)
