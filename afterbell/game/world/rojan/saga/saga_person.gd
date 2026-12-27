class_name SagaPerson
extends RojanPerson
## Someone of the story (RojanSaga): stands and talks like anyone on the map,
## and can also walk behind the player in their own footsteps, or keep a
## round and look about them.

const STEP := 1.4              ## metres between footsteps kept
const GAP := 2.4               ## how far behind the player they stop
const LOST := 70.0             ## further than this they are brought up, unseen
const SIGHT := 21.0            ## a watcher sees a standing player this far off,
const SIGHT_LOW := 9.0         ## and one who keeps low this far
const VIEW := deg_to_rad(52.0)
const PAUSE := 3.0

var follows: Node3D            ## whom, while they do
var behind := 0                ## their place in the line
var round_of: Array = []       ## a watcher's two ends
var trail := PackedVector3Array()
var _at_end := 0
var _wait := 0.0


func dress(id_: String, at: Vector3, yaw: float, looks: Array) -> SagaPerson:
	setup(id_, at, yaw, looks[0], looks[1])
	if looks[2] != "":
		model.head = looks[2]
	return self


func follow(who: Node3D, place := 0) -> void:
	follows = who
	behind = place
	trail = PackedVector3Array()
	if who == null:
		stand(global_position, model.rotation.y)
		animator.update_locomotion(0.0, true, 0.0)


func keep_round(a: Vector3, b: Vector3) -> void:
	round_of = [a, b]
	silent = true


func _process(delta: float) -> void:
	if follows and is_instance_valid(follows):
		_follow(delta)
	elif not round_of.is_empty():
		_go_round(delta)
	else:
		super(delta)


func _follow(delta: float) -> void:
	visible = true
	talk.enabled = false
	var lead := follows.global_position
	if trail.is_empty() or trail[-1].distance_to(lead) > STEP:
		trail.append(lead)
	var far := global_position.distance_to(lead)
	if far > LOST and trail.size() > 6:
		global_position = trail[-6]
		trail = trail.slice(trail.size() - 5)
	var gap := GAP + behind * 1.3
	if far < gap or trail.size() < 2:
		if trail.size() > 2:
			trail = trail.slice(trail.size() - 2)
		animator.update_locomotion(0.0, true, 0.0)
		return
	_step_to(trail[0], clampf(far * 0.42, 1.2, 4.2), delta)
	if Vector2(global_position.x - trail[0].x, global_position.z - trail[0].z).length() < 0.35:
		trail.remove_at(0)


func _step_to(to: Vector3, speed: float, delta: float) -> void:
	var d := to - global_position
	var flat := Vector3(d.x, 0.0, d.z)
	if flat.length() > 0.02:
		global_position += d * minf(1.0, speed * delta / flat.length())
		model.rotation.y = lerp_angle(model.rotation.y, atan2(d.x, d.z), minf(1.0, delta * 7.0))
	animator.update_locomotion(speed, true, 0.0)


func _go_round(delta: float) -> void:
	visible = true
	talk.enabled = false
	var to: Vector3 = round_of[_at_end]
	if Vector2(global_position.x - to.x, global_position.z - to.z).length() > 0.4:
		_step_to(to, WALK, delta)
		return
	animator.update_locomotion(0.0, true, 0.0)
	_wait += delta
	model.rotation.y += sin(_wait * 1.6) * delta * 0.7      # a look to each side
	if _wait > PAUSE:
		_wait = 0.0
		_at_end = 1 - _at_end


## Whether a watcher looking along `yaw` sees someone at `to`: near enough,
## in front of them. The wall between is the caller's to ask about.
static func would_see(from: Vector3, yaw: float, to: Vector3, low: bool) -> bool:
	var d := Vector2(to.x - from.x, to.z - from.z)
	if d.length() > (SIGHT_LOW if low else SIGHT):
		return false
	return d.length() < 1.6 or absf(angle_difference(yaw, atan2(d.x, d.y))) < VIEW
