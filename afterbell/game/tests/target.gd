class_name TestTarget
extends CharacterBody3D
## Somebody to strike in tests: stands where put, takes hits, dies at none.

var team: StringName = &"enemy"
var health := 100.0
var status := {}
var hits: Array[Hit] = []


static func at(parent: Node, pos: Vector3, p_health := 100.0) -> TestTarget:
	var t := TestTarget.new()
	t.collision_layer = 0
	t.health = p_health
	parent.add_child(t)
	t.global_position = pos
	return t


func _ready() -> void:
	add_to_group(PlayerCombat.COMBATANT_GROUP)


func is_alive() -> bool:
	return health > 0.0


func combat_candidate() -> Dictionary:
	return {"pos": global_position, "radius": 0.36}


func take_hit(hit: Hit) -> bool:
	if not is_alive():
		return false
	hits.append(hit)
	health -= hit.amount
	return true
