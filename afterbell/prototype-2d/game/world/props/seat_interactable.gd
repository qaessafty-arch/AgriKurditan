class_name SeatInteractable
extends Interactable
## A place to sit with one or more seat points. A seat is taken while a
## character is sitting on it, so two characters never share one.

var seats: Array[Vector2] = []    # local positions
var facing: Vector2 = Vector2.DOWN
var _occupants: Dictionary = {}    # seat index -> Node


func can_interact(actor: Node) -> bool:
	return enabled and (_seat_of(actor) >= 0 or free_seat_near(actor) >= 0)


func get_prompt_key() -> String:
	return prompt_key


func free_seat_near(actor: Node) -> int:
	var best := -1
	var best_d := INF
	for i in seats.size():
		if _occupants.has(i) and is_instance_valid(_occupants[i]):
			continue
		var d := (to_global(seats[i]) - (actor as Node2D).global_position).length()
		if d < best_d:
			best_d = d
			best = i
	return best


func interact(actor: Node) -> void:
	if _seat_of(actor) >= 0:
		return  # the actor stands up through its own controls
	var i := free_seat_near(actor)
	if i < 0 or not actor.has_method("sit_at"):
		return
	_occupants[i] = actor
	actor.sit_at(self, to_global(seats[i]), facing)
	super.interact(actor)


func release(actor: Node) -> void:
	var i := _seat_of(actor)
	if i >= 0:
		_occupants.erase(i)


func _seat_of(actor: Node) -> int:
	for i: int in _occupants:
		if _occupants[i] == actor:
			return i
	return -1
