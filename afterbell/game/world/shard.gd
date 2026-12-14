class_name EchoShard
extends Area3D
## A collectible crystal that only exists in the Veil. Touching it collects
## it once; the id makes collection idempotent and saveable.

signal collected(shard: EchoShard)

var shard_id: StringName
var _mesh: MeshInstance3D
var _base_y := 0.0
var _t := 0.0


static func create(id: StringName) -> EchoShard:
	var s := EchoShard.new()
	s.shard_id = id
	return s


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	monitorable = false
	var cs := CollisionShape3D.new()
	var sh := SphereShape3D.new()
	sh.radius = 0.75
	cs.shape = sh
	add_child(cs)
	_mesh = MeshInstance3D.new()
	var m := PrismMesh.new()
	m.size = Vector3(0.36, 0.7, 0.36)
	_mesh.mesh = m
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.55, 0.9, 1.0)
	mat.emission_enabled = true
	mat.emission = Color(0.35, 0.8, 1.0)
	mat.emission_energy_multiplier = 3.0
	mat.metallic_specular = 0.8
	mat.roughness = 0.15
	_mesh.material_override = mat
	_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_mesh)
	var lower := MeshInstance3D.new()
	lower.mesh = m
	lower.material_override = mat
	lower.rotation_degrees.x = 180
	lower.position.y = -0.7
	lower.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mesh.add_child(lower)
	var halo := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(1.8, 1.8)
	halo.mesh = q
	var hm := VFX.additive(Color(0.3, 0.75, 1.0), 1.4)
	hm.albedo_texture = VFX.soft_dot()
	hm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	halo.material_override = hm
	halo.position.y = -0.35
	halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(halo)
	_base_y = _mesh.position.y
	body_entered.connect(_on_body_entered)


func _process(delta: float) -> void:
	_t += delta
	_mesh.rotation.y += delta * 1.4
	_mesh.position.y = _base_y + sin(_t * 2.0) * 0.12


func _on_body_entered(body: Node3D) -> void:
	if not body is Player or GameState.dimension != &"veil":
		return
	if not GameState.collect_shard(shard_id):
		return
	var parent := get_parent()
	VFX.burst(parent, global_position, Color(0.5, 0.9, 1.0), 50, 5.0, 0.8)
	VFX.shockwave(parent, global_position - Vector3.UP * 0.6, Color(0.5, 0.9, 1.0), 2.2)
	Sfx.play_at(&"shard", global_position)
	Events.haptic_requested.emit("medium")
	collected.emit(self)
	queue_free()
