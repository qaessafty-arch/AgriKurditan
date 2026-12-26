class_name RojanPerson
extends Node3D
## Someone on the Rojan map to talk to: a standing body with the contextual
## action button. What they say is the mission's business (RojanMission);
## this only stands, turns to whoever talks and can be walked round, not
## through. Not a combatant: nobody can shoot or be shot by them.

signal talked(id: String)

const NEAR := 150.0
const TURN := 5.0
const WALK := 1.25

var id := ""
var talk: Interactable
var model: CharacterModel
var animator: PlayerAnimator
var _home_yaw := 0.0
var _look: Node3D            ## who they are talking to
var silent := false          ## has no word for this player
var _path: Array = []        ## still to walk to
var _yaw := INF              ## how to face there, INF: as at home
var _clip := &"Idle"         ## and what to do
var _home := Vector3.INF
var _check := 0.0
var _down := 0.0             ## seconds left of keeping low


func setup(p_id: String, at: Vector3, yaw: float, outfit: String, look: String) -> RojanPerson:
	id = p_id
	name = p_id.capitalize()
	position = at
	_home_yaw = yaw
	model = CharacterModel.new()
	model.outfit = outfit
	model.outfit_variant = look
	model.head = FieldClothes.others_head(outfit, int(look)) if FieldClothes.is_field(outfit) else ""
	return self


func _ready() -> void:
	add_child(model)
	model.rotation.y = _home_yaw
	animator = PlayerAnimator.new()
	add_child(animator)
	animator.setup(model)
	animator.set_idle(&"Idle")
	add_to_group(&"rojan_ears")
	RojanHouse.light_people(model)
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = 0.3
	shape.height = 1.75
	cs.shape = shape
	cs.position.y = 0.875
	body.add_child(cs)
	add_child(body)
	talk = Interactable.create("Talk", 1.4)
	talk.interact_priority = 1
	talk.interacted.connect(func(_p: Node) -> void: talked.emit(id))
	add_child(talk)


## Shots close by: gets low until it is quiet.
func heard_shot(_shooter: Node3D, at: Vector3, _reach: float) -> void:
	if visible and at.distance_to(global_position) < 90.0:
		_down = 7.0
		animator.set_mode("crouch")


## Walks through `path` (world points), then faces `yaw` and holds `clip`.
## Not to be talked to meanwhile.
func go(path: Array, yaw: float, clip: StringName) -> void:
	if _home == Vector3.INF:
		_home = global_position
	talk.enabled = false
	_look = null
	animator.ease_idle(&"Idle")
	_path = path.duplicate()
	_yaw = yaw
	_clip = clip


## Back to where they stand.
func go_home() -> void:
	if _home != Vector3.INF:
		go([_home], INF, &"Idle")


## Stands at `at` from now on, facing `yaw`.
func stand(at: Vector3, yaw: float) -> void:
	position = at
	_home = at
	_home_yaw = yaw


## Whether whoever plays here might see them.
func near_view() -> bool:
	return is_inside_tree() and visible


func arrived() -> bool:
	return _path.is_empty()


## One step along the path; the speed.
func _walk(delta: float) -> float:
	var to: Vector3 = _path[0] - global_position
	var flat := Vector3(to.x, 0.0, to.z)
	if flat.length() > 0.05:
		var by := minf(1.0, WALK * delta / flat.length())
		global_position += to * by
		# onto a bench: turning round already
		var last := _path.size() == 1 and _yaw != INF
		var want := _yaw if last else atan2(to.x, to.z)
		model.rotation.y = lerp_angle(model.rotation.y, want, minf(1.0, delta * 7.0))
		return WALK
	global_position = _path.pop_front()
	if _path.is_empty():
		animator.ease_idle(_clip)
		talk.enabled = _yaw == INF
	return 0.0


## Faces and gestures at `who` until told null.
func attend(who: Node3D) -> void:
	_look = who
	animator.set_idle(&"Idle_Talking" if who else &"Idle")


func _process(delta: float) -> void:
	_check -= delta
	if _check <= 0.0:
		_check = 0.5
		var cam := get_viewport().get_camera_3d()
		visible = cam != null and cam.global_position.distance_to(global_position) < NEAR
	talk.enabled = _path.is_empty() and _yaw == INF and not silent
	if not visible:
		return
	if _down > 0.0:
		_down -= delta
		if _down <= 0.0:
			animator.set_mode("ground")
	if not _path.is_empty():
		animator.update_locomotion(_walk(delta), true, 0.0)
		return
	var want := _home_yaw if _yaw == INF else _yaw
	if _look and is_instance_valid(_look):
		var to := _look.global_position - global_position
		want = atan2(to.x, to.z)
	model.rotation.y = lerp_angle(model.rotation.y, want, clampf(delta * TURN, 0.0, 1.0))
	animator.update_locomotion(0.0, true, 0.0)
