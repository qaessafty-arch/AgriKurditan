class_name InkStillness
extends Ability
## Spills ink across time: enemies and their bolts crawl at a quarter speed.

const DURATION := 5.0
const SCALE := 0.25
var _left := 0.0


func _init() -> void:
	ability_id = &"ink_stillness"
	display_name = "Ink Stillness"
	cooldown = 20.0
	energy_cost = 40.0


func _activate() -> bool:
	_left = DURATION
	Enemy.time_scale = SCALE
	var col := Arsenal.power_color("ink_stillness")
	VFX.shockwave(fx_parent(), player.global_position, col, 14.0, 0.9)
	VFX.burst(fx_parent(), player.global_position + Vector3.UP, Color(0.1, 0.02, 0.02), 40, 6.0, 0.8)
	cast_anim(1.0)
	Sfx.play_at(&"stillness", player.global_position + Vector3.UP)
	Events.stillness_changed.emit(true)
	return true


func _physics_process(delta: float) -> void:
	super(delta)
	if _left > 0.0:
		_left -= delta
		if _left <= 0.0:
			Enemy.time_scale = 1.0
			Events.stillness_changed.emit(false)


func _exit_tree() -> void:
	if _left > 0.0:
		Enemy.time_scale = 1.0
