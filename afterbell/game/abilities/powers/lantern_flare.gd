class_name LanternFlare
extends Ability
## A blinding burst of lamplight: stuns everything nearby.

const RADIUS := 6.5
const STUN := 2.5
const DAMAGE := 12.0


func _init() -> void:
	ability_id = &"lantern_flare"
	display_name = "Lantern Flare"
	cooldown = 10.0
	energy_cost = 30.0


func _activate() -> bool:
	var c := player.global_position
	for h: Dictionary in CombatResolver.radius_targets(c, RADIUS, enemies()):
		strike(h.id, DAMAGE, Vector3.ZERO, 0.3, {"stun": STUN})
	var col := Arsenal.power_color("lantern_flare")
	VFX.flash(fx_parent(), c + Vector3.UP * 2.0, col, 14.0, 0.6)
	VFX.shockwave(fx_parent(), c, col, RADIUS, 0.45)
	VFX.burst(fx_parent(), c + Vector3.UP * 1.5, col, 50, 7.0, 0.6)
	cast_anim(1.2)
	Sfx.play_at(&"flare", c + Vector3.UP)
	return true
