class_name Tutorial
extends Node
## First-day onboarding: read the notice board, find the gym, sit on a bench.
## Each step is completed by a real action in the world, which doubles as a
## check that interaction, movement and sitting work end to end. The full
## data-driven mission system replaces this in Stage 4.

const STEPS := ["OBJ_READ_NOTICE", "OBJ_FIND_GYM", "OBJ_SIT_BENCH"]

var world: Node
var gym_trigger: Area2D


func setup(builder: WorldBuilder, player: Player) -> void:
	for it in builder.interactables:
		if it is ReadInteractable and (it as ReadInteractable).body_key == "NOTICE_BODY":
			it.interacted.connect(func(_a): _complete("OBJ_READ_NOTICE"))
		elif it is SeatInteractable:
			it.interacted.connect(func(_a): _complete("OBJ_SIT_BENCH"))
	for b in builder.buildings:
		if b.building_id == "gym" and b.doors.has("gym_entrance"):
			gym_trigger = Area2D.new()
			gym_trigger.name = "GymTrigger"
			gym_trigger.collision_layer = 0
			gym_trigger.collision_mask = player.collision_layer
			var shape := CircleShape2D.new()
			shape.radius = 90.0
			var cs := CollisionShape2D.new()
			cs.shape = shape
			gym_trigger.add_child(cs)
			gym_trigger.position = b.position + b.doors["gym_entrance"]
			gym_trigger.body_entered.connect(func(body: Node2D):
				if body == player:
					_complete("OBJ_FIND_GYM"))
			b.get_parent().add_child.call_deferred(gym_trigger)


func _complete(step: String) -> void:
	if GameState.objective_key != step:
		return
	GameState.set_flag("tutorial_" + step.to_lower())
	var i := STEPS.find(step)
	if step == "OBJ_FIND_GYM":
		Events.message_requested.emit("", tr("MSG_GYM_LOCKED"))
	if i + 1 < STEPS.size():
		GameState.objective_key = STEPS[i + 1]
	else:
		GameState.objective_key = ""
		GameState.set_flag("tutorial_done")
		Events.message_requested.emit(tr("MSG_TUTORIAL_DONE_TITLE"), tr("MSG_TUTORIAL_DONE"))
