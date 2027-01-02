class_name RifleHold
extends SkeletonModifier3D
## Puts a gun in both hands. After the animation has posed the body, the
## chest turns towards the aim, the rifle goes to the shoulder (`raised`) or
## across the front (at the ready; a pistol is held out instead), and both arms are bent to reach its grip
## and fore-end (two-bone IK). Shots kick it and rock the shoulders; a reload
## fetches rounds from the belt, seats them and works the bolt; at rest it
## moves a little with the breath.
##
## Works in the skeleton's own space, where every Rojan body faces +Z and
## its left is +X. The rifle mesh hangs from RojanKit's chest attachment.

const TURN := 1.25                 ## furthest the chest and arms follow, radians
const SADDLE_TURN := 1.75          ## on a horse, where the hips stay put
const RAISE_RATE := 6.0
const READY_DIR := Vector3(0.68, -0.52, 0.56)
## Lowered, the butt stays at the shoulder's hollow (from the joint): out
## beside the elbow it made the arm look cut off from behind.
const READY_BUTT := Vector3(0.065, -0.10, 0.145)
## At a sprint: up across the chest, the muzzle over the left shoulder.
const RUN_DIR := Vector3(0.68, 0.52, 0.36)
const RUN_FROM := 5.2              ## m/s
const BOLT_TIME := 1.0             ## seconds to work the bolt after a shot
## Along the barrel, as shares of the rifle's length from its middle.
const GRIP := -0.17
const FORE := 0.10
const BOLT := -0.11
## Throwing a grenade: seconds it takes, when it leaves the hand (a share of
## it), and where the right wrist is on the way, from the right shoulder.
const TOSS_TIME := 1.1
const TOSS_GOES := 0.6
const TOSS_TAKES := 0.17
const TOSS := [[0.17, Vector3(-0.06, -0.52, 0.12)], [0.34, Vector3(-0.3, 0.02, -0.12)], [0.46, Vector3(-0.27, 0.3, -0.24)],
	[0.6, Vector3(-0.1, 0.42, 0.3)], [0.72, Vector3(0.1, 0.02, 0.48)], [0.82, Vector3(0.16, -0.22, 0.36)]]

var turn := TURN
var aim_dir := Vector3.FORWARD     ## world: where the barrel should point
var style := "shoulder"            ## a key of Handling.STYLES: hip, canted and one hand look their own
var raised := false                ## at the shoulder, else at the ready
var reloading := 0.0               ## 0..1 through a reload, 0 = not
var held := true                   ## false hands the arms back to the clip
var up := 0.0                      ## how far it is raised now, 0..1
var gun := "rifle"                 ## a key of GunModels.MODELS
var short := false                 ## a pistol: held out in both hands
var _grip := Vector3.ZERO          ## hand places, from _centre, in metres
var _fore := Vector3.ZERO
var _bolt := Vector3.ZERO
var _feed := Vector3.ZERO          ## where a magazine or a round goes in
var _way := {}                     ## how it is loaded (GunReload)
var _rounds: MeshInstance3D        ## what is being loaded, in the hand
var _closed := {"l": {}, "r": {}}  ## see closed_hand
var _round := {"l": {}, "r": {}}   ## the same, round this gun: {bone: turn}
var _lie := {}                     ## GunGrips.HANDS of this gun
var _sk: Skeleton3D
var _hip := 0.0                    ## 0 at the shoulder, 1 at the hip
var _cant := 0.0                   ## 0 upright, 1 tilted to the side sight
var _run := 0.0                    ## 0 walking, 1 at a sprint: the gun is carried up
var _pace := 0.0
var _was_at := Vector3.INF
var _reel := HitFlinch.new()       ## what a round does to the chest
var _twist := 0.0
var _twist_t := 1.0
var _bolt_t := 1.0                 ## 0..1 through working the bolt after a shot
var _clock := randf() * 10.0       ## so that a squad does not breathe as one
var lying := 0.0                   ## flat on the ground, 0..1 (PronePose): the elbows rest on it
var floor_up := Vector3.UP         ## which way that ground looks, in the skeleton's space
var _toss := 1.0                   ## 0..1 through throwing a grenade
var _held: MeshInstance3D          ## the grenade in the hand
var _tip := Vector3.ZERO           ## the muzzle, on the mesh
var _kick := 0.0
var _rifle: MeshInstance3D
var _carry := Transform3D.IDENTITY
var _centre := Vector3.ZERO
var _length := 1.1
var _b := {}                       ## bone name -> index
var _reach := {}                   ## "l"/"r" -> [upper arm, forearm] lengths


## Adds the hold to `model`, whose rifle hangs in `at` (rifle_attachment).
static func give(model: CharacterModel, at: BoneAttachment3D, gun := "rifle") -> RifleHold:
	var h := RifleHold.new()
	h.name = "RifleHold"
	h._rifle = at.get_node("Rifle") as MeshInstance3D
	h._carry = h._rifle.transform
	h.take(gun)
	h.learn(model)
	model.skeleton.add_child(h)
	return h


## Puts another gun in the same hands.
func take(id: String) -> void:
	gun = id
	short = GunModels.is_short(id)
	_rifle.mesh = GunModels.mesh(id)
	if _rifle.mesh == null:
		return
	var a := _rifle.mesh.get_aabb()
	var m: Dictionary = GunModels.MODELS.get(id, {})
	_centre = a.get_center()
	_length = a.size.x
	_grip = Vector3(GRIP * _length, -0.045, 0.0)
	_fore = Vector3(FORE * _length, 0.0, 0.0)
	_bolt = Vector3(BOLT * _length, 0.02, 0.035)
	if short:
		# a scan: the grip is the lower back quarter, the bore near the top
		_centre = Vector3(a.get_center().x, a.end.y - a.size.y * 0.15, a.get_center().z)
		_grip = Vector3(-_length * 0.27, -a.size.y * 0.45, 0.0)
	if m.has("tip"):
		var tip: Vector3 = m.tip
		var back: Vector3 = m.get("butt", Vector3(a.position.x, tip.y, 0.0))
		_centre = Vector3((tip.x + back.x) * 0.5, back.y, 0.0)
		_length = tip.x - back.x
		_grip = m.grip - _centre
		_fore = m.get("fore", m.grip) - _centre
		_bolt = m.get("bolt", m.grip) - _centre
	_feed = (m.feed as Vector3) - _centre if m.has("feed") else _bolt
	_way = GunReload.way(id)
	if short:
		# a magazine goes in under the grip, a revolver's rounds behind the barrel
		_feed = _grip + (Vector3(0.05, 0.05, -0.02) if id == "revolver" else Vector3(-0.01, -0.09, 0.0))
		_bolt = _grip + Vector3(0.0, 0.075, -0.02)
	if _rounds:
		_rounds.queue_free()
		_rounds = null
	_tip = Vector3(a.end.x if not m.has("tip") else (m.tip as Vector3).x, _centre.y if not m.has("tip") else (m.tip as Vector3).y, _centre.z)
	_kick = 0.0
	_learn_grips()


## Finds the bones and measures the arms of `model`.
func learn(model: CharacterModel) -> void:
	var sk := model.skeleton
	for n: String in ["spine_02", "spine_03", "Head", "clavicle_l", "clavicle_r", "upperarm_l", "upperarm_r", "lowerarm_l", "lowerarm_r", "hand_l", "hand_r", "foot_l", "foot_r"]:
		_b[n] = sk.find_bone(n)
	for s: String in ["l", "r"]:
		var a0 := sk.get_bone_global_rest(_b["upperarm_" + s]).origin
		var a1 := sk.get_bone_global_rest(_b["lowerarm_" + s]).origin
		var a2 := sk.get_bone_global_rest(_b["hand_" + s]).origin
		_reach[s] = [a0.distance_to(a1), a1.distance_to(a2)]
		_closed[s] = closed_hand(model, s)
	_sk = sk
	_learn_grips()


## The fingers of hand `s` as the standing clip closes them: {bone: turn}.
## Other clips, the crouch and the prone one, open the hand.
static func closed_hand(model: CharacterModel, s: String) -> Dictionary:
	var out := {}
	var fist: StringName = Gaits.FIST if model.anim_player and model.anim_player.has_animation(Gaits.FIST) else &"Idle"
	if model.anim_player == null or not model.anim_player.has_animation(fist):
		return out
	var clip := model.anim_player.get_animation(fist)
	for t in clip.get_track_count():
		var bone := String(clip.track_get_path(t).get_concatenated_subnames())
		if clip.track_get_type(t) != Animation.TYPE_ROTATION_3D or not bone.ends_with("_" + s):
			continue
		for finger: String in ["thumb_", "index_", "middle_", "ring_", "pinky_"]:
			if bone.begins_with(finger) and model.skeleton.find_bone(bone) >= 0:
				out[model.skeleton.find_bone(bone)] = clip.rotation_track_interpolate(t, 0.0)
	return out


## Closes hand `s`: a fist, or (`on` 1) round this gun as GunGrips has it.
func _close(sk: Skeleton3D, s: String, on := 0.0) -> void:
	var hand_: Dictionary = _closed[s]
	var there: Dictionary = _round[s]
	for i: int in hand_:
		var q: Quaternion = hand_[i]
		sk.set_bone_pose_rotation(i, q.slerp(there[i], on) if on > 0.0 and there.has(i) else q)


## A finger's first joint spread by `out` and any joint bent by `by`, on its rest.
static func finger_turn(out: float, by: float) -> Basis:
	return Basis(Vector3.BACK, out) * Basis(Vector3.RIGHT, by)


## Where the hands go on `gun` and how the fingers close (GunGrips).
func _learn_grips() -> void:
	_round = {"l": {}, "r": {}}
	_lie = GunGrips.HANDS.get(gun, GunGrips.HANDS.get((GunModels.MODELS.get(gun, {}) as Dictionary).get("voice", ""), {}))
	for s: String in _lie if _sk else {}:
		var fingers: Dictionary = _lie[s][2]
		for f: String in fingers:
			for k in 3:
				var i := _sk.find_bone("%s_0%d_%s" % [f, k + 1, s])
				if i >= 0:
					var a: Array = fingers[f]
					_round[s][i] = _sk.get_bone_rest(i).basis.get_rotation_quaternion() * finger_turn(a[0] if k == 0 else 0.0, a[k + 1]).get_rotation_quaternion()


## The wrist of hand `s` on the gun, the gun's middle at the origin.
func _wrist(s: String) -> Transform3D:
	return Transform3D(Basis(_lie[s][1] as Quaternion), (_lie[s][0] as Vector3) - _centre)


## How far back along the barrel `d` a hand `v` from its shoulder holds, for an arm `r` long to reach.
static func _too_far(v: Vector3, d: Vector3, r: float) -> float:
	if v.length() <= r:
		return 0.0
	var on := v.dot(d)
	return maxf(on - sqrt(maxf(on * on - v.length_squared() + r * r, 0.0)), 0.0)


func fire() -> void:
	_kick = 1.0
	if bool((GunModels.MODELS.get(gun, {}) as Dictionary).get("by_hand", false)):
		_bolt_t = 0.0      # its case comes out with the bolt
	elif gun not in Casings.KEPT:
		eject()


## Throws a grenade: the picture of it, from `at` (0..1) through the throw.
func toss(at := 0.0) -> void:
	_toss = clampf(at, 0.0, 1.0)


func tossing() -> bool:
	return _toss < 1.0


## Where the throwing hand is now, in the world.
func hand() -> Vector3:
	var sk := get_skeleton()
	return sk.global_transform * (sk.get_bone_global_pose(_b["hand_r"]) * Vector3(0.0, 0.09, 0.02))


## Throws a case out of the breech, to the gun's right.
func eject() -> void:
	if _rifle and _rifle.is_inside_tree() and get_tree().current_scene:
		var g := _rifle.global_transform
		Casings.eject(get_tree().current_scene, gun, g * (_centre + _bolt), g.basis.z * 1.0 - g.basis.x * 0.25)


## Struck by a round pushing along `push` at `point` (world): the chest is
## thrown back and turned by the side that was hit, and the head with it.
func struck(push: Vector3, point: Vector3, hard: bool) -> void:
	var sk := get_skeleton()
	if sk == null or push.length() < 0.01:
		return
	var way := (sk.global_basis.inverse() * push).normalized()
	_reel.kick(way, 0.0, 0.34 if hard else 0.2)
	var at := sk.global_transform.affine_inverse() * point
	_twist = clampf(at.z * way.x - at.x * way.z, -0.25, 0.25) * (2.4 if hard else 1.5)
	_twist_t = 0.0


## The gun leaves the hands and falls (`gone`), or is taken up again.
func let_go(gone: bool, into: Node, push: Vector3) -> void:
	if _rifle == null:
		return
	if gone and _rifle.visible:
		GunDrop.fall(into, gun, _rifle.global_transform, Vector3(push.x, 0.0, push.z))
	_rifle.visible = not gone


## Where the muzzle is now, in the world.
func muzzle() -> Vector3:
	return _rifle.global_transform * _tip


func _process_modification_with_delta(delta: float) -> void:
	if _rifle == null or not is_instance_valid(_rifle):
		return
	influence = move_toward(influence, 1.0 if held else 0.0, delta * 7.0)
	if influence <= 0.001:
		if _rounds:
			_rounds.visible = false
		_rifle.transform = _carry
		return
	up = move_toward(up, 1.0 if (raised or lying > 0.5) and reloading <= 0.0 and _toss >= 0.9 else 0.0, delta * RAISE_RATE * (1.0 if _toss >= 0.9 else 1.6))
	_kick = move_toward(_kick, 0.0, delta * 7.0)
	_feel(delta)
	_clock += delta
	var breath := sin(_clock * 1.5) * (1.0 - 0.8 * up)
	var sk := get_skeleton()
	var u := smoothstep(0.0, 1.0, up)
	var want := (sk.global_basis.inverse() * aim_dir).normalized()
	var yaw := clampf(atan2(want.x, want.z), -turn, turn)
	var pitch := clampf(asin(clampf(want.y, -1.0, 1.0)), -0.9, 0.9)
	# the chest takes most of the turn and a little of the tilt
	_turn(sk, _b["spine_02"], Basis(Vector3.UP, (yaw * 0.75 - 0.22) * u) * Basis(Vector3.RIGHT, -pitch * 0.35 * u - 0.05 * _kick))
	_turn(sk, _b["Head"], Basis(Vector3.UP, (yaw * 0.2 + 0.2) * u) * Basis(Vector3.RIGHT, (0.12 - pitch * 0.4) * u) * Basis(Vector3.BACK, -0.14 * u))
	# the stride: which foot is ahead turns the shoulders and rocks the gun
	var swing := clampf((sk.get_bone_global_pose(_b["foot_l"]).origin.z - sk.get_bone_global_pose(_b["foot_r"]).origin.z) * 1.4, -1.0, 1.0) \
			* clampf(_pace / 4.0, 0.0, 1.0) * (1.0 - 0.75 * u)
	var hurt := _twist * _twist_t * 9.0 * exp(1.0 - _twist_t * 9.0)
	_turn(sk, _b["spine_02"], Basis(Vector3.UP, hurt - 0.07 * swing) * Basis(Vector3.RIGHT, _reel.lean.x) * Basis(Vector3.BACK, _reel.lean.y))
	_turn(sk, _b["Head"], Basis(Vector3.UP, 0.05 * swing - hurt * 0.4) * Basis(Vector3.RIGHT, -_reel.lean.x * 1.3))
	if _toss < 1.0:
		# wound up over the right shoulder, then thrown through
		var wind := smoothstep(0.1, 0.45, _toss) * (1.0 - smoothstep(0.46, 0.62, _toss))
		var through := smoothstep(0.48, 0.66, _toss) * (1.0 - smoothstep(0.72, 1.0, _toss))
		_turn(sk, _b["spine_02"], Basis(Vector3.UP, 0.55 * through - 0.6 * wind) * Basis(Vector3.RIGHT, 0.22 * through - 0.14 * wind))
		_turn(sk, _b["Head"], Basis(Vector3.UP, 0.5 * wind - 0.45 * through))
	var chest := sk.get_bone_global_pose(_b["spine_03"])
	var shoulder := sk.get_bone_global_pose(_b["upperarm_r"]).origin
	var aim := Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch))
	var ready := READY_DIR.normalized()
	if reloading > 0.0:
		ready = Vector3(0.45, 0.28, 0.85).normalized()
		ready = ready.rotated(ready.cross(Vector3.UP).normalized(), GunReload.along(_way.tip, reloading))
	if short and reloading <= 0.0:
		ready = Vector3(0.12, -0.72, 0.68).normalized()
	elif not short and reloading <= 0.0:
		ready = ready.slerp(RUN_DIR.normalized(), _run)
	var d := ready.slerp(aim, u).normalized()
	d = d.rotated(Vector3.UP, 0.09 * swing)
	d = d.rotated(d.cross(Vector3.UP).normalized(), (0.16 if short else 0.07) * _kick)
	d = d.rotated(d.cross(Vector3.UP).normalized(), breath * 0.012)
	var side := d.cross(Vector3.UP).normalized()     # the shooter's right
	var top := side.cross(d).normalized()
	var butt := shoulder + Vector3(0.035, 0.075 - 0.065 * lying, 0.03)
	var at_aim := butt + aim * (_length * 0.5 - 0.05 * _kick)
	var at_ready := chest.origin + Vector3(-0.02, (-0.22 if reloading <= 0.0 else -0.02) + breath * 0.004, 0.25)
	if not short and reloading <= 0.0:
		at_ready = (shoulder + READY_BUTT + READY_DIR.normalized() * _length * 0.5 + Vector3.UP * breath * 0.004).lerp(at_ready + Vector3(0.05, 0.0, 0.0), _run)
	if short:
		# out in front of the eyes, both arms a little bent; low when not
		var other := sk.get_bone_global_pose(_b["upperarm_l"]).origin
		at_aim = shoulder.lerp(other, 0.42) + Vector3.UP * 0.12 + aim * (0.46 - 0.04 * _kick)
		at_ready = chest.origin + (Vector3(-0.05, -0.27, 0.27) if reloading <= 0.0 else Vector3(-0.03, -0.08, 0.3))
	# from the hip: the stock under the elbow, the barrel where the eyes look
	at_aim = at_aim.lerp(shoulder + Vector3(0.09, -0.29, 0.06) + aim * ((0.3 if short else _length * 0.5 - 0.24) - 0.05 * _kick), _hip)
	if reloading <= 0.0:
		at_ready += Vector3(0.035 * swing, 0.02 * absf(swing) + (0.05 * _run if not short else 0.0), 0.03 * _run)
	if _cant > 0.0:
		var tilt := 0.75 * _cant * u
		side = side.rotated(d, tilt)
		top = top.rotated(d, tilt)
	var mid := at_ready.lerp(at_aim, u)
	var rifle := Transform3D(Basis(d, top, side), mid)
	# the trigger hand from behind and the right, the other cupped underneath
	var r_lie := rifle * _wrist("r")
	var r_home := r_lie.origin + r_lie.basis.y * 0.085
	var r_at := r_home
	var load_at := rifle * _feed - top * 0.04
	var belt := chest.origin + Vector3(-0.1 if _way.hand == "r" else 0.12, -0.24, 0.17)
	if _bolt_t < 1.0 and reloading <= 0.0 and not short:
		r_at = _at_bolt(rifle, d, r_at, _bolt_t)
	if reloading > 0.0:
		if _way.hand == "r":
			r_at = _fetch(r_at, load_at + side * 0.04, belt, fetching(reloading, _way.path))
		var draws := GunReload.working(_way, "r", reloading)
		if draws >= 0.0:
			r_at = _at_bolt(rifle, d, r_at, draws)
	var r_on := 1.0 - smoothstep(0.0, 0.05, r_at.distance_to(r_home))      # on the grip, not at the bolt or the belt
	var r_fingers := (d * 0.86 - side * 0.32 - top * 0.38).normalized().slerp(r_lie.basis.y, r_on).normalized()
	var r_back := side.slerp(r_lie.basis.x, r_on).normalized()
	var r_pole := Vector3(-0.55, -1.0, -0.35).lerp(Vector3(-1.0, -0.42, -0.1), lying)
	if not short and reloading <= 0.0:
		r_pole = r_pole.lerp(Vector3(-1.0, -0.35, -0.15), (1.0 - u) * (1.0 - _run))     # the stock lies between this arm and the chest
	if _toss < 1.0:
		var free := smoothstep(0.0, TOSS_TAKES, _toss) * (1.0 - smoothstep(0.82, 1.0, _toss))
		r_at = r_at.lerp(shoulder + toss_at(_toss), free)
		r_fingers = r_fingers.slerp(Vector3(0.05, 0.86, 0.5).normalized() if _toss < 0.62 else Vector3(0.2, -0.45, 0.87).normalized(), free).normalized()
		r_pole = r_pole.lerp(Vector3(-1.0, -0.35, 0.1), free)
		if free > 0.99:
			r_back = -Vector3.RIGHT
	_arm(sk, "r", r_at - r_fingers * 0.085, r_fingers, r_back, r_pole)
	if _toss >= 1.0:
		_close(sk, "r", r_on)
	_show_held(sk)
	var l_lie := rifle * _wrist("l")
	if not short:
		l_lie.origin -= d * _too_far(l_lie.origin - sk.get_bone_global_pose(_b["upperarm_l"]).origin, d, (_reach["l"][0] + _reach["l"][1]) * 0.985)
	if lying > 0.0 and not short:
		l_lie.origin -= d * lying * GroundArms.slide(sk.get_bone_global_pose(_b["upperarm_l"]).origin, l_lie.origin, d, _reach["l"][0], _reach["l"][1], floor_up)
	var l_home := l_lie.origin + l_lie.basis.y * 0.085
	var l_at := l_home
	if reloading > 0.0 and _way.hand == "l":
		l_at = _fetch(l_at, load_at, belt, fetching(reloading, _way.path))
		var slides := GunReload.working(_way, "l", reloading)
		if slides >= 0.0:
			l_at = _at_bolt(rifle, d, l_at, slides)
	var l_on := 1.0 - smoothstep(0.0, 0.05, l_at.distance_to(l_home))
	var l_fingers := ((d * 0.8 + side * 0.52 - top * 0.3) if short else (d * 0.72 + side * 0.5 + top * 0.42)).normalized().slerp(l_lie.basis.y, l_on).normalized()
	var palm := (side if short else top).slerp(l_lie.basis.x, l_on).normalized()
	if style != "one_hand" or reloading > 0.0:      # else it has the reins, as the clip has it
		_arm(sk, "l", l_at - l_fingers * 0.085, l_fingers, palm, Vector3(0.5, -1.0, 0.1).lerp(Vector3(0.75, -0.65, 0.0), lying))
		_close(sk, "l", l_on)
	_show_rounds(sk)
	var hung := chest.affine_inverse() * Transform3D(rifle.basis, mid - rifle.basis * _centre)
	_rifle.transform = _carry.interpolate_with(hung, influence)


## The trigger hand `w` (0..1) through going to the bolt, pulling it back,
## sending it home and taking the grip again.
func _at_bolt(rifle: Transform3D, d: Vector3, own: Vector3, w: float) -> Vector3:
	var there := rifle * (_bolt + Vector3(0.0, 0.0, 0.035)) - d * 0.07 * sin(clampf(w * 2.0 - 0.5, 0.0, 1.0) * PI)
	return own.lerp(there, smoothstep(0.0, 0.25, w) * (1.0 - smoothstep(0.75, 1.0, w)))


## What is being loaded is in the loading hand from the belt to the gun.
func _show_rounds(sk: Skeleton3D) -> void:
	var on := reloading > 0.0 and GunReload.carrying(_way, reloading)
	if on and _rounds == null:
		_rounds = MeshInstance3D.new()
		_rounds.name = "Rounds"
		_rounds.mesh = GunReload.rounds(gun)
		_rounds.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sk.add_child(_rounds)
	if _rounds:
		_rounds.visible = on
		if on:
			var s: String = _way.hand
			_rounds.transform = sk.get_bone_global_pose(_b["hand_" + s]) * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.1, 0.03))


## Where the throwing wrist is, from its shoulder, `at` (0..1) through.
static func toss_at(at: float) -> Vector3:
	for i in range(1, TOSS.size()):
		if at <= float(TOSS[i][0]):
			return (TOSS[i - 1][1] as Vector3).lerp(TOSS[i][1], smoothstep(TOSS[i - 1][0], TOSS[i][0], at))
	return TOSS[-1][1] if at > float(TOSS[0][0]) else TOSS[0][1]


## The grenade is in the hand from the belt until it is thrown.
func _show_held(sk: Skeleton3D) -> void:
	var on := _toss > TOSS_TAKES and _toss < TOSS_GOES
	if on and _held == null:
		_held = MeshInstance3D.new()
		_held.name = "HeldGrenade"
		_held.mesh = Grenade.mesh()
		sk.add_child(_held)
	if _held:
		_held.visible = on
		if on:
			_held.transform = sk.get_bone_global_pose(_b["hand_r"]) * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.085, 0.03))


## Pace, the bolt and what is left of a blow. The pace is measured from how
## the body moves, so players, friends and soldiers all have it.
func _feel(delta: float) -> void:
	if delta <= 0.0:
		return
	var here := get_skeleton().global_position
	if _was_at != Vector3.INF:
		var v := Vector2(here.x - _was_at.x, here.z - _was_at.z).length() / delta
		if v < 14.0:       # not a jump across the map
			_pace = lerpf(_pace, v, 1.0 - exp(-8.0 * delta))
	_was_at = here
	_run = move_toward(_run, 1.0 if _pace > RUN_FROM and not raised else 0.0, delta * 4.0)
	_hip = move_toward(_hip, 1.0 if style == "hip" else 0.0, delta * 6.0)
	_cant = move_toward(_cant, 1.0 if style == "canted" else 0.0, delta * 6.0)
	_reel.update(delta)
	_twist_t = minf(1.0, _twist_t + delta)
	_toss = minf(1.0, _toss + delta / TOSS_TIME)
	if _bolt_t < 1.0:
		var was := _bolt_t
		_bolt_t = minf(1.0, _bolt_t + delta / BOLT_TIME)
		if was < 0.35 and _bolt_t >= 0.35 and _rifle and _rifle.is_inside_tree():
			Sfx.play_at(&"bolt_back", _rifle.global_position, -11.0)
		if was < 0.5 and _bolt_t >= 0.5:
			eject()
		if was < 0.72 and _bolt_t >= 0.72 and _rifle and _rifle.is_inside_tree():
			Sfx.play_at(&"bolt_home", _rifle.global_position, -11.0)


## Where the loading hand is, `at` (0..1) through a reload (GunReload.WAYS).
static func fetching(at: float, path: Array = GunReload.WAYS.magazine.path) -> float:
	return GunReload.along(path, at)


static func _fetch(own: Vector3, feed: Vector3, belt: Vector3, f: float) -> Vector3:
	return own.lerp(feed, f) if f <= 1.0 else feed.lerp(belt, f - 1.0)


## Turns bone `i` by `by`, given in the skeleton's axes.
func _turn(sk: Skeleton3D, i: int, by: Basis) -> void:
	GroundArms.set_basis(sk, i, by * sk.get_bone_global_pose(i).basis)


## Bends one arm so its wrist is at `wrist`, the elbow towards `pole`, the
## fingers along `fingers`. `out` is where the back of the right hand (the
## palm of the left) looks: both hands' local X in this rig.
func _arm(sk: Skeleton3D, s: String, wrist: Vector3, fingers: Vector3, out: Vector3, pole: Vector3) -> void:
	var a := sk.get_bone_global_pose(_b["upperarm_" + s]).origin
	var elbow := elbow_at(a, wrist, _reach[s][0], _reach[s][1], pole)
	if lying > 0.0:
		elbow = elbow.lerp(GroundArms.elbow_down(a, wrist, _reach[s][0], _reach[s][1], elbow, floor_up), lying)
	GroundArms.bend(sk, [_b["upperarm_" + s], _b["lowerarm_" + s], _b["hand_" + s]], elbow, wrist, fingers, out)


## The elbow of an arm from `a` to `w` with bones l1, l2, bent to `pole`.
## Out of reach, the arm is straight.
static func elbow_at(a: Vector3, w: Vector3, l1: float, l2: float, pole: Vector3) -> Vector3:
	var to := w - a
	var d := clampf(to.length(), absf(l1 - l2) + 0.001, l1 + l2 - 0.001)
	var dir := to.normalized()
	var along := (l1 * l1 - l2 * l2 + d * d) / (2.0 * d)
	var out := (pole - dir * pole.dot(dir)).normalized()
	return a + dir * along + out * sqrt(maxf(0.0, l1 * l1 - along * along))
