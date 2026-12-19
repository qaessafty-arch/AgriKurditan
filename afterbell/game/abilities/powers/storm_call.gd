class_name StormCall
extends Ability
## Lightning on up to five enemies around Wren.

const RANGE := 10.0
const TARGETS := 5
const DAMAGE := 42.0


func _init() -> void:
	ability_id = &"storm_call"
	display_name = "Storm Call"
	cooldown = 12.0
	energy_cost = 45.0


func _activate() -> bool:
	var list := CombatResolver.radius_targets(player.global_position, RANGE, enemies())
	if list.is_empty():
		return _fail("no_target")
	list.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return (a.pos as Vector3).distance_to(player.global_position) < (b.pos as Vector3).distance_to(player.global_position))
	var col := Arsenal.power_color("storm_call")
	var delay := 0.0
	for i in mini(TARGETS, list.size()):
		var target: Node3D = list[i].id
		get_tree().create_timer(delay, false).timeout.connect(func() -> void:
			if is_instance_valid(target) and target.call(&"is_alive"):
				VFX.lightning(fx_parent(), target.global_position, col)
				Elements.ignite_at(target.global_position, 3.0)   # dry grass catches
				Sfx.play_at(&"lightning", target.global_position + Vector3.UP, 0.0, randf_range(0.9, 1.1))
				strike(target, DAMAGE, Vector3.ZERO, 0.6, {"stun": 0.6}))
		delay += 0.09
	cast_anim(1.3)
	return true
