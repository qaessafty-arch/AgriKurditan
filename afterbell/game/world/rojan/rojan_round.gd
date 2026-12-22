class_name RojanRound
extends RefCounted
## One villager's work: a round of stops, walked one after another, with
## something to do at each. A single stop is someone who stays there: a
## guest on a bench, a gardener on their knees. RojanFolk steps it and takes
## over when shots fall.
##
## A stop: at (x, z), yaw, clip held there, act (a gesture made now and
## then, or ""), wait in seconds, lift (metres off the ground).

const GESTURE_EVERY := Vector2(2.6, 4.6)

var stops: Array = []
var role := ""
var load_mesh: Mesh            ## carried in the right hand, or null
var hang := 0.0                ## how far below the hand its foot is
var i := 0
var walking := false
var left := 0.0                ## seconds left at this stop
var _gesture := 0.0
var _load: MeshInstance3D
var _hand: BoneAttachment3D


func _init(p_role: String, p_stops: Array, p_load: Mesh = null, p_hang := 0.0) -> void:
	role = p_role
	stops = p_stops
	load_mesh = p_load
	hang = p_hang


static func stop(at: Vector2, yaw: float, clip := &"Idle", act := &"", wait := 6.0, lift := 0.0) -> Dictionary:
	return {"at": at, "yaw": yaw, "clip": clip, "act": act, "wait": wait, "lift": lift}


## Puts `p` at the first stop with its load in hand.
func start(folk: RojanFolk, p: Node3D, model: CharacterModel) -> void:
	if load_mesh:
		_hand = BoneAttachment3D.new()
		_hand.bone_name = model.bone("hand_r")
		model.skeleton.add_child(_hand)
		_load = MeshInstance3D.new()
		_load.mesh = load_mesh
		_load.top_level = true
		_load.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_load.visibility_range_end = 45.0
		_hand.add_child(_load)
	folk.place(p, stops[0].at, stops[0].lift)
	p.rotation.y = stops[0].yaw
	_arrive(p)


func _arrive(p: Node3D) -> void:
	walking = false
	var s: Dictionary = stops[i]
	left = float(s.wait) * randf_range(0.8, 1.3)
	_gesture = 0.5 if stops.size() > 1 else randf_range(1.0, 6.0)
	(p.get_meta("animator") as PlayerAnimator).ease_idle(s.clip)


## Back at it after a fright: whatever was being done is done again.
func resume(p: Node3D) -> void:
	if not walking:
		_arrive(p)


## Someone is asked for at stop `k`: they set off now, unless there already.
func call_to(k: int) -> void:
	if i != k and not walking:
		left = 0.0


## Moves `p` on; returns its walking speed.
func step(folk: RojanFolk, p: Node3D, delta: float) -> float:
	var s: Dictionary = stops[i]
	var an: PlayerAnimator = p.get_meta("animator")
	var speed := 0.0
	if walking:
		var q := folk.at(p)
		var to: Vector2 = (s.at as Vector2) - q
		if to.length() < 0.06:
			folk.place(p, s.at, s.lift)
			_arrive(p)
		else:
			speed = RojanFolk.SPEED
			folk.place(p, q + to.normalized() * minf(speed * delta, to.length()))
			p.rotation.y = lerp_angle(p.rotation.y, atan2(to.x, to.y), minf(1.0, delta * 6.0))
	else:
		p.rotation.y = lerp_angle(p.rotation.y, s.yaw, minf(1.0, delta * 5.0))
		_gesture -= delta
		if s.act != &"" and _gesture <= 0.0:
			_gesture = randf_range(GESTURE_EVERY.x, GESTURE_EVERY.y)
			an.play_action(s.act, 0.8)
		left -= delta
		if left <= 0.0 and stops.size() > 1:
			i = (i + 1) % stops.size()
			walking = true
			an.ease_idle(&"Idle")
	carry(p)
	return speed


## The load hangs straight down from the hand, however the arm swings.
func carry(p: Node3D) -> void:
	if _load:
		_load.global_transform = Transform3D(Basis(Vector3.UP, p.global_rotation.y + PI * 0.5), _hand.global_position + Vector3.DOWN * hang)
