class_name MirrorDouble
extends Ability
## Leaves a mirror image that every enemy attacks; it shatters after 6 s
## (or when broken), cutting everything near it.

const LIFE := 6.0
const HEALTH := 80.0
const SHATTER_RADIUS := 3.2
const SHATTER_DAMAGE := 34.0


func _init() -> void:
	ability_id = &"mirror_double"
	display_name = "Mirror Double"
	cooldown = 18.0
	energy_cost = 35.0


func _activate() -> bool:
	var d := Decoy.new()
	d.ability = self
	fx_parent().add_child(d)
	d.global_position = player.global_position
	d.rotation.y = atan2(player.facing.x, player.facing.z)
	# step aside so the double stands where Wren was
	player.teleport_to(player.global_position - player.facing * 1.6)
	Sfx.play_at(&"mirror", d.global_position + Vector3.UP)
	return true


func shatter(at: Vector3) -> void:
	for h: Dictionary in CombatResolver.radius_targets(at, SHATTER_RADIUS, enemies()):
		strike(h.id, SHATTER_DAMAGE, ((h.pos as Vector3) - at).normalized() * 6.0, 0.8, {"bleed": 3.0})
	VFX.burst(fx_parent(), at + Vector3.UP, Color(0.85, 0.92, 1.0), 60, 7.0, 0.6)
	VFX.shockwave(fx_parent(), at, Color(0.9, 0.95, 1.0), SHATTER_RADIUS, 0.4)
	Sfx.play_at(&"glass_shatter", at + Vector3.UP)


class Decoy extends Node3D:
	var ability: MirrorDouble
	var team: StringName = &"player"
	var health := HEALTH
	var _t := LIFE
	var _model: CharacterModel

	func _ready() -> void:
		add_to_group(&"decoy")
		add_to_group(PlayerCombat.COMBATANT_GROUP)
		_model = CharacterModel.new()
		_model.outfit = ability.player.model.outfit   # the double is the hero's own shape
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.8, 0.88, 1.0, 0.55)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.metallic = 1.0
		m.roughness = 0.05
		m.emission_enabled = true
		m.emission = Color(0.5, 0.6, 0.8)
		m.emission_energy_multiplier = 0.6
		_model.override_material = m
		add_child(_model)
		var anim := PlayerAnimator.new()
		add_child(anim)
		anim.setup(_model)
		anim.play_action(&"Sword_Idle" if Campaign.weapon != "" else &"Idle", 1.0)

	func is_alive() -> bool:
		return health > 0.0

	func combat_candidate() -> Dictionary:
		return {"pos": global_position, "radius": 0.35}

	func take_hit(hit: Hit) -> bool:
		if health <= 0.0:
			return false
		health -= hit.amount
		VFX.burst(get_parent(), hit.point, Color(0.85, 0.92, 1.0), 10, 3.0, 0.3)
		if health <= 0.0:
			_end()
		return true

	func _physics_process(delta: float) -> void:
		_t -= delta
		if _t <= 0.0 and health > 0.0:
			health = 0.0
			_end()

	func _end() -> void:
		if is_instance_valid(ability):
			ability.shatter(global_position)
		queue_free()
