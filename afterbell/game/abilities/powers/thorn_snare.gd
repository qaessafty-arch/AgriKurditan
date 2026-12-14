class_name ThornSnare
extends Ability
## Roots burst under the nearest enemy: holds everything around it and
## makes it bleed.

const RANGE := 11.0
const RADIUS := 3.5
const DAMAGE := 18.0


func _init() -> void:
	ability_id = &"thorn_snare"
	display_name = "Thorn Snare"
	cooldown = 9.0
	energy_cost = 30.0


func _activate() -> bool:
	var best: Node3D = player.combat.lock_target
	if best == null or not is_instance_valid(best):
		var bd := RANGE
		for c: Dictionary in enemies():
			var d := (c.pos as Vector3).distance_to(player.global_position)
			if d < bd:
				bd = d
				best = c.id
	if best == null:
		return _fail("no_target")
	var center := best.global_position
	var col := Arsenal.power_color("thorn_snare")
	for h: Dictionary in CombatResolver.radius_targets(center, RADIUS, enemies()):
		strike(h.id, DAMAGE, Vector3.ZERO, 0.2, {"root": 3.0, "bleed": 4.0})
	for i in 7:
		var a := TAU * i / 7.0
		VFX.streak(fx_parent(), center + Vector3(cos(a), -0.9, sin(a)) * 1.6, center + Vector3(cos(a) * 0.4, 0.6, sin(a) * 0.4), Color(0.45, 0.75, 0.25), 0.6)
	VFX.shockwave(fx_parent(), center, col, RADIUS, 0.5)
	VFX.burst(fx_parent(), center + Vector3.UP * 0.3, Color(0.5, 0.8, 0.3), 30, 4.0, 0.5)
	cast_anim()
	Sfx.play_at(&"root", center)
	return true
