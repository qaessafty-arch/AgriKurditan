class_name RiderPose
extends SkeletonModifier3D
## Sits a person astride: hips in the saddle, feet in the stirrups, hands on
## the reins, the back giving with the stride. Getting on, the near foot
## finds the stirrup, the body rises and the far leg swings over behind.
## Runs after the animation, so breathing and looks still show. The mount
## says where everything goes (RideMount.seat, stirrup, rein).

var side := 1                  ## which side it is mounted from: 1 left
var free_side := 0             ## a hand that is not on the reins: 1 left, -1 right
var lean := 0.0                ## forward over the neck, radians
var _m: RideMount
var _w := 0.0                  ## how far into the seat, 0..1
var _to := 0.0
var _b := {}
var _len := {}
var _foot_rest := {}
var _t := 0.0


static func give(model: CharacterModel) -> RiderPose:
	var r := RiderPose.new()
	r.name = "RiderPose"
	var sk := model.skeleton
	for n: String in ["pelvis", "spine_01", "spine_02", "spine_03", "Head", "thigh_l", "calf_l", "foot_l", "thigh_r", "calf_r", "foot_r",
			"upperarm_l", "lowerarm_l", "hand_l", "upperarm_r", "lowerarm_r", "hand_r"]:
		r._b[n] = sk.find_bone(n)
	for c: Array in [["thigh_l", "calf_l", "foot_l"], ["thigh_r", "calf_r", "foot_r"], ["upperarm_l", "lowerarm_l", "hand_l"], ["upperarm_r", "lowerarm_r", "hand_r"]]:
		var a := sk.get_bone_global_rest(r._b[c[0]]).origin
		var b := sk.get_bone_global_rest(r._b[c[1]]).origin
		var d := sk.get_bone_global_rest(r._b[c[2]]).origin
		r._len[c[0]] = [a.distance_to(b), b.distance_to(d)]
	for s: String in ["foot_l", "foot_r"]:
		r._foot_rest[s] = sk.get_bone_global_rest(r._b[s]).basis.orthonormalized()
	r.active = false
	sk.add_child(r)
	# before the gun is put in the hands, so that it can take them off the reins
	var gun := RojanKit.hold_of(model)
	if gun:
		sk.move_child(r, gun.get_index())
	return r


func begin(m: RideMount, p_side: int) -> void:
	_m = m
	side = p_side
	_w = 0.0
	_to = 0.0
	active = true


## The way on (0..1), or back down when `down`.
func go(at: float, _down: bool) -> void:
	_w = clampf(at, 0.0, 1.0)


func ride(delta: float) -> void:
	_w = 1.0
	_t += delta
	var pace := clampf(absf(_m.speed) / 13.0, 0.0, 1.0)
	_to = lerpf(0.02, 0.42, pace * pace) + (-0.12 if _m.phase == "landing" else 0.0) + (0.2 if _m.phase == "leap" else 0.0)
	lean = lerpf(lean, _to, 1.0 - exp(-5.0 * delta))


func end() -> void:
	active = false
	_m = null
	lean = 0.0


func _process_modification() -> void:
	var sk := get_skeleton()
	if sk == null or _m == null or not is_instance_valid(_m) or int(_b.pelvis) < 0:
		return
	var inv := sk.global_transform.affine_inverse()
	var up := smoothstep(0.3, 1.0, _w)
	# hips: from where the clip has them to the saddle
	var hip: Transform3D = sk.get_bone_global_pose(_b.pelvis)
	var seat := inv * _m.seat().origin
	hip.origin = hip.origin.lerp(seat, up)
	# rising out of the saddle at speed, and rocking with the stride
	hip.basis = Basis(Vector3.RIGHT, 0.10 * up + lean * 0.35) * hip.basis
	hip.origin += Vector3(0.0, lean * 0.10, -lean * 0.12)
	sk.set_bone_global_pose(_b.pelvis, hip)
	var bow := lean * 0.75 - 0.24 * up + sin(up * PI) * 0.5 * (1.0 if _w < 1.0 else 0.0)
	for n: String in ["spine_01", "spine_02", "spine_03"]:
		_tilt(sk, _b[n], bow * 0.33)
	_tilt(sk, _b.Head, -lean * 0.6)
	for s: int in [1, -1]:
		_leg(sk, inv, s)
		_arm(sk, inv, s)


func _tilt(sk: Skeleton3D, bone: int, by: float) -> void:
	if bone < 0 or absf(by) < 0.001:
		return
	var g := sk.get_bone_global_pose(bone)
	g.basis = Basis(Vector3.RIGHT, by) * g.basis
	sk.set_bone_global_pose(bone, g)


func _leg(sk: Skeleton3D, inv: Transform3D, s: int) -> void:
	var l := "l" if s == 1 else "r"
	var foot: int = _b["foot_" + l]
	var own := sk.get_bone_global_pose(foot)
	# the ankle sits over and behind the tread
	var tread := inv * _m.stirrup(s) + Vector3(0.0, 0.085, -0.085)
	var at: Vector3
	var w: float
	if s == side:
		w = smoothstep(0.12, 0.32, _w)          # the near foot goes in first
		at = own.origin.lerp(tread, w) + Vector3(0.0, sin(PI * w) * 0.12, 0.0)
	else:
		w = smoothstep(0.42, 0.98, _w)          # the far leg over the back
		var seat := inv * _m.seat().origin
		var over := seat + Vector3(0.0, 0.16, -0.52)
		at = own.origin.lerp(over, w).lerp(over.lerp(tread, w), w)
	var turn := w
	_reach(sk, "thigh_" + l, "calf_" + l, "foot_" + l, at, Vector3(0.62 * s, 0.25, 1.0).normalized(), 1.0)
	if turn > 0.0:
		var g := sk.get_bone_global_pose(foot)
		var flat := Basis(Vector3.UP, 0.28 * s) * Basis(Vector3.RIGHT, -0.12) * (_foot_rest["foot_" + l] as Basis)
		g.basis = Basis(g.basis.get_rotation_quaternion().slerp(flat.get_rotation_quaternion(), turn)).scaled(g.basis.get_scale())
		sk.set_bone_global_pose(foot, g)


func _arm(sk: Skeleton3D, inv: Transform3D, s: int) -> void:
	if s == free_side:
		return
	var l := "l" if s == 1 else "r"
	var w := smoothstep(0.1, 0.4, _w)
	var own := sk.get_bone_global_pose(_b["hand_" + l]).origin
	var rein := inv * _m.rein(s) + Vector3(0.012 * s, 0.05, -0.04)
	if s != side and _w < 1.0:
		# the far hand steadies on the saddle's back while the leg goes over
		rein = rein.lerp(inv * _m.seat().origin + Vector3(0.05 * s, 0.10, 0.16), sin(PI * clampf(_w, 0.0, 1.0)))
	_reach(sk, "upperarm_" + l, "lowerarm_" + l, "hand_" + l, own.lerp(rein, w), Vector3(0.55 * s, -0.8, -0.45).normalized(), w)


## Two bones bent so that the third reaches `to`, the middle joint towards
## `pole` (all in the skeleton's space).
func _reach(sk: Skeleton3D, a: String, b: String, c: String, to: Vector3, pole: Vector3, _weight: float) -> void:
	var ga := sk.get_bone_global_pose(_b[a])
	var l1: float = _len[a][0]
	var l2: float = _len[a][1]
	var line := to - ga.origin
	var d := clampf(line.length(), absf(l1 - l2) + 0.02, l1 + l2 - 0.004)
	if line.length() < 0.001:
		return
	var dir := line.normalized()
	var out := pole - dir * pole.dot(dir)
	if out.length() < 0.01:
		return
	var along := (l1 * l1 + d * d - l2 * l2) / (2.0 * d)
	var mid := ga.origin + dir * along + out.normalized() * sqrt(maxf(0.0, l1 * l1 - along * along))
	_aim(sk, _b[a], _b[b], mid)
	_aim(sk, _b[b], _b[c], ga.origin + dir * d)


func _aim(sk: Skeleton3D, bone: int, child: int, to: Vector3) -> void:
	var g := sk.get_bone_global_pose(bone)
	var was := (sk.get_bone_global_pose(child).origin - g.origin).normalized()
	var want := (to - g.origin).normalized()
	if was.dot(want) > 0.99999 or was.dot(want) < -0.9999:
		return
	g.basis = Basis(Quaternion(was, want)) * g.basis
	sk.set_bone_global_pose(bone, g)
