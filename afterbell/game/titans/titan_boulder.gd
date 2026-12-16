class_name TitanBoulder
extends Node3D
## A boulder thrown by a Titan: flies on a shallow arc, hits the first
## enemy in its path (and anything within its radius), breaks Titan walls
## and stops at the ground.

const GRAVITY := 6.0

var owner_titan: TitanController
var velocity := Vector3.ZERO
var damage := 100.0
var radius := 1.0
var range_left := 40.0
var _done := false


static func create(t: TitanController, vel: Vector3, p_damage: float, p_radius: float, p_range: float) -> TitanBoulder:
	var b := TitanBoulder.new()
	b.owner_titan = t
	b.velocity = vel + Vector3.UP * 2.0
	b.damage = p_damage
	b.radius = p_radius
	b.range_left = p_range
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = p_radius
	sm.height = p_radius * 1.7
	sm.radial_segments = 10
	sm.rings = 6
	mi.mesh = sm
	var m := StandardMaterial3D.new()
	m.albedo_texture = load("res://assets/materials/rock/rock_color.jpg")
	m.albedo_color = Color(0.7, 0.64, 0.56)
	m.uv1_triplanar = true
	mi.material_override = m
	b.add_child(mi)
	return b


func _physics_process(delta: float) -> void:
	if _done:
		return
	velocity.y -= GRAVITY * delta
	var step := velocity * delta
	range_left -= step.length()
	global_position += step
	rotation += Vector3(4.0, 0, 2.0) * delta
	var player := owner_titan.player if is_instance_valid(owner_titan) else null
	if player == null:
		queue_free()
		return
	for c: Dictionary in PlayerCombat.candidates_for(get_tree(), player.team):
		var p: Vector3 = c.pos
		if Vector2(p.x - global_position.x, p.z - global_position.z).length() < radius + float(c.radius) + 0.4 \
				and absf(p.y + 1.0 - global_position.y) < radius + 2.5:
			_explode(player)
			return
	for w: Node in get_tree().get_nodes_in_group(TitanWall.GROUP):
		var tw := w as TitanWall
		var local := tw.to_local(global_position)
		if absf(local.x) < tw.size.x * 0.5 + radius and absf(local.z) < tw.size.z * 0.5 + radius and local.y > -radius and local.y < tw.size.y + radius:
			tw.smash(global_position - velocity.normalized() * 2.0)
			_explode(player)
			return
	var space := get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(global_position - step, global_position + velocity.normalized() * radius)
	q.collision_mask = 1
	if not space.intersect_ray(q).is_empty() or range_left <= 0.0:
		_explode(player)


func _explode(player: Player) -> void:
	_done = true
	for c: Dictionary in PlayerCombat.candidates_for(get_tree(), player.team):
		var to: Vector3 = (c.pos as Vector3) - global_position
		to.y = 0.0
		if to.length() - float(c.radius) <= radius + 2.0:
			var h := Hit.make(damage, Hit.Kind.HEAVY, player, (to.normalized() if to.length() > 0.1 else velocity.normalized()) * 12.0, 1.0)
			h.point = (c.pos as Vector3) + Vector3.UP
			if (c.id as Node).call(&"take_hit", h):
				player.combat.landed_hit.emit(c.id, h)
	VFX.burst(get_parent(), global_position, Color(0.75, 0.68, 0.58), 50, 7.0, 0.7)
	VFX.shockwave(get_parent(), global_position, Color(0.95, 0.6, 0.25), radius + 2.0, 0.5)
	Reactions.blast(global_position, radius + 2.5, 8.0)
	Sfx.play_at(&"slam", global_position, 3.0, 0.6)
	Events.camera_shake_requested.emit(0.45)
	queue_free()
