class_name Interactable
extends Area3D
## Something the player can use with the contextual action button.
## `prompt` is shown on the button; `interacted` fires on use.

signal interacted(player: Player)

@export var prompt := "Use"
@export var enabled := true
@export var interact_priority := 0


func _init() -> void:
	collision_layer = 8
	collision_mask = 0
	monitoring = false
	monitorable = true


static func create(p_prompt: String, radius: float, height := 2.0) -> Interactable:
	var it := Interactable.new()
	it.prompt = p_prompt
	var cs := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = radius
	shape.height = height
	cs.shape = shape
	cs.position.y = height * 0.5
	it.add_child(cs)
	return it


func use(player: Player) -> void:
	if enabled:
		interacted.emit(player)
