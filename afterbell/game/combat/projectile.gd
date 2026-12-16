class_name Projectile
extends Node3D
## A glowing bolt. Moves in a straight line (optionally homing a little),
## hits the first combatant of another team within its radius, or dies on
## world geometry. Enemy bolts slow down with Enemy.time_scale (Ink
## Stillness) and can be dodged through with the roll's i-frames.

var team: StringName = &"enemy"
var velocity := Vector3.ZERO
var damage := 10.0
var radius := 0.35
var life := 4.0
var homing := 0.0
var color := Color(1, 0.5, 0.3)
var source: Node3D
var pierce := false
var status := {}
var _hit: Array = []
var _mesh: MeshInstance3D


## Co-op host: told about every enemy bolt so clients can draw it.
static var on_enemy_fire: Callable
## A bolt drawn on a co-op client: the host's copy does the damage.
var cosmetic := false


static func fire(parent: Node, from: Vector3, vel: Vector3, p_team: StringName, p_damage: float, p_color: Color, p_source: Node3D = null, p_radius := 0.35) -> Projectile:
	if p_team == &"enemy" and on_enemy_fire.is_valid():
		on_enemy_fire.call(from, vel, p_color)
	var p := Projectile.new()
	p.team = p_team
	p.velocity = vel
	p.damage = p_damage
	p.color = p_color
	p.source = p_source
	p.radius = p_radius
	parent.add_child(p)
	p.global_position = from
	return p


func _ready() -> void:
	_mesh = MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = radius
	s.height = radius * 2.0
	s.radial_segments = 12
	s.rings = 6
	_mesh.mesh = s
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = color.lightened(0.4)
	_mesh.material_override = m
	_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mesh.layers = 1 << 19
	add_child(_mesh)
	var halo := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2.ONE * radius * 5.0
	var hm := VFX.additive(color, 2.5)
	hm.vertex_color_use_as_albedo = false
	hm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	hm.albedo_texture = VFX.soft_dot()
	q.material = hm
	halo.mesh = q
	halo.layers = 1 << 19
	halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(halo)


func _physics_process(delta: float) -> void:
	var dt := delta * (Enemy.time_scale if team != &"player" else 1.0)
	life -= dt
	if life <= 0.0:
		queue_free()
		return
	if homing > 0.0:
		var p := get_tree().get_first_node_in_group(&"player") as Node3D
		if p:
			var want := (p.global_position + Vector3.UP - global_position).normalized() * velocity.length()
			velocity = velocity.lerp(want, clampf(homing * dt, 0.0, 1.0))
	var from := global_position
	var to := from + velocity * dt
	var q := PhysicsRayQueryParameters3D.create(from, to, 1)
	var wall := get_world_3d().direct_space_state.intersect_ray(q)
	global_position = to
	if cosmetic:
		if not wall.is_empty():
			queue_free()
		return
	for c: Dictionary in PlayerCombat.candidates_for(get_tree(), team):
		var n := c.id as Node3D
		if n in _hit:
			continue
		var cp: Vector3 = c.pos
		var d := Vector2(cp.x - to.x, cp.z - to.z).length()
		if d < radius + float(c.radius) + 0.1 and to.y > cp.y - 0.2 and to.y < cp.y + 2.2:
			var hit := Hit.make(damage, Hit.Kind.LIGHT, source if is_instance_valid(source) else null, velocity.normalized() * 3.0, 0.3)
			hit.point = to
			hit.status = status
			_hit.append(n)
			if n.call(&"take_hit", hit):
				VFX.impact(get_parent(), to, color)
				Sfx.play_at(&"bolt_hit", to, -4.0)
			if not pierce:
				queue_free()
				return
	if not wall.is_empty():
		VFX.burst(get_parent(), wall.position, color, 10, 3.0, 0.3)
		queue_free()
