class_name CrescentWave
extends Ability
## A crescent of light flung along the ground; pierces everything in line.

const DAMAGE := 30.0
const SPEED := 16.0


func _init() -> void:
	ability_id = &"crescent"
	display_name = "Crescent Wave"
	cooldown = 3.5
	energy_cost = 25.0


func _activate() -> bool:
	var dir := player.facing
	if player.combat.lock_target and is_instance_valid(player.combat.lock_target):
		dir = (player.combat.lock_target.global_position - player.global_position)
		dir.y = 0
		dir = dir.normalized()
		player.facing = dir
	var col := Arsenal.power_color("crescent")
	var p := Projectile.fire(fx_parent(), player.global_position + Vector3.UP * 0.9 + dir * 0.8, dir * SPEED, &"player", DAMAGE * power_mult(), col, player, 0.55)
	p.pierce = true
	p.life = 1.1
	VFX.slash(fx_parent(), player.global_position + Vector3.UP * 0.9, dir, col, 2.2, 120.0, 0.0, false, 0.3, 0.8)
	cast_anim(1.6)
	Sfx.play_at(&"crescent", player.global_position + Vector3.UP)
	return true
