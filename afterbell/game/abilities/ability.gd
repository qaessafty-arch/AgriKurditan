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


## Energy this use costs, after mastery (Phase 6).
func cost() -> float:
	return energy_cost * _mastery()


func _mastery() -> float:
	return Mastery.factor(Campaign.world.flags, String(ability_id))


func can_use() -> bool:
	return unlocked and cooldown_left <= 0.0 and player != null and player.stats.can_spend_energy(cost()) and player.input_enabled


func try_activate() -> bool:
	if not unlocked:
		return _fail("locked")
	if player and player.traversal.busy():
		return _fail("busy")
	if cooldown_left > 0.0:
		return _fail("cooldown")
	var c := cost()
	if not player.stats.can_spend_energy(c):
		return _fail("energy")
	if not _activate():
		return false
	player.stats.spend_energy(c)
	cooldown_left = 0.0 if Cheats.no_cooldown else cooldown * _mastery() * (1.0 - clampf(Campaign.stat("cooldown"), 0.0, 0.5)) * float(ArtStyle.rule("cooldown"))
	var up := Mastery.record(Campaign.world.flags, String(ability_id))
	if up > 0:
		var nm := display_name if display_name != "" else str(Arsenal.power(String(ability_id)).get("name", ability_id))
		Events.toast_requested.emit("%s mastery %s" % [nm, Mastery.NUMERALS[up]])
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


## Skill-tree multiplier for power damage (Resonance).
static func power_mult() -> float:
	return 1.0 + Campaign.stat("power_damage")


## Living enemies as combat candidates (see PlayerCombat.candidates_for).
func enemies() -> Array:
	return PlayerCombat.candidates_for(get_tree(), player.team if player else &"player")


func fx_parent() -> Node:
	var s := get_tree().current_scene
	return s if s else player.get_parent()


## Deals a power hit and reports it like a blade hit (Toll gauge, numbers).
func strike(target: Node3D, damage: float, knockback := Vector3.ZERO, stagger := 0.5, status := {}) -> bool:
	var hit := Hit.make(damage * power_mult(), Hit.Kind.PULSE, player, knockback, stagger)
	hit.point = target.global_position + Vector3.UP
	hit.status = status
	if target.call(&"take_hit", hit):
		player.combat.landed_hit.emit(target, hit)
		return true
	return false


func cast_anim(speed := 1.4) -> void:
	player.combat.cancel_attack()
	player.lock_movement(0.3)
	player.animator.play_action(&"Spell_Simple_Shoot", speed)
