class_name Ability
extends Node
## Base for supernatural powers: cooldown, energy cost, unlock state and
## HUD reporting. Subclasses implement _activate() and return true when the
## power actually fired (failed attempts cost nothing).

signal activated
signal failed(reason: String)

@export var ability_id: StringName = &""
@export var display_name := ""
@export var cooldown := 1.0
@export var energy_cost := 10.0
@export var unlocked := true

var player: Player
var cooldown_left := 0.0


func _ready() -> void:
	player = get_parent() as Player


func can_use() -> bool:
	return unlocked and cooldown_left <= 0.0 and player != null and player.stats.can_spend_energy(energy_cost) and player.input_enabled


func try_activate() -> bool:
	if not unlocked:
		return _fail("locked")
	if cooldown_left > 0.0:
		return _fail("cooldown")
	if not player.stats.can_spend_energy(energy_cost):
		return _fail("energy")
	if not _activate():
		return false
	player.stats.spend_energy(energy_cost)
	cooldown_left = cooldown
	activated.emit()
	_report()
	return true


func _fail(reason: String) -> bool:
	failed.emit(reason)
	Events.ability_failed.emit(ability_id, reason)
	return false


func _activate() -> bool:
	return false


func _physics_process(delta: float) -> void:
	if cooldown_left > 0.0:
		cooldown_left = maxf(0.0, cooldown_left - delta)
		_report()


func _report() -> void:
	Events.ability_state_changed.emit(ability_id, cooldown_left, cooldown, can_use() or cooldown_left > 0.0)
