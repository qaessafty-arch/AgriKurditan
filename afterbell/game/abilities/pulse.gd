class_name Pulse
extends Ability
## Veil Pulse: a shockwave around the player that damages, knocks back and
## staggers every enemy nearby. The answer to being surrounded; costs a lot
## of energy, so it competes with Blink for the same resource.

signal pulsed(center: Vector3, hit_count: int)

const RADIUS := 3.6
const DAMAGE := 26.0
const KNOCKBACK := 10.0
const STAGGER := 1.1
const ENERGY_COST := 35.0


func _init() -> void:
	ability_id = &"pulse"
	display_name = "Veil Pulse"
	cooldown = 6.0
	energy_cost = ENERGY_COST


func can_use() -> bool:
	return super() and player.is_on_floor()


func _activate() -> bool:
	if not player.is_on_floor():
		return _fail("air")
	var center := player.global_position
	var count := 0
	for h: Dictionary in CombatResolver.radius_targets(center, RADIUS, PlayerCombat.candidates_for(get_tree(), player.team)):
		var target := h.id as Node3D
		var to := target.global_position - center
		to.y = 0.0
		var dir := to.normalized() if to.length() > 0.05 else -player.facing
		var hit := Hit.make(DAMAGE * power_mult(), Hit.Kind.PULSE, player, dir * KNOCKBACK, STAGGER)
		hit.point = target.global_position + Vector3.UP * 1.0
		if target.call(&"take_hit", hit):
			count += 1
			player.combat.landed_hit.emit(target, hit)
	Reactions.blast(center, RADIUS + 1.0, 6.0)
	player.combat.cancel_attack()
	player.lock_movement(0.35)
	player.animator.play_action(&"Spell_Simple_Shoot", 1.4)
	Events.haptic_requested.emit("heavy")
	pulsed.emit(center, count)
	return true
