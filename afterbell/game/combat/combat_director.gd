class_name CombatDirector
extends Node
## Limits how many enemies attack at once (attack tokens), so fights read
## clearly on a small screen and stay fair with touch controls. Enemies ask
## for a token before winding up and return it when the attack ends.

const GROUP := &"combat_director"

@export var max_attackers := 2
var _holders: Array[Node] = []


func _ready() -> void:
	add_to_group(GROUP)
	max_attackers = int(Difficulty.value("tokens"))


static func find(tree: SceneTree) -> CombatDirector:
	return tree.get_first_node_in_group(GROUP) as CombatDirector


func request_token(who: Node) -> bool:
	_holders = _holders.filter(func(n: Node) -> bool: return is_instance_valid(n))
	if who in _holders:
		return true
	if _holders.size() >= max_attackers:
		return false
	_holders.append(who)
	return true


func release_token(who: Node) -> void:
	_holders.erase(who)


func attackers() -> int:
	_holders = _holders.filter(func(n: Node) -> bool: return is_instance_valid(n))
	return _holders.size()
