class_name AfterbellToll
extends Ability
## Ultimate. Ring the bell: a vast shockwave that devastates and stuns
## everything, and heals Wren. Charged by fighting (Player.toll).

const RADIUS := 10.0
const DAMAGE := 130.0
const STUN := 3.0
const HEAL := 0.4


func _init() -> void:
	ability_id = &"afterbell_toll"
	display_name = "Afterbell Toll"
	cooldown = 1.0
	energy_cost = 0.0


func can_use() -> bool:
	return super() and (Cheats.boundless or player.toll >= Player.TOLL_MAX)


func _activate() -> bool:
	if player.toll < Player.TOLL_MAX and not Cheats.boundless:
		return _fail("charging")
	player.toll = Player.TOLL_MAX if Cheats.boundless else 0.0
	player.toll_changed.emit(player.toll)
	var c := player.global_position
	for h: Dictionary in CombatResolver.radius_targets(c, RADIUS, enemies()):
		var dir := ((h.pos as Vector3) - c)
		dir.y = 0
		strike(h.id, DAMAGE, dir.normalized() * 12.0, 1.2, {"stun": STUN})
	player.stats.heal(player.stats.max_health * HEAL)
	var col := Arsenal.power_color("afterbell_toll")
	VFX.shockwave(fx_parent(), c, col, RADIUS, 0.8)
	VFX.shockwave(fx_parent(), c, Color.WHITE, RADIUS * 0.6, 0.5)
	VFX.flash(fx_parent(), c + Vector3.UP * 3.0, col, 16.0, 0.8)
	VFX.burst(fx_parent(), c + Vector3.UP * 1.5, col, 90, 9.0, 0.9)
	cast_anim(0.9)
	Sfx.play_at(&"toll", c + Vector3.UP)
	Events.haptic_requested.emit("heavy")
	Events.camera_shake_requested.emit(0.6)
	return true
