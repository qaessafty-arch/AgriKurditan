class_name InteractionDetector
extends Area2D
## Finds the best Interactable in reach of its owner and publishes its prompt.
##
## Selection: highest priority first, then the one closest to a point just in
## front of the owner, so facing something matters when two are equally near.

signal current_changed(current: Interactable)

var current: Interactable = null
var facing: Vector2 = Vector2.DOWN
var _last_prompt: Dictionary = {}


func _init() -> void:
	collision_layer = 0
	collision_mask = Interactable.LAYER
	monitoring = true
	monitorable = false


func setup(radius: float) -> void:
	var shape := CircleShape2D.new()
	shape.radius = radius
	var cs := CollisionShape2D.new()
	cs.shape = shape
	add_child(cs)


func _physics_process(_delta: float) -> void:
	refresh()


func refresh() -> void:
	var actor := get_parent()
	var best: Interactable = null
	var best_score := INF
	var probe := global_position + facing.normalized() * 24.0
	for area in get_overlapping_areas():
		var it := area as Interactable
		if it == null or not it.can_interact(actor):
			continue
		var score := probe.distance_to(it.global_position) - it.interact_priority * 10000.0
		if score < best_score:
			best_score = score
			best = it
	_set_current(best)
	# prompts can change without the target changing (OPEN -> CLOSE)
	var prompt := {} if current == null else current.get_prompt()
	if prompt != _last_prompt:
		_last_prompt = prompt
		Events.interaction_prompt_changed.emit(prompt)


func _set_current(it: Interactable) -> void:
	if it == current:
		return
	current = it
	current_changed.emit(current)


func clear() -> void:
	_set_current(null)
	if not _last_prompt.is_empty():
		_last_prompt = {}
		Events.interaction_prompt_changed.emit({})
