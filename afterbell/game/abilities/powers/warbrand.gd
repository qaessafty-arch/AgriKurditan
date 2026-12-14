class_name Warbrand
extends Ability
## Sets the blade alight: +50% blade damage and burning cuts for 8 s.

const DURATION := 8.0
var _left := 0.0


func _init() -> void:
	ability_id = &"warbrand"
	display_name = "Warbrand"
	cooldown = 16.0
	energy_cost = 25.0


func _activate() -> bool:
	if Campaign.weapon == "":
		return _fail("no_blade")
	player.combat.brand_time = DURATION
	_left = DURATION
	if player.sword:
		player.sword.set_burning(true)
		player.sword.pulse_glow(10.0)
	VFX.burst(fx_parent(), player.global_position + Vector3.UP * 1.2, Color(1.0, 0.45, 0.2), 30, 3.0, 0.5)
	Sfx.play_at(&"ward", player.global_position + Vector3.UP, 0.0, 0.8)
	return true


func _physics_process(delta: float) -> void:
	super(delta)
	if _left > 0.0:
		_left -= delta
		if _left <= 0.0 and player.sword:
			player.sword.set_burning(false)
