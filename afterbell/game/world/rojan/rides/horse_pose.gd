class_name HorsePose
extends RefCounted
## Moves the horse's skeleton. There are no clips: each hoof follows its own
## beat (walk: four even beats; trot: diagonal pairs; canter: three; gallop:
## four gathered beats), stays where it was set down while it carries weight,
## and the leg is bent to reach it, so hooves do not slide and stand on the
## slope under them. The back, neck, tail and ears follow the stride.
##
## All leg work is in the skeleton's side plane (+Z forward, +Y up): an angle
## is a turn about X, a bone's angle its turn from the rest pose.

## Per gait: speed m/s, strides' beats per hoof [hind L, fore L, hind R,
## fore R], metres a stride covers, share of it a hoof is down, lift.
const GAITS := {
	"walk": {"v": 1.8, "beats": [0.0, 0.25, 0.5, 0.75], "stride": 1.62, "down": 0.62, "lift": 0.11, "bob": 0.012, "rock": 0.012},
	"trot": {"v": 4.2, "beats": [0.0, 0.5, 0.5, 1.0], "stride": 2.55, "down": 0.38, "lift": 0.17, "bob": 0.035, "rock": 0.01},
	"canter": {"v": 7.5, "beats": [0.30, 0.62, 0.0, 0.30], "stride": 3.75, "down": 0.27, "lift": 0.23, "bob": 0.05, "rock": 0.065},
	"gallop": {"v": 13.5, "beats": [0.12, 0.60, 0.0, 0.46], "stride": 6.0, "down": 0.14, "lift": 0.30, "bob": 0.06, "rock": 0.075},
}
const ORDER := ["walk", "trot", "canter", "gallop"]
const LEGS := ["hL", "fL", "hR", "fR"]
const FORE := ["shoulder", "arm", "fore", "fcannon", "fpastern", "fhoof"]
const HIND := ["thigh", "gaskin", "hcannon", "hpastern", "hhoof"]

signal hoof_down(at: Vector3, leg: int)

var cycle := 0.0                 ## 0..1 through a stride
var gait := "walk"
var neck := 0.0                  ## lowered (+) or raised (-), radians
var bow := 0.0                   ## the whole neck let down from its root, radians (grazing)
var look := Vector2.ZERO         ## head turned: yaw, pitch
var ears := 0.0                  ## laid back 0..1
var tuck := 0.0                  ## 0 on the ground .. 1 in a leap
var rise := 0.0                  ## the leap's way: 1 going up, -1 coming down
var stumble := 0.0               ## 0..1 down on its knees
var lie := 0.0                   ## 0..1 lying down
var low := 0.72                  ## how far the body goes down to lie
var hoofs: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]   ## in the mount's frame
var planted: Array[bool] = [true, true, true, true]

var _sk: Skeleton3D
var _bone := {}                  ## name -> index
var _rest := {}                  ## name -> rest place in the skeleton
var _local := {}                 ## name -> rest turn from its parent
var _axis := {}                  ## name -> the skeleton's X in its parent's rest
var _axis_y := {}
var _turn := {}                  ## name -> angle now
var _beats := [0.0, 0.25, 0.5, 0.75]
var _g := {"stride": 1.6, "down": 0.62, "lift": 0.1, "bob": 0.0, "rock": 0.0}
var _go := 0.0                   ## how much it is stepping, 0..1
var _t := 0.0
var _swish := 0.0
var _flick := [0.0, 0.0]
var _rng := RandomNumberGenerator.new()


func setup(sk: Skeleton3D, seed_value := 1) -> void:
	_sk = sk
	_rng.seed = seed_value
	_t = _rng.randf() * 20.0
	for i in sk.get_bone_count():
		var n := sk.get_bone_name(i)
		_bone[n] = i
		_rest[n] = sk.get_bone_global_rest(i).origin
		_local[n] = sk.get_bone_rest(i).basis.get_rotation_quaternion()
		var up := sk.get_bone_parent(i)
		var pb := sk.get_bone_global_rest(up).basis.orthonormalized() if up >= 0 else Basis.IDENTITY
		_axis[n] = (pb.inverse() * Vector3.RIGHT).normalized()
		_axis_y[n] = (pb.inverse() * Vector3.UP).normalized()
		_turn[n] = 0.0


func ready() -> bool:
	return _sk != null and _bone.has("fhoofL") and _bone.has("hhoofR")


## The gait for a speed.
static func gait_for(v: float) -> String:
	if v < 2.7: return "walk"
	if v < 5.7: return "trot"
	if v < 10.0: return "canter"
	return "gallop"


static func _ang(v: Vector2) -> float:
	return atan2(v.x, v.y)      # from +Y towards +Z; x is z, y is y


static func _spin(v: Vector2, a: float) -> Vector2:
	return Vector2(v.x * cos(a) + v.y * sin(a), v.y * cos(a) - v.x * sin(a))


func _at(n: String) -> Vector2:
	var p: Vector3 = _rest[n]
	return Vector2(p.z, p.y)


func _put(n: String, up: String, angle: float, bend := 0.0) -> void:
	_turn[n] = angle
	var q := Quaternion(_axis[n], angle - float(_turn.get(up, 0.0)))
	if bend != 0.0:
		q = Quaternion(_axis_y[n], bend) * q
	_sk.set_bone_pose_rotation(_bone[n], q * (_local[n] as Quaternion))


## One frame. `v` forward speed, `turning` radians a second, `ground` gives
## the ground's height over the mount's own at a place in its frame, `slope`
## is how the body lies (radians, nose up is below 0).
func step(delta: float, v: float, turning: float, ground: Callable, slope: float) -> void:
	_t += delta
	var pace := absf(v)
	gait = gait_for(pace)
	var want: Dictionary = GAITS[gait]
	var k := 1.0 - exp(-4.0 * delta)
	for key: String in _g:
		_g[key] = lerpf(_g[key], want[key], k)
	for i in 4:
		_beats[i] = fposmod(_beats[i] + wrapf(float(want.beats[i]) - _beats[i], -0.5, 0.5) * k, 1.0)
	var stepping := clampf(maxf(pace / 0.7, absf(turning) * 0.9), 0.0, 1.0)
	_go = move_toward(_go, stepping, delta * 3.5)
	# short steps when slow: the beat never drops under a slow walk's
	var beat := maxf(pace / float(_g.stride), 0.85 * stepping)
	var stride := pace / maxf(beat, 0.01) * signf(v if v != 0.0 else 1.0)
	cycle = fposmod(cycle + beat * delta, 1.0)
	_body(delta, pace, turning, slope)
	for i in 4:
		_leg(i, stride, ground, slope)
	_tail_and_ears(delta, pace, turning)


func _body(_delta: float, pace: float, turning: float, _slope: float) -> void:
	var two := gait in ["walk", "trot"]
	var w := TAU * cycle
	var bob := sin(w * 2.0 + 0.6) * float(_g.bob) if two else sin(w - 0.9) * float(_g.bob)
	var rock := sin(w * 2.0) * float(_g.rock) if two else sin(w + 0.7) * float(_g.rock)
	bob *= _go
	rock *= _go
	var breath := sin(_t * (1.5 + pace * 0.25)) * 0.004
	var drop := Vector3(0.0, bob + breath - stumble * 0.24 - lie * low - tuck * 0.02, 0.0)
	_sk.set_bone_pose_position(_bone["root"], (_sk.get_bone_rest(_bone["root"]).origin) + drop)
	_drop = Vector2(0.0, drop.y)
	var lean := rock + tuck * -0.16 * rise + stumble * 0.26
	_put("root", "", lean)
	# the back closes and opens under a canter and a gallop
	var flex := (0.0 if two else sin(w + 2.4) * 0.05 * _go) + tuck * 0.05
	var side := clampf(turning * 0.10, -0.16, 0.16)
	_put("pelvis", "root", lean + flex)
	_put("spine1", "root", lean + flex * 0.4)
	_put("spine2", "spine1", lean, side * 0.4)
	_put("chest", "spine2", lean - flex * 0.6, side * 0.6)
	# the neck stretches with speed and nods with the stride, the head stays level
	var reach := smoothstep(5.0, 13.0, pace) * 0.34 + neck + stumble * 0.5 + lie * 0.35 - tuck * 0.12
	var nod := (sin(w * 2.0 + 2.2) * 0.045 if gait == "walk" else (0.02 * sin(w * 2.0) if two else sin(w + 0.7 + PI) * 0.10)) * _go
	var n := lean + reach + nod + sin(_t * 0.7) * 0.012
	var yaw := look.x + side
	_put("neck1", "chest", lean + (n - lean) * 0.5 + bow, yaw * 0.3)
	_put("neck2", "neck1", lean + (n - lean) * 0.85 + bow, yaw * 0.3)
	_put("neck3", "neck2", n + bow, yaw * 0.25)
	_put("head", "neck3", n * 0.45 + neck * 0.12 + bow * 0.6 - look.y - smoothstep(8.0, 13.0, pace) * 0.24, yaw * 0.25)
	_put("jaw", "head", float(_turn.head) + (0.05 if pace > 9.0 else 0.0))


var _drop := Vector2.ZERO


## Where a joint is now, from its parent joint's place and turn.
func _move(up_now: Vector2, up_name: String, n: String, turn: float) -> Vector2:
	return up_now + _spin(_at(n) - _at(up_name), turn)


func _leg(i: int, stride: float, ground: Callable, slope: float) -> void:
	var fore := i % 2 == 1
	var s := "L" if i < 2 else "R"
	var toe := ("fhoof" if fore else "hhoof") + s
	var rest := _at(toe)
	rest.y = 0.0
	var x: float = (_rest[toe] as Vector3).x
	# how far through its own step
	var p := fposmod(cycle - _beats[i], 1.0)
	var down: float = _g.down
	var reach := stride * down * 0.5
	var z := 0.0
	var up := 0.0
	var fold := 0.0
	var was := planted[i]
	planted[i] = p < down or _go < 0.05
	if p < down:
		z = reach * (1.0 - 2.0 * p / down)
	else:
		var q := (p - down) / (1.0 - down)
		z = reach * (-1.0 + 2.0 * smoothstep(0.0, 1.0, q))
		up = sin(PI * pow(q, 0.85)) * float(_g.lift) * (1.0 if fore else 0.8)
		fold = sin(PI * clampf(q * 1.25, 0.0, 1.0))
	z *= _go
	up *= _go
	fold *= _go * clampf(float(_g.lift) * 5.5, 0.4, 1.35)
	if planted[i] and not was and _go > 0.3 and tuck < 0.1:
		hoof_down.emit(Vector3(x, 0.0, rest.x + z), i)
	var h: float = clampf(float(ground.call(Vector3(x, 0.0, rest.x + z))), -0.45, 0.45) if ground.is_valid() else 0.0
	var foot := Vector2(rest.x + z, h + up)
	hoofs[i] = Vector3(x, foot.y, foot.x)
	# from the mount's level frame into the body's own slope
	foot = _spin(foot, -slope)
	if tuck > 0.0:
		var air := Vector2(rest.x + (0.16 + 0.12 * -rise), 0.42 - 0.22 * maxf(0.0, -rise)) if fore \
				else Vector2(rest.x - 0.42 * maxf(0.0, rise) + 0.10 * maxf(0.0, -rise), 0.20 + 0.20 * maxf(0.0, -rise))
		foot = foot.lerp(air, tuck)
		fold = lerpf(fold, (1.25 if fore else 0.7) * (1.0 - 0.7 * maxf(0.0, -rise)), tuck)
	if stumble > 0.0 and fore:
		foot = foot.lerp(Vector2(rest.x - 0.36, 0.05), stumble)
		fold = lerpf(fold, 1.2, stumble)
	if lie > 0.0:
		foot = foot.lerp(Vector2(rest.x + (-0.30 if fore else 0.42), 0.06), lie)
		fold = lerpf(fold, 1.3 if fore else 0.2, lie)
	if fore:
		_fore(s, foot, fold)
	else:
		_hind(s, foot, fold)


func _body_at(chain: Array) -> Vector2:
	var at := _drop + _at("root")
	for j in range(1, chain.size()):
		at = _move(at, chain[j - 1], chain[j], _turn[chain[j - 1]])
	return at


func _fore(s: String, foot: Vector2, fold: float) -> void:
	var b := ["shoulder" + s, "arm" + s, "fore" + s, "fcannon" + s, "fpastern" + s, "fhoof" + s]
	var base: float = _turn.chest
	var blade := _body_at(["root", "spine1", "spine2", "chest", b[0]])
	var ahead := clampf((foot.x - _at(b[5]).x) / 0.6, -1.2, 1.2)
	var high := clampf(foot.y / 0.4, 0.0, 1.0)
	_put(b[0], "chest", base - 0.17 * ahead)
	_put(b[1], b[0], base - 0.34 * ahead - 0.30 * high)
	var elbow := _move(_move(blade, b[0], b[1], _turn[b[0]]), b[1], b[2], _turn[b[1]])
	var fet := foot + _at(b[4]) - Vector2(_at(b[5]).x, 0.0)
	_bend(b[2], b[3], b[4], b[1], elbow, fet, 1.0)
	_put(b[4], b[3], fold * 1.15 + (0.0 if fold > 0.0 else -0.10 * maxf(0.0, -ahead)))
	_put(b[5], b[4], fold * 1.6 + (0.25 * maxf(0.0, -ahead) if fold <= 0.0 else 0.0))
	if lie > 0.0:
		# the knee ahead on the ground, the foot back under the chest
		_fold(b, 2, [Vector2(1.0, 0.03), Vector2(-1.0, -0.02), Vector2(-1.0, 0.0), Vector2(-1.0, -0.1)])


func _hind(s: String, foot: Vector2, fold: float) -> void:
	var b := ["thigh" + s, "gaskin" + s, "hcannon" + s, "hpastern" + s, "hhoof" + s]
	var base: float = _turn.pelvis
	var hip := _body_at(["root", "pelvis", b[0]])
	var ahead := clampf((foot.x - _at(b[4]).x) / 0.6, -1.2, 1.2)
	var high := clampf(foot.y / 0.4, 0.0, 1.0)
	_put(b[0], "pelvis", base - 0.40 * ahead - 0.34 * high)
	var stifle := _move(hip, b[0], b[1], _turn[b[0]])
	var fet := foot + _at(b[3]) - Vector2(_at(b[4]).x, 0.0)
	_bend(b[1], b[2], b[3], b[0], stifle, fet, -1.0)
	_put(b[3], b[2], fold * 1.0)
	_put(b[4], b[3], fold * 1.45 + (0.25 * maxf(0.0, -ahead) if fold <= 0.0 else 0.0))
	if lie > 0.0:
		# the stifle ahead, the hock on the ground, the foot forward again
		_fold(b, 0, [Vector2(0.72, -0.62), Vector2(-0.95, -0.30), Vector2(1.0, 0.02), Vector2(1.0, 0.0), Vector2(1.0, -0.1)])


## Lays the bones of a leg from `first` on along `ways` as the body lies down.
func _fold(b: Array, first: int, ways: Array) -> void:
	for i in ways.size():
		var n: String = b[first + i]
		var up: String = b[first + i - 1] if first + i > 0 else "pelvis"
		var rest: Vector2 = _at(b[first + i + 1]) - _at(n) if first + i + 1 < b.size() else Vector2(0.06, -0.07)
		_put(n, up, lerp_angle(_turn[n], wrapf(_ang(ways[i]) - _ang(rest), -PI, PI), smoothstep(0.0, 1.0, lie)))


## Turns two bones so that the end of the second reaches `to`; `way` 1 bends
## the middle joint forwards, -1 backwards.
func _bend(one: String, two: String, end: String, up: String, from: Vector2, to: Vector2, way: float) -> void:
	var r1 := _at(two) - _at(one)
	var r2 := _at(end) - _at(two)
	var l1 := r1.length()
	var l2 := r2.length()
	var line := to - from
	var d := clampf(line.length(), absf(l1 - l2) + 0.02, l1 + l2 - 0.002)
	var open := acos(clampf((l1 * l1 + d * d - l2 * l2) / (2.0 * l1 * d), -1.0, 1.0))
	var mid := from + _spin(line.normalized(), -way * open) * l1
	var tip := from + line.normalized() * d
	_put(one, up, wrapf(_ang(mid - from) - _ang(r1), -PI, PI))
	_put(two, one, wrapf(_ang(tip - mid) - _ang(r2), -PI, PI))


func _tail_and_ears(delta: float, pace: float, turning: float) -> void:
	_swish = maxf(0.0, _swish - delta)
	if _swish <= 0.0 and _rng.randf() < delta * (0.22 if pace < 1.0 else 0.05):
		_swish = 1.1
	var fast := smoothstep(3.0, 12.0, pace)
	var lift := -0.62 * fast - tuck * 0.3
	var w := TAU * cycle
	for j in range(1, 5):
		var n := "tail%d" % j
		var up := "pelvis" if j == 1 else "tail%d" % (j - 1)
		var a := float(_turn.pelvis) * 0.5 + lift * (0.55 + 0.15 * j) + sin(w - j * 0.7) * 0.07 * fast
		var side := sin(_t * 1.1 - j * 0.5) * 0.03 + sin((1.1 - _swish) * 9.0 - j * 0.6) * 0.34 * _swish - turning * 0.06
		_put(n, up, a, side)
	for e in 2:
		var s: String = ["L", "R"][e]
		_flick[e] = maxf(0.0, _flick[e] - delta * 3.0)
		if _flick[e] <= 0.0 and _rng.randf() < delta * 0.35:
			_flick[e] = 1.0
		var back := lerpf(0.05 * sin(_t * 0.4 + e), -0.75, maxf(ears, fast * 0.6))
		_put("ear" + s, "head", float(_turn.head) + back - sin(_flick[e] * PI) * 0.35, look.x * 0.4 + sin(_flick[e] * PI) * 0.4)


## A place that moves with a bone (given where it is at rest), in the skeleton.
func carried(bone: String, rest_at: Vector3) -> Vector3:
	var i: int = _bone[bone]
	return _sk.get_bone_global_pose(i) * (_sk.get_bone_global_rest(i).affine_inverse() * rest_at)
