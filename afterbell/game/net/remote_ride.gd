class_name RemoteRide
extends RefCounted
## What another player rides on the Rojan map, as this device sees it (F47):
## a horse or the giant eagle as a puppet with them in its saddle, or an
## off-roader standing where their device says. Their device moves it, as it
## moves them; nothing here can be mounted, driven or struck.

const KINDS := ["horse", "horse_grey", "horse_black", "horse_chestnut", "eagle", "boat", "boat_west", "offroader", "pickup", "wagon", "truck", "speedboat"]
const PHASES := ["ground", "leap", "takeoff", "air", "landing", "drive"]

var kind := ""
var node: Node3D
var _r: RemotePlayer
var _pose: RiderPose
var _to := Transform3D.IDENTITY
var _was := Vector3.INF
var _v := 0.0
var parked := {}               ## kind -> what they got down from, left standing here


## Whether a word about a ride makes sense together (Net._mount checks the rest).
static func fits(p_kind: String, phase: String) -> bool:
	return KINDS.has(p_kind) and (phase == "drive") == Offroader.MADE.has(p_kind) and (phase != "leap" or p_kind.begins_with("horse")) \
			and (phase in ["ground", "leap", "drive"] or p_kind == "eagle") and PHASES.has(phase)


func _init(r: RemotePlayer) -> void:
	_r = r


func on() -> bool:
	return node != null and is_instance_valid(node)


func word(p_kind: String, phase: String, pos: Vector3, yaw: float, pitch: float, roll: float) -> void:
	if p_kind != kind or not on():
		drop()
		if not fits(p_kind, phase) or _r.get_parent() == null:
			return
		_make(p_kind, pos, yaw)
	if _was != Vector3.INF:
		_v = lerpf(_v, minf(pos.distance_to(_was) * NetWorld.SEND_HZ, 45.0), 0.35)
	_was = pos
	if node is RideMount:
		(node as RideMount).net_update(pos, yaw, pitch, roll, phase, _v)
	else:
		_to = Transform3D(Basis.from_euler(Vector3(pitch, yaw, roll)), pos)


func _make(p_kind: String, pos: Vector3, yaw: float) -> void:
	kind = p_kind
	_was = Vector3.INF
	_v = 0.0
	if parked.has(kind) and is_instance_valid(parked[kind]):
		node = parked[kind]
		parked.erase(kind)
		_sit(pos, yaw)
		return
	if Offroader.MADE.has(kind):
		var c := Car.make(kind) as Offroader
		c.puppet = true
		c.freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
		c.freeze = true
		node = c
	else:
		var m: RideMount = RojanEagle.new() if kind == "eagle" else RowBoat.new() if kind.begins_with("boat") else RojanHorse.new()
		if m is RojanHorse:
			(m as RojanHorse).coat = RojanHorse.coat_of(kind)
		m.puppet = true
		m.team = &"ally"
		m.yaw = yaw
		node = m
	node.name = "RideOf%d_%s" % [_r.peer_id, kind]
	_r.get_parent().add_child(node)
	node.global_position = pos
	_sit(pos, yaw)


## Them into its saddle or seat.
func _sit(pos: Vector3, yaw: float) -> void:
	_to = Transform3D(Basis(Vector3.UP, yaw), pos)
	if node is Offroader:
		_r.animator.set_mode("ride")
		WheelHands.take(_r.model, node as Offroader)
	if node is RideMount:
		(node as RideMount).puppet_ridden = true
		if _pose == null:
			_pose = RiderPose.give(_r.model)
		_pose.begin(node as RideMount, 1)


## Moves it on and sets them on it. False when they ride nothing.
func step(delta: float) -> bool:
	if not on():
		return false
	var seat: Transform3D
	if node is RideMount:
		seat = (node as RideMount).seat()
		seat.origin -= seat.basis.y.normalized() * PlayerSaddle.HIPS
		_pose.ride(delta)
	else:
		var k := 1.0 - exp(-RemotePlayer.FOLLOW * delta)
		var far := node.global_position.distance_to(_to.origin) > 15.0
		node.global_transform = _to if far else node.global_transform.interpolate_with(_to, k)
		(node as Offroader).puppet_step(delta, _v)
		seat = (node as Offroader).seat_transform()
		seat.basis = seat.basis * Basis(Vector3.UP, PI)
	_r.global_position = seat.origin
	_r.rotation = Vector3.ZERO
	_r.model.rotation = seat.basis.orthonormalized().get_euler()
	_r.animator.update_locomotion(0.0, true, 0.0)
	return true


## They got down: it stays where it stands until they ride it again, or an
## eagle still in the air goes.
func drop() -> void:
	if kind == "":
		return
	if _pose:
		_pose.end()
	WheelHands.take(_r.model if is_instance_valid(_r) else null, null)
	if on():
		var still := not node is RideMount or (node as RideMount).phase == "ground"
		if still:
			if node is RideMount:
				var m := node as RideMount
				m.puppet_ridden = false
				m._net_to["speed"] = 0.0
			else:
				(node as Offroader).puppet_step(0.0, -1.0)
			parked[kind] = node
		else:
			node.queue_free()
	node = null
	kind = ""
	if is_instance_valid(_r) and _r.animator and _r.model:
		_r.animator.set_mode("ground")
		_r.model.rotation = Vector3.ZERO


## They left the game, and what they had goes with them.
func clear() -> void:
	drop()
	for k: String in parked:
		if is_instance_valid(parked[k]):
			(parked[k] as Node).queue_free()
	parked.clear()
