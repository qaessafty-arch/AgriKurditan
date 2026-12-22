class_name RojanPerson
extends Node3D
## Someone on the Rojan map to talk to: a standing body with the contextual
## action button. What they say is the mission's business (RojanMission);
## this only stands, turns to whoever talks and can be walked round, not
## through. Not a combatant: nobody can shoot or be shot by them.

signal talked(id: String)

const NEAR := 150.0
const TURN := 5.0

var id := ""
var talk: Interactable
var model: CharacterModel
var animator: PlayerAnimator
var _home_yaw := 0.0
var _look: Node3D            ## who they are talking to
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
	if not visible:
		return
	if _down > 0.0:
		_down -= delta
		if _down <= 0.0:
			animator.set_mode("ground")
	var want := _home_yaw
	if _look and is_instance_valid(_look):
		var to := _look.global_position - global_position
		want = atan2(to.x, to.z)
	model.rotation.y = lerp_angle(model.rotation.y, want, clampf(delta * TURN, 0.0, 1.0))
	animator.update_locomotion(0.0, true, 0.0)
