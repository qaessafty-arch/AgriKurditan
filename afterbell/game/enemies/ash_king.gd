class_name AshKing
extends Boss
## The Ash King, boss of the crown vault (M2.5). Three phases:
##   1 (100-66 %)  sword combos, leaping slams, ember volleys
##   2 (66-33 %)   he draws the fire into four braziers and is shielded
##                 (immune) while any brazier burns; he calls ash hounds
##   3 (< 33 %)    the shield is gone and the fire comes for the room: the
##                 vault closes a ring of flame on the arena; faster, novas,
##                 charges
## The vault (scenes/region/ash_vault.gd) owns the braziers and the ring and
## answers shield_changed / phase_changed; this class only fights.

signal shield_changed(boss: AshKing, on: bool)
signal deflected(boss: AshKing)

const P2 := 0.66
const P3 := 0.33
const PHASE_PATTERNS := {
	1: ["combo", "slam", "volley"],
	2: ["combo", "slam", "volley", "summon"],
	3: ["combo", "slam", "nova", "dash", "volley"],
}
const PHASE_WINDUP := {1: 1.0, 2: 0.85, 3: 0.7}

var shielded := false
var _shield_mesh: MeshInstance3D


static func make(data: Dictionary, difficulty: float) -> AshKing:
	var k := AshKing.new()
	k.setup_boss(data, difficulty)
	k.name = "AshKing"
	return k


func _ready() -> void:
	super()
	_shield_mesh = MeshInstance3D.new()
	_shield_mesh.name = "FireShield"
	var sm := SphereMesh.new()
	sm.radius = 1.6 * scale_factor()
	sm.height = 3.4 * scale_factor()
	_shield_mesh.mesh = sm
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(1.0, 0.45, 0.12, 0.22)
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_shield_mesh.material_override = mat
	_shield_mesh.position.y = 1.5 * scale_factor()
	_shield_mesh.visible = false
	add_child(_shield_mesh)


func take_hit(hit: Hit) -> bool:
	if shielded and is_alive():
		# the fire takes the blow
		VFX.flash(get_parent(), hit.point if hit.point != Vector3.ZERO else global_position + Vector3.UP * 2.0, Color(1.0, 0.5, 0.15), 5.0, 0.25)
		Sfx.play_at(&"slam", global_position + Vector3.UP * 2.0, -10.0, 1.8)
		deflected.emit(self)
		return false
	var ok := super(hit)
	if ok and is_alive():
		if phase == 1 and health <= max_health * P2:
			_to_phase(2)
		elif phase == 2 and not shielded and health <= max_health * P3:
			_to_phase(3)
	return ok


## Boss's own half-health trigger becomes phase two here.
func _enter_phase_two() -> void:
	if phase == 1:
		_to_phase(2)


func set_shield(on: bool) -> void:
	if shielded == on:
		return
	shielded = on
	if _shield_mesh:
		_shield_mesh.visible = on
	if on:
		mat.set_shader_parameter("rim", Color(1.0, 0.6, 0.2))
	shield_changed.emit(self, on)


func _to_phase(n: int) -> void:
	phase = n
	_patterns = PHASE_PATTERNS[n]
	_windup_mult = PHASE_WINDUP[n]
	var atks: Array = []
	for p in _patterns:
		atks.append(PATTERNS[p])
	_def.attacks = atks
	Sfx.play_at(&"boss_roar", global_position + Vector3.UP * 2.0, 2.0, 0.8 if n == 3 else 1.0)
	Events.camera_shake_requested.emit(0.6)
	VFX.shockwave(get_parent(), global_position, color, 7.0, 0.7)
	Reactions.blast(global_position, 8.0, 3.5, 1.2)
	VFX.flash(get_parent(), global_position + Vector3.UP * 3.0, color, 10.0, 0.6)
	if n == 2:
		set_shield(true)
	elif n == 3:
		set_shield(false)
		mat.set_shader_parameter("rim", color.lightened(0.45))
	phase_changed.emit(self, n)
	if n == 3 and state != State.DEAD:
		_release_token()
		_start_attack(PATTERNS.nova, _target())
