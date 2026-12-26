class_name HarePose
extends HorsePose
## Moves the hare's skeleton (assets/rojan/herd/hare.glb), with the horse's
## way of turning bones: a hare bounds, its back closing and opening as the
## hind feet pass the fore, and at rest its feet stay where they are.

const FORES := ["arm", "fore", "paw"]
const HINDS := ["thigh", "shank", "foot"]

var up := 0.0                    ## 0..1 sitting up to look
var _run := 0.0


## One frame. `v` in the model's own size, metres a second.
func step(delta: float, v: float, turning: float, _ground: Callable, _slope: float) -> void:
	_t += delta
	var pace := absf(v)
	var big := clampf(pace / 18.0, 0.0, 1.0)      # a full run, not a hop
	_run = move_toward(_run, clampf(pace / 2.0, 0.0, 1.0), delta * 6.0)
	cycle = fposmod(cycle + pace / lerpf(1.3, 8.6, sqrt(big)) * delta, 1.0)
	var w := TAU * cycle
	var open := sin(w) * _run * lerpf(0.55, 1.0, big)      # 1 stretched out, -1 gathered
	var rest := 1.0 - _run
	var breath := sin(_t * 2.6) * 0.006
	var pitch := -0.92 * up * rest + 0.10 * lie + sin(w + 1.1) * 0.10 * _run
	_drop = Vector2(0.0, breath + 0.10 * up * rest - 0.17 * lie * rest - 0.05 * bow * rest + (0.05 + 0.13 * absf(sin(w))) * _run)
	_sk.set_bone_pose_position(_bone["root"], _sk.get_bone_rest(_bone["root"]).origin + Vector3(0.0, _drop.y, 0.0))
	var side := clampf(turning * 0.08, -0.2, 0.2)
	_put("root", "", pitch)
	_put("pelvis", "root", pitch + open * 0.30 - 0.06 * _run)
	_put("spine", "root", pitch - open * 0.10, side)
	_put("chest", "spine", pitch - open * 0.24 + bow * 0.20 * rest, side)
	var head := look.y + bow * 0.9 * rest + 0.12 * _run + 0.25 * lie * rest
	_put("neck", "chest", pitch * 0.75 + bow * 1.0 * rest + 0.20 * _run + 0.35 * lie * rest, look.x * 0.5)
	_put("head", "neck", head, look.x * 0.5)
	for s: String in ["L", "R"]:
		_fore_leg(s, open, pitch)
		_hind_leg(s, open)
	_put("tail", "pelvis", float(_turn.pelvis) + 0.25 * _run + 0.35 * lie)
	for e in 2:
		var s: String = ["L", "R"][e]
		_flick[e] = maxf(0.0, _flick[e] - delta * 2.6)
		if _flick[e] <= 0.0 and _rng.randf() < delta * 0.30:
			_flick[e] = 1.0
		var back := lerpf(-0.10 - 0.25 * bow, 0.0, up) - 0.95 * maxf(lie, 0.0) * rest - 0.55 * big + sin(w - 1.0) * 0.12 * _run
		_put("ear" + s, "head", float(_turn.head) + back + sin(_flick[e] * PI) * 0.30, sin(_flick[e] * PI) * 0.35)
		_put("tip" + s, "ear" + s, float(_turn["ear" + s]) - 0.10 - 0.20 * big)


func _fore_leg(s: String, open: float, _pitch: float) -> void:
	var b := [FORES[0] + s, FORES[1] + s, FORES[2] + s]
	var shoulder := _body_at(["root", "spine", "chest", b[0]])
	# standing: the wrist stays over its paw; sitting up, the paws hang
	_bend(b[0], b[1], b[2], "chest", shoulder, _at(b[2]) + Vector2(0.10 * lie, -0.07 * lie), -1.0)
	var paw := -0.35 * lie
	if up > 0.0:
		_put(b[0], "chest", lerp_angle(_turn[b[0]], 0.15, up))
		_put(b[1], b[0], lerp_angle(_turn[b[1]], -0.75, up))
		paw = lerpf(paw, 0.95, up)
	if _run > 0.0:
		_put(b[0], "chest", lerp_angle(_turn[b[0]], float(_turn.chest) - open * 0.95 - 0.10, _run))
		_put(b[1], b[0], lerp_angle(_turn[b[1]], -open * 1.05 - 0.25, _run))
		paw = lerpf(paw, 0.55 - open * 0.75, _run)
	_put(b[2], b[1], paw)


func _hind_leg(s: String, open: float) -> void:
	var b := [HINDS[0] + s, HINDS[1] + s, HINDS[2] + s]
	var hip := _body_at(["root", "pelvis", b[0]])
	_bend(b[0], b[1], b[2], "pelvis", hip, _at(b[2]) + Vector2(-0.02 * up, -0.09 * maxf(up, lie)), 1.0)
	var foot := -0.13 * maxf(up, lie)
	if _run > 0.0:
		_put(b[0], "pelvis", lerp_angle(_turn[b[0]], float(_turn.pelvis) + open * 0.85 - 0.05, _run))
		_put(b[1], b[0], lerp_angle(_turn[b[1]], open * 0.55, _run))
		foot = lerpf(foot, 0.95 + open * 0.95, _run)
	_put(b[2], b[1], foot)
