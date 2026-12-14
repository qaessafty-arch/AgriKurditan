class_name Interactable
extends Area2D
## Something the player can act on. The player's InteractionDetector finds
## overlapping Interactables and the HUD's contextual button shows the
## prompt of the best one (OPEN, READ, SIT, TALK ...).
##
## Subclasses override get_prompt_key(), can_interact() and interact().

signal interacted(actor: Node)

const LAYER := 1 << 3  # physics layer 4 "interactable"

@export var prompt_key: String = "PROMPT_USE"
@export var icon: String = "hand"
## Higher wins when several interactables are in reach.
@export var interact_priority: int = 0
@export var enabled: bool = true


func _init() -> void:
	collision_layer = LAYER
	collision_mask = 0
	monitoring = false
	monitorable = true


func get_prompt_key() -> String:
	return prompt_key


func get_prompt() -> Dictionary:
	return {"text": tr(get_prompt_key()), "icon": icon, "id": str(get_instance_id())}


func can_interact(_actor: Node) -> bool:
	return enabled


func interact(actor: Node) -> void:
	interacted.emit(actor)


## Sets a rectangular reach area relative to this node.
func set_reach_rect(rect: Rect2) -> void:
	var shape := RectangleShape2D.new()
	shape.size = rect.size
	var cs := CollisionShape2D.new()
	cs.shape = shape
	cs.position = rect.position + rect.size / 2.0
	add_child(cs)
