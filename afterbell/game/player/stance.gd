class_name Stance
extends RefCounted
## The library's idle is a fighter's: feet wide apart, one well behind the
## other. People who only stand about get the same clip with the feet drawn
## in under them. Every key's legs are solved again (two bones, knee kept
## in its plane), so the breathing and the sway stay as they were made.

const CLIPS := [&"Idle", &"Idle_Talking"]
## How much of each foot's distance from the hip is kept: sideways, ahead.
const KEEP := Vector2(0.62, 0.42)
## How far the knees straighten towards a leg at full stretch.
const STRAIGHTEN := 0.7
const LEGS := ["_l", "_r"]


static var _lib: AnimationLibrary


## The animation library with its standing clips relaxed, made once.
static func relaxed(from: AnimationLibrary, sk: Skeleton3D) -> AnimationLibrary:
	if _lib:
		return _lib
	_lib = AnimationLibrary.new()
	for n in from.get_animation_list():
		var a := from.get_animation(n)
		_lib.add_animation(n, _draw_in(a.duplicate(true) as Animation, sk) if n in CLIPS else a)
	return _lib


static func _draw_in(a: Animation, sk: Skeleton3D) -> Animation:
	var rot := {}      # bone -> rotation track
	var pos := {}
	for t in a.get_track_count():
		var bone := String(a.track_get_path(t).get_concatenated_subnames())
		if a.track_get_type(t) == Animation.TYPE_ROTATION_3D:
			rot[bone] = t
		elif a.track_get_type(t) == Animation.TYPE_POSITION_3D:
			pos[bone] = t
	var local := func(bone: String, at: float) -> Transform3D:
		var x := sk.get_bone_rest(sk.find_bone(bone))
		if rot.has(bone):
			x.basis = Basis(a.rotation_track_interpolate(rot[bone], at))
		if pos.has(bone):
			x.origin = a.position_track_interpolate(pos[bone], at)
		return x
	var times := PackedFloat32Array()
	for i in int(a.length * 15.0) + 1:
		times.append(minf(i / 15.0, a.length))
	var made := {}     # bone -> new rotations
	var rise := PackedFloat32Array()
	for at in times:
		var hip: Transform3D = (local.call("root", at) as Transform3D) * (local.call("pelvis", at) as Transform3D)
		# the hips come up as the legs come together, by the straighter leg
		var up := INF
		var legs := []
		for s: String in LEGS:
			var th: Transform3D = hip * (local.call("thigh" + s, at) as Transform3D)
			var ca: Transform3D = th * (local.call("calf" + s, at) as Transform3D)
			var fo: Transform3D = ca * (local.call("foot" + s, at) as Transform3D)
			var d := fo.origin - th.origin
			var want := Vector3(d.x * KEEP.x, 0.0, d.z * KEEP.y)
			var flat := Vector3(d.x, 0.0, d.z)
			var full := th.origin.distance_to(ca.origin) + ca.origin.distance_to(fo.origin)
			var reach := lerpf(d.length(), full * 0.992, STRAIGHTEN)
			up = minf(up, sqrt(maxf(reach * reach - want.length_squared(), 0.0)) - sqrt(maxf(d.length_squared() - flat.length_squared(), 0.0)))
			legs.append([s, th, ca, fo, want, d])
		rise.append(up)
		for leg: Array in legs:
			var th: Transform3D = leg[1]
			var ca: Transform3D = leg[2]
			var fo: Transform3D = leg[3]
			var goal: Vector3 = (leg[4] as Vector3) + Vector3(0.0, (leg[5] as Vector3).y - up, 0.0)
			var l1 := th.origin.distance_to(ca.origin)
			var l2 := ca.origin.distance_to(fo.origin)
			var g := minf(goal.length(), l1 + l2 - 0.001)
			var dir := goal.normalized()
			var knee: Vector3 = ca.origin - th.origin
			var side := knee - dir * knee.dot(dir)
			side = side.normalized() if side.length() > 0.001 else Vector3.BACK
			var along := (l1 * l1 + g * g - l2 * l2) / (2.0 * g)
			var k := dir * along + side * sqrt(maxf(l1 * l1 - along * along, 0.0))
			var tb := Basis(Quaternion(knee.normalized(), k.normalized())) * th.basis
			var shin := Basis(Quaternion(knee.normalized(), k.normalized())) * (fo.origin - ca.origin)
			var cb := Basis(Quaternion(shin.normalized(), (dir * g - k).normalized())) * (tb * (th.basis.inverse() * ca.basis))
			for e: Array in [["thigh", hip.basis, tb], ["calf", tb, cb], ["foot", cb, fo.basis]]:
				var bone: String = e[0] + leg[0]
				if not made.has(bone):
					made[bone] = []
				(made[bone] as Array).append(((e[1] as Basis).inverse() * (e[2] as Basis)).orthonormalized().get_rotation_quaternion())
	for bone: String in made:
		if not rot.has(bone):
			continue
		_clear(a, rot[bone])
		for i in times.size():
			a.rotation_track_insert_key(rot[bone], times[i], made[bone][i])
	if pos.has("pelvis"):
		var was := []
		for at in times:
			was.append(a.position_track_interpolate(pos["pelvis"], at))
		var turn := (local.call("root", 0.0) as Transform3D).basis.inverse()
		_clear(a, pos["pelvis"])
		for i in times.size():
			a.position_track_insert_key(pos["pelvis"], times[i], (was[i] as Vector3) + turn * Vector3(0.0, rise[i], 0.0))
	return a


static func _clear(a: Animation, track: int) -> void:
	for k in range(a.track_get_key_count(track) - 1, -1, -1):
		a.track_remove_key(track, k)
