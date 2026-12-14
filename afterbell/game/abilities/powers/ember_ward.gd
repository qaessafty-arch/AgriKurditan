class_name EmberWard
extends Ability
## A ward of embers that absorbs the next 60 damage and burns attackers.

const ABSORB := 60.0
const DURATION := 12.0

var shield := 0.0
var _time := 0.0
var _orb: MeshInstance3D


func _init() -> void:
	ability_id = &"ember_ward"
	display_name = "Ember Ward"
	cooldown = 14.0
	energy_cost = 30.0


func _activate() -> bool:
	shield = ABSORB * power_mult()
	_time = DURATION
	player.ward = self
	if _orb == null:
		_orb = MeshInstance3D.new()
		var s := SphereMesh.new()
		s.radius = 1.0
		s.height = 2.0
		_orb.mesh = s
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.albedo_color = Color(Arsenal.power_color("ember_ward"), 0.18)
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		_orb.material_override = m
		_orb.position.y = 0.95
		_orb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_orb.layers = 1 << 19
		player.add_child(_orb)
	_orb.visible = true
	VFX.burst(fx_parent(), player.global_position + Vector3.UP, Color(1.0, 0.55, 0.2), 30, 3.0, 0.5)
	Sfx.play_at(&"ward", player.global_position + Vector3.UP)
	return true


## Returns true if the ward took the whole hit.
func absorb(hit: Hit) -> bool:
	if shield <= 0.0:
		return false
	shield -= hit.amount
	if hit.source and is_instance_valid(hit.source) and hit.source.has_method(&"take_hit") and hit.source != player:
		var burn := Hit.make(6.0, Hit.Kind.PULSE, player, Vector3.ZERO, 0.1)
		burn.status = {"burn": 4.0}
		burn.point = hit.source.global_position + Vector3.UP
		hit.source.call(&"take_hit", burn)
	VFX.burst(fx_parent(), hit.point, Color(1.0, 0.55, 0.2), 16, 4.0, 0.3)
	if shield <= 0.0:
		_end()
		return false   # the blow that breaks it still lands
	return true


func _end() -> void:
	shield = 0.0
	if player.ward == self:
		player.ward = null
	if _orb:
		_orb.visible = false


func _physics_process(delta: float) -> void:
	super(delta)
	if _time > 0.0:
		_time -= delta
		if _orb:
			_orb.rotation.y += delta
		if _time <= 0.0:
			_end()
