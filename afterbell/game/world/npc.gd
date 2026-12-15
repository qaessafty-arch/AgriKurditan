class_name NPC
extends Node3D
## A villager: walks between the spots of a daily schedule and can be
## talked to. Dialogue comes from the region scene (it knows the quests);
## this node only moves, animates and raises `talked`.

signal talked(npc: NPC)

const WALK_SPEED := 1.6
const ARRIVE := 0.4

var id := ""
var display_name := ""
var title := ""
var schedule: Array = []
## Ground height at an X/Z position (set by the region).
var ground: Callable
var model: CharacterModel
var animator: PlayerAnimator
var talk: Interactable
var busy := false               # held still while talking
var _target := Vector3.ZERO
var _facing := Vector3.BACK
var _marker: Label3D


## The spot an NPC heads for at `hour`: the entry with the latest start at
## or before it, wrapping past midnight to the last entry of the day.
static func schedule_spot(p_schedule: Array, hour: float) -> Vector2:
	if p_schedule.is_empty():
		return Vector2.ZERO
	var best: Array = p_schedule[p_schedule.size() - 1]
	for e: Array in p_schedule:
		if float(e[0]) <= hour:
			best = e
	return best[1]


static func create(p_id: String, def: Dictionary, p_ground: Callable) -> NPC:
	var n := NPC.new()
	n.id = p_id
	n.name = "NPC_" + p_id
	n.display_name = def.name
	n.title = def.title
	n.schedule = def.schedule
	n.ground = p_ground
	var look: Array = def.look
	n.model = CharacterModel.new()
	n.model.outfit = "ranger"
	n.model.outfit_variant = look[0]
	n.model.hair = look[1]
	n.model.hair_color = Color(look[2])
	n.add_child(n.model)
	return n


func _ready() -> void:
	animator = PlayerAnimator.new()
	animator.name = "Animator"
	add_child(animator)
	animator.setup(model)
	talk = Interactable.create("Talk", 1.8)
	talk.interact_priority = 2
	add_child(talk)
	talk.interacted.connect(func(_p: Player) -> void: talked.emit(self))
	_marker = Label3D.new()
	_marker.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_marker.font_size = 96
	_marker.pixel_size = 0.008
	_marker.outline_size = 18
	_marker.modulate = Color(1.0, 0.82, 0.3)
	_marker.position.y = 2.35
	_marker.no_depth_test = true
	_marker.visible = false
	add_child(_marker)


## Places the NPC where the schedule says, without walking (region load).
func settle(hour: float) -> void:
	var s := schedule_spot(schedule, hour)
	global_position = _ground_point(s)
	_target = global_position


func set_hour(hour: float) -> void:
	_target = _ground_point(schedule_spot(schedule, hour))


## "!" for a quest to give, "?" for one to hand in, "" for none.
func set_marker(text: String) -> void:
	_marker.text = text
	_marker.visible = text != ""


func face(pos: Vector3) -> void:
	var d := pos - global_position
	d.y = 0.0
	if d.length() > 0.05:
		_facing = d.normalized()
		rotation.y = atan2(_facing.x, _facing.z)


func is_walking() -> bool:
	return not busy and Vector2(_target.x - global_position.x, _target.z - global_position.z).length() > ARRIVE


func _ground_point(p: Vector2) -> Vector3:
	var y: float = ground.call(p.x, p.y) if ground.is_valid() else 0.0
	return Vector3(p.x, y, p.y)


func _physics_process(delta: float) -> void:
	var speed := 0.0
	if is_walking():
		var d := _target - global_position
		d.y = 0.0
		var step := minf(WALK_SPEED * delta, d.length())
		var p := global_position + d.normalized() * step
		global_position = _ground_point(Vector2(p.x, p.z))
		_facing = _facing.slerp(d.normalized(), minf(1.0, delta * 6.0)).normalized()
		rotation.y = atan2(_facing.x, _facing.z)
		speed = WALK_SPEED
	if animator:
		animator.update_locomotion(speed, true, 0.0)
