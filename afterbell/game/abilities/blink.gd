class_name Blink
extends Ability
## Short-range teleport in the direction of movement (or facing).
## One air charge per jump; recharges on landing. Validation in BlinkSolver.

signal blinked(from: Vector3, to: Vector3)

const RANGE := 7.5
const ENERGY_COST := 20.0

var air_charges := 1
var range_bonus := 0.0                # Long Step


func _init() -> void:
	ability_id = &"blink"
	display_name = "Blink"
	cooldown = 1.1
	energy_cost = ENERGY_COST


func _ready() -> void:
	super()
	player.landed.connect(func(_s: float) -> void: air_charges = 1)


func can_use() -> bool:
	return super() and (player.is_on_floor() or air_charges > 0)


func _activate() -> bool:
	if not player.is_on_floor() and air_charges <= 0:
		return _fail("air")
	var dir := player.wish_direction()
	if dir.length() < 0.2:
		dir = player.facing
	var solver := BlinkSolver.new(player.get_world_3d().direct_space_state, player.collision_mask)
	solver.exclude = [player.get_rid()]
	solver.waters = player.get_tree().get_nodes_in_group(&"water_volume")
	var res := solver.solve(player.global_position, dir, RANGE + range_bonus)
	if not res.ok:
		Events.haptic_requested.emit("light")
		return _fail(res.reason)
	var from := player.global_position
	if not player.is_on_floor():
		air_charges -= 1
	player.facing = Vector3(dir.x, 0, dir.z).normalized()
	player.teleport_to(res.position)
	player.animator.play_upper(&"Spell_Simple_Shoot", 2.4)
	Events.haptic_requested.emit("medium")
	blinked.emit(from, res.position)
	return true
