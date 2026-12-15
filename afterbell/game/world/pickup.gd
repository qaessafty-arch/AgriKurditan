class_name Pickup
extends Node3D
## A health or energy orb dropped by a defeated enemy. Floats, then drifts
## to Wren when she is close; restores on touch.

enum Kind { HEALTH, ENERGY }

const MAGNET := 4.0
const AMOUNT := {Kind.HEALTH: 14.0, Kind.ENERGY: 18.0}
const COLORS := {Kind.HEALTH: Color(0.95, 0.3, 0.35), Kind.ENERGY: Color(0.45, 0.6, 1.0)}

var kind := Kind.HEALTH
var amount := -1.0                # overrides AMOUNT when >= 0
var lasting := false              # never expires (guaranteed drops)
var _vel := Vector3.ZERO
var _life := 18.0
var _t := 0.0


static func drop(parent: Node, pos: Vector3, p_kind: Kind) -> Pickup:
	var p := Pickup.new()
	p.kind = p_kind
	parent.add_child(p)
	p.global_position = pos + Vector3.UP * 0.8
	p._vel = Vector3(randf_range(-2, 2), 3.0, randf_range(-2, 2))
	return p


func _ready() -> void:
	var mi := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 0.16
	s.height = 0.32
	mi.mesh = s
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = COLORS[kind].lightened(0.3)
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.layers = 1 << 19
	add_child(mi)
	var halo := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.9, 0.9)
	var hm := VFX.additive(COLORS[kind], 2.0)
	hm.vertex_color_use_as_albedo = false
	hm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	hm.albedo_texture = VFX.soft_dot()
	q.material = hm
	halo.mesh = q
	halo.layers = 1 << 19
	halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(halo)


func _physics_process(delta: float) -> void:
	_t += delta
	if not lasting:
		_life -= delta
	if _life <= 0.0:
		queue_free()
		return
	var p := get_tree().get_first_node_in_group(&"player") as Player
	if p and p.is_alive():
		var to := p.global_position + Vector3.UP * 1.0 - global_position
		if to.length() < 0.7:
			if kind == Kind.HEALTH:
				p.stats.heal(amount if amount >= 0.0 else AMOUNT[kind])
			else:
				p.stats.add_energy(amount if amount >= 0.0 else AMOUNT[kind])
			Sfx.play_at(&"pickup", global_position, -6.0, 1.2 if kind == Kind.ENERGY else 1.0)
			VFX.burst(get_parent(), global_position, COLORS[kind], 10, 2.0, 0.3)
			queue_free()
			return
		if to.length() < MAGNET and _t > 0.5:
			_vel = _vel.lerp(to.normalized() * 9.0, clampf(6.0 * delta, 0, 1))
			global_position += _vel * delta
			return
	_vel.y -= 9.0 * delta
	_vel *= 1.0 - 2.0 * delta
	global_position += _vel * delta
	if global_position.y < _ground() + 0.6:
		global_position.y = _ground() + 0.6
		_vel = Vector3.ZERO
	global_position.y += sin(_t * 3.0) * 0.003


func _ground() -> float:
	var q := PhysicsRayQueryParameters3D.create(global_position + Vector3.UP, global_position + Vector3.DOWN * 4.0, 1)
	var r := get_world_3d().direct_space_state.intersect_ray(q)
	return (r.position as Vector3).y if not r.is_empty() else global_position.y - 0.6
