class_name Gate
extends Prop
## A two-leaf gate that opens and closes. Closed, its footprint blocks the
## way; open, only the posts do. It refuses to close on anyone standing in
## the opening.

signal toggled(is_open: bool)

var is_open := false
var interactable: GateInteractable
var _leaf_shape: CollisionShape2D
var _opening: Rect2


static func create_gate(start_open: bool = false) -> Gate:
	var g := Gate.new()
	g.prop_type = "gate"
	g.name = "Gate"
	g._build("gate_closed")
	g._setup(start_open)
	return g


func _build(art: String) -> void:
	sprite = Sprite2D.new()
	sprite.name = "Sprite"
	sprite.centered = false
	set_art(art)
	add_child(sprite)
	var data: Dictionary = Assets.props_data["gate"]
	body = StaticBody2D.new()
	body.name = "Body"
	add_child(body)
	for extra: Dictionary in data.get("posts", []):
		Prop.add_shape(body, extra)
	_leaf_shape = Prop.add_shape(body, data["footprint"])
	_opening = Prop.rect_from(data["footprint"]["rect"]).grow_individual(0, 20, 0, 20)


func _setup(start_open: bool) -> void:
	var data: Dictionary = Assets.props_data["gate"]["interaction"]
	interactable = GateInteractable.new()
	interactable.name = "Interactable"
	interactable.gate = self
	interactable.prompt_key = data["prompt"]
	interactable.close_key = data["prompt_close"]
	interactable.icon = data["icon"]
	interactable.set_reach_rect(Prop.rect_from(data["reach"]))
	add_child(interactable)
	set_open(start_open)


## Returns false if the gate could not change state (someone in the way).
func set_open(value: bool) -> bool:
	if not value and _is_obstructed():
		return false
	is_open = value
	set_art("gate_open" if is_open else "gate_closed")
	_leaf_shape.set_deferred("disabled", is_open)
	toggled.emit(is_open)
	return true


func toggle() -> bool:
	return set_open(not is_open)


func _is_obstructed() -> bool:
	if not is_inside_tree():
		return false
	var space := get_world_2d().direct_space_state
	var q := PhysicsShapeQueryParameters2D.new()
	var shape := RectangleShape2D.new()
	shape.size = _opening.size
	q.shape = shape
	q.transform = Transform2D(0.0, global_position + _opening.position + _opening.size / 2.0)
	q.collision_mask = (1 << 1) | (1 << 2)  # player, npc
	return not space.intersect_shape(q, 1).is_empty()


class GateInteractable:
	extends Interactable
	var gate: Gate
	var close_key: String = "PROMPT_CLOSE"

	func get_prompt_key() -> String:
		return close_key if gate.is_open else prompt_key

	func interact(actor: Node) -> void:
		if gate.toggle():
			Events.haptic_requested.emit("medium")
		else:
			Events.message_requested.emit("", tr("MSG_GATE_BLOCKED"))
		super.interact(actor)
