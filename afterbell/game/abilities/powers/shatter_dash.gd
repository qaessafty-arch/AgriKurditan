class_name ShatterDash
extends Ability
## Dash straight through enemies, untouchable, cutting everything passed.

const DISTANCE := 7.0
const DAMAGE := 34.0
const WIDTH := 1.4


func _init() -> void:
	ability_id = &"shatter_dash"
	display_name = "Shatter Dash"
	cooldown = 4.0
	energy_cost = 20.0


func _activate() -> bool:
	var dir := player.wish_direction()
	dir = dir.normalized() if dir.length() > 0.2 else player.facing
	var from := player.global_position
	# stop short of walls; never dash off a ledge
	var dist := DISTANCE
	var space := player.get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(from + Vector3.UP, from + Vector3.UP + dir * DISTANCE, 1)
	var wall := space.intersect_ray(q)
	if not wall.is_empty():
		dist = maxf(0.0, from.distance_to(wall.position) - 0.6)
	while dist > 1.0:
		var g := from + dir * dist + Vector3.UP
		if not space.intersect_ray(PhysicsRayQueryParameters3D.create(g, g + Vector3.DOWN * 2.5, 1)).is_empty():
			break
		dist -= 0.5
	if dist <= 1.0:
		return _fail("blocked")
	var to := from + dir * dist
	for c: Dictionary in enemies():
		var p: Vector3 = c.pos
		var t := clampf((p - from).dot(dir) / dist, 0.0, 1.0)
		var closest := from + dir * dist * t
		if Vector2(p.x - closest.x, p.z - closest.z).length() < WIDTH:
			strike(c.id, DAMAGE, dir.cross(Vector3.UP) * 3.0, 0.6, {})
	VFX.streak(fx_parent(), from, to, Arsenal.power_color("shatter_dash"), 0.4)
	VFX.burst(fx_parent(), from + Vector3.UP, Color(0.95, 0.92, 0.85), 24, 5.0, 0.4)
	player.facing = dir
	player.teleport_to(to)
	player.combat.cancel_attack()
	player.combat.on_dodge()   # grants dodge i-frames on arrival
	Sfx.play_at(&"dash", to + Vector3.UP)
	return true
