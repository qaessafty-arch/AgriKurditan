class_name EaglePose
extends RefCounted
## Moves the giant eagle's skeleton, without clips: wings that fold in three
## places with their feathers closing like a fan, a beat whose upstroke is
## drawn in and whose tips bend under load, feet that stay where they were
## set down, a head that keeps level while the body tilts. The eagle sets
## the wishes below; step() moves towards them.
##
## Axes are the skeleton's: +Z ahead, +Y up, +X its left. A turn is given for
## the left side; the right is its mirror.

const FOLD_ARM := 65.0
const FOLD_FORE := -122.0
const FOLD_HAND := 135.0
const FOLD_PRIM := [-73.0, -51.0, -25.0, 3.0]
const HIP := Vector2(-0.20, 1.70)      ## z, y at rest
const KNEE := Vector2(0.08, 1.24)
const HEEL := Vector2(-0.26, 0.74)
const FOOT := Vector2(-0.06, 0.085)
const STRIDE := 1.15
# eating: the breast tips down and the hips sink over the feet, or the
# bill stops a metre above the meat
const STOOP := 0.72
const SINK := 0.34
const NECK := 1.1

signal beat_down(power: float)
signal step_down(side: int)

# wishes
var walk := 0.0                ## m/s on foot, below 0 back
var air := 0.0                 ## legs drawn up, 0..1
var fold := 1.0                ## wings: 0 spread .. 1 closed
var beat := 0.0                ## how hard it beats, 0 gliding .. 1
var rate := 1.1                ## beats a second
var brake := 0.0               ## wings raised against the air, feet ahead
var sit := 0.0                 ## 0 standing .. 1 down on its breast
var bank_rate := 0.0
var nose := 0.0                ## the body's pitch now, for the level head
var bank := 0.0
var look := Vector2.ZERO       ## yaw, pitch of the head
var cry := 0.0                 ## the bill open, 0..1
var preen := 0.0
var peck := 0.0                ## the head down at what it eats
var wind := 0.0                ## the outer feathers tremble in it
var foot_y: Array[float] = [0.0, 0.0]   ## ground under each foot, from the root

var cycle := 0.0
var step_at := 0.0
var planted: Array[bool] = [true, true]
var feet: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var elev := 0.0                ## the left arm's height angle now (for tests)

var _sk: Skeleton3D
var _id := {}
var _g := {}                   ## name -> rest basis in the skeleton
var _up := {}                  ## name -> parent's rest basis, inverted
var _rest := {}
var _t := 0.0
var _now := {"fold": 1.0, "beat": 0.0, "air": 0.0, "brake": 0.0, "sit": 0.0, "go": 0.0, "sx": 0.0, "lx": 0.0, "ly": 0.0, "cry": 0.0, "preen": 0.0, "peck": 0.0}


func setup(sk: Skeleton3D, seed_value := 1) -> void:
	_sk = sk
	_t = float(seed_value % 97)
	for i in sk.get_bone_count():
		var n := sk.get_bone_name(i)
		var r := sk.get_bone_global_rest(i)
		_id[n] = i
		_g[n] = r.basis.orthonormalized()
		_rest[n] = r.origin
		var p := sk.get_bone_parent(i)
		_up[n] = Basis.IDENTITY if p < 0 else sk.get_bone_global_rest(p).basis.orthonormalized().inverse()


## A place on the model at rest, carried by a bone (skeleton space).
func carried(bone: String, at: Vector3) -> Vector3:
	return _sk.get_bone_global_pose(_id[bone]) * (_sk.get_bone_global_rest(_id[bone]).affine_inverse() * at)


func tilt_of(bone: String) -> Basis:
	return _sk.get_bone_global_pose(_id[bone]).basis.orthonormalized() * (_g[bone] as Basis).inverse()


func _turn(bone: String, b: Basis) -> void:
	_sk.set_bone_pose_rotation(_id[bone], ((_up[bone] as Basis) * b * (_g[bone] as Basis)).get_rotation_quaternion())


## The same turn for the left (side 1) or, mirrored, the right (-1).
static func _side(x: float, y: float, z: float, s: float) -> Basis:
	return Basis(Vector3.BACK, z * s) * Basis(Vector3.RIGHT, x) * Basis(Vector3.UP, y * s)


func _ease(k: String, to: float, speed: float, delta: float) -> float:
	_now[k] = lerpf(_now[k], to, 1.0 - exp(-speed * delta))
	return _now[k]


func step(delta: float) -> void:
	_t += delta
	var f := _ease("fold", fold, 5.0, delta)
	var b := _ease("beat", beat, 4.5, delta)
	var a := _ease("air", air, 3.2, delta)
	var br := _ease("brake", brake, 4.0, delta)
	var si := _ease("sit", sit, 4.0, delta)
	var was := cycle
	if beat > 0.05 or b > 0.08:
		cycle = fposmod(cycle + delta * rate, 1.0)
	if beat > 0.05 and was > cycle:
		beat_down.emit(beat)
	_body(delta, a, b, br, si)
	_wings(f, b, br, a)
	_legs(delta, a, br, si)


func _body(delta: float, a: float, b: float, br: float, si: float) -> void:
	var breath := sin(_t * 1.7)
	var swing := sin((cycle - 0.08) * TAU)
	var pk := _ease("peck", peck, 7.0, delta)
	var drop := -0.80 * si - SINK * pk + 0.13 * b * a * swing + 0.008 * breath
	var stride := absf(sin(step_at * TAU)) * 0.05 * float(_now.go)
	var root: int = _id.root
	_sk.set_bone_pose_position(root, _sk.get_bone_rest(root).origin + Vector3(0.0, drop - stride, 0.0))
	# standing it carries its breast high; in the air it lies along its way
	var raise := pk * STOOP - 0.20 * (1.0 - a) * (1.0 - si) - 0.50 * br
	_turn("root", Basis(Vector3.RIGHT, raise + 0.05 * b * a * sin(cycle * TAU + 0.6)))
	_turn("body", Basis(Vector3.BACK, sin(step_at * TAU) * 0.05 * float(_now.go)))
	_turn("chest", Basis(Vector3.RIGHT, 0.012 * breath))
	# the head stays level and looks where it will
	var level := -(raise * (1.0 - pk) - pk * NECK + clampf(nose, -0.7, 0.7) * a * 0.75)
	var pr := _ease("preen", preen, 2.0, delta)
	var lx := _ease("lx", look.x, 7.0, delta) * (1.0 - pk) + pr * 1.9
	var ly := _ease("ly", look.y, 7.0, delta) * (1.0 - pk) + pr * 0.35
	var nod := sin(step_at * TAU * 2.0) * 0.05 * float(_now.go)
	var stretch := a * 0.30 + si * -0.15      # neck out ahead in the air
	var each := level / 3.0
	_turn("neck1", _side(each + stretch * 0.9 + nod, lx * 0.22, 0.0, 1.0))
	_turn("neck2", _side(each - stretch * 0.1 - nod, lx * 0.26, 0.0, 1.0))
	_turn("neck3", _side(each - stretch * 0.4, lx * 0.26, 0.0, 1.0))
	_turn("head", Basis(Vector3.BACK, clampf(bank, -0.9, 0.9) * -0.7 * a) * _side(-stretch * 0.4 + ly, lx * 0.26, 0.0, 1.0))
	var open := _ease("cry", cry, 9.0, delta)
	_turn("jaw", Basis(Vector3.RIGHT, open * 0.42))
	# the tail: a rudder in turns, a fan and an air brake when slowing
	var fan := lerpf(-0.30, 0.05, a) + 0.22 * br + clampf(absf(bank), 0.0, 1.0) * 0.12
	_turn("tail", _side(0.10 * (1.0 - a) + 0.50 * br + 0.06 * b * a * sin(cycle * TAU) + 0.015 * breath, 0.0, clampf(bank_rate * 0.5 + bank * 0.25, -0.5, 0.5) * a, 1.0))
	_turn("tailL", Basis(Vector3.UP, fan))
	_turn("tailR", Basis(Vector3.UP, -fan))


func _wings(f: float, b: float, br: float, a: float) -> void:
	# down takes a little longer than up
	var q := cycle / 0.55 * PI if cycle < 0.55 else PI + (cycle - 0.55) / 0.45 * PI
	var c := cos(q)
	var s := sin(q)
	var down := maxf(0.0, s) * b
	var up := maxf(0.0, -s) * b
	var slow := sin(_t * 0.9) * 0.02 + sin(_t * 2.3) * 0.012
	for m: float in [1.0, -1.0]:
		var n := "L" if m > 0.0 else "R"
		# it steers by drawing one wing in and twisting the other
		var turn := clampf(bank_rate * m, -1.0, 1.0) * a
		var g := clampf(f + 0.30 * up + maxf(0.0, -turn) * 0.10, 0.0, 1.0)
		var open := 1.0 - smoothstep(0.55, 1.0, g)
		var e := (0.10 + slow + b * (0.78 * c + 0.06) + 0.45 * br + turn * 0.10) * open - 1.12 * smoothstep(0.45, 1.0, g)
		var twist := (0.22 * down - 0.16 * up - 0.75 * br - turn * 0.16) * open
		if m > 0.0:
			elev = e
		_turn("arm" + n, _side(twist * 0.35, deg_to_rad(FOLD_ARM) * g, e, m))
		_turn("fore" + n, _side(twist * 0.30, deg_to_rad(FOLD_FORE) * g, (-0.05 + 0.16 * down - 0.34 * up) * open, m))
		_turn("hand" + n, _side(twist * 0.45, deg_to_rad(FOLD_HAND) * g, (-0.02 + 0.30 * down - 0.55 * up + 0.10 * absf(a - b) * a) * open, m))
		_turn("tert" + n, _side(0.0, deg_to_rad(-68.0) * g, 0.0, m))
		for i in 3:
			_turn("sec%d%s" % [i + 1, n], _side(-0.10 * down, deg_to_rad(52.0 + 2.5 * i) * g, 0.0, m))
		for i in 4:
			# the outer feathers part and bend up under load
			var lift := (0.05 + 0.05 * i) * (0.55 * a * (1.0 - b) + 1.3 * down - 0.6 * up) * open + sin(_t * (27.0 + i * 3.0) + i) * 0.018 * wind
			_turn("prim%d%s" % [i + 1, n], _side(-0.12 * down, deg_to_rad(FOLD_PRIM[i]) * g, lift, m))


func _legs(delta: float, a: float, br: float, si: float) -> void:
	var go := _ease("go", clampf(absf(walk) / 1.2, 0.0, 1.0), 6.0, delta)
	var stride := STRIDE * lerpf(0.8, 1.7, clampf((absf(walk) - 1.5) / 3.5, 0.0, 1.0))
	step_at = fposmod(step_at + delta * walk / (stride * 2.0) * (1.0 - a), 1.0)
	for i in 2:
		var s := 1.0 if i == 0 else -1.0
		var n := "L" if i == 0 else "R"
		# down for the first 0.6 of its round, carried forward for the rest
		var p := fposmod(step_at + 0.5 * i, 1.0)
		var on := p < 0.6
		if on and not planted[i] and go > 0.3 and a < 0.3:
			step_down.emit(1 - 2 * i)
		planted[i] = on or go < 0.05
		var reach := stride * 0.6
		var z: float
		var lift := 0.0
		if on:
			z = lerpf(reach, -reach, p / 0.6)
		else:
			var k := (p - 0.6) / 0.4
			z = lerpf(-reach, reach, smoothstep(0.0, 1.0, k))
			lift = sin(k * PI) * 0.26
		var to := FOOT + Vector2(0.05 + z * go, lift * go + foot_y[i])
		var shin_w := lerpf(-0.10, -1.15, si)          # the foot's own bone lies down as it sits
		if not on:
			shin_w -= sin((p - 0.6) / 0.4 * PI) * 0.5 * go
		var ang := _solve(to, shin_w, si, float(_now.go))
		# in the air: drawn up under the tail; ahead and open to land
		var up := [-0.50, 0.60, 1.40]
		var out := [-0.75, -0.55, -0.80]
		for j in 3:
			ang[j] = lerpf(ang[j], lerpf(up[j], out[j], br), a)
		var root_x := float(_now.peck) * STOOP - 0.20 * (1.0 - a) * (1.0 - si) - 0.50 * br
		_turn("thigh" + n, Basis(Vector3.RIGHT, ang[0] - root_x))
		_turn("shin" + n, Basis(Vector3.RIGHT, ang[1] - ang[0]))
		_turn("tarsus" + n, Basis(Vector3.RIGHT, ang[2] - ang[1]))
		var flat: float = lerpf(0.0 if on else 0.55 * go * sin(clampf((p - 0.6) / 0.4, 0.0, 1.0) * PI), lerpf(1.75, -0.5, br), a)
		_turn("foot" + n, Basis(Vector3.RIGHT, flat - ang[2]))
		var grip := a * (1.0 - br) * 0.9 + (0.0 if on else 0.4 * go)
		_turn("toes" + n, Basis(Vector3.RIGHT, grip))
		_turn("hallux" + n, Basis(Vector3.RIGHT, -grip * 0.8))
		feet[i] = Vector3(0.37 * s, to.y, to.x)


## Turns of thigh, shin and tarsus (about X, from rest) that set the foot at
## `to`, the knee ahead. The hip moves with the body.
func _solve(to: Vector2, tarsus: float, si: float, _go: float) -> Array[float]:
	var pk := float(_now.peck)
	var root_y: float = 1.9 - 0.80 * si - SINK * pk
	var tip := pk * STOOP - 0.20 * (1.0 - si)
	var h := Vector2(HIP.x + 0.1, HIP.y - 1.9)          # from the root bone at z -0.1
	var hip := Vector2(-0.1 + h.x * cos(tip) + h.y * sin(tip), root_y + h.y * cos(tip) - h.x * sin(tip))
	var heel := to + _spin(HEEL - FOOT, tarsus)
	var l1 := HIP.distance_to(KNEE)
	var l2 := KNEE.distance_to(HEEL)
	var line := heel - hip
	var d := clampf(line.length(), absf(l1 - l2) + 0.02, l1 + l2 - 0.005)
	var dir := line.normalized()
	var along := (l1 * l1 + d * d - l2 * l2) / (2.0 * d)
	var ahead := Vector2(-dir.y, dir.x)
	if ahead.x < 0.0:
		ahead = -ahead
	var knee := hip + dir * along + ahead * sqrt(maxf(0.0, l1 * l1 - along * along))
	return [_between(KNEE - HIP, knee - hip), _between(HEEL - KNEE, hip + dir * d - knee), tarsus]


## A turn about X as it moves (z, y): +X carries up towards ahead.
static func _spin(v: Vector2, by: float) -> Vector2:
	return Vector2(v.x * cos(by) + v.y * sin(by), v.y * cos(by) - v.x * sin(by))


static func _between(a: Vector2, b: Vector2) -> float:
	return wrapf(atan2(b.x, b.y) - atan2(a.x, a.y), -PI, PI)
