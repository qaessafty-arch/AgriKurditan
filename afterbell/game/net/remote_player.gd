class_name RemotePlayer
extends Node3D
## Another player in a co-op session, as this device sees them: their
## character, name and health, moved smoothly toward the positions they
## send. On the host they are also something enemies can fight: a blow
## that lands on them is sent to that player's device, which applies it
## (so their own dodge frames and guard still count).

const LOOKS := [["hero", Color(0.55, 0.16, 0.08)], ["shadow", Color(0.12, 0.1, 0.1)],
	["forest", Color(0.85, 0.66, 0.32)], ["scholar", Color(0.3, 0.18, 0.1)]]
const FOLLOW := 12.0

var peer_id := 0
var team: StringName = &"player"
var display_name := "Wanderer"
var health := 1.0
var region := ""
var model: CharacterModel
var animator: PlayerAnimator
var label: Label3D
var _to := Vector3.ZERO
var _yaw := 0.0
var _speed := 0.0
var _grounded := true
var _vy := 0.0
var _placed := false
var _step_accum := 0.0
var _step_i := 0
var _last := Vector3.INF
var steps := 0                # footfalls worked out here (tests)


func setup(id: int, p_name: String, look: int) -> RemotePlayer:
	peer_id = id
	display_name = p_name
	name = "Remote_%d" % id
	model = CharacterModel.new()
	model.name = "Model"
	model.outfit = "huntress"   # every player is the hero
	var l: Array = LOOKS[clampi(look, 0, LOOKS.size() - 1)]
	model.outfit_variant = l[0]
	model.hair_color = l[1]
	return self


func _ready() -> void:
	add_to_group(&"net_player")
	# Grass bends around friends too: each device bends its own blades from
	# this replicated position; no blade state crosses the network.
	add_to_group(Reactions.GROUP)
	if Net.is_host():
		add_to_group(PlayerCombat.COMBATANT_GROUP)
	add_child(model)
	animator = PlayerAnimator.new()
	animator.name = "Animator"
	add_child(animator)
	animator.setup(model)
	label = Label3D.new()
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.fixed_size = true
	label.pixel_size = 0.0011
	label.font_size = 26
	label.outline_size = 8
	label.position.y = 2.15
	label.modulate = Color(0.75, 0.92, 1.0)
	add_child(label)
	_refresh_label()


func set_state(pos: Vector3, yaw: float, speed: float, grounded: bool, vy: float, p_health: float, p_region: String) -> void:
	_to = pos
	_yaw = yaw
	_speed = speed
	_grounded = grounded
	_vy = vy
	region = p_region
	if absf(p_health - health) > 0.001:
		health = p_health
		_refresh_label()
	if not _placed or global_position.distance_to(pos) > 12.0:
		global_position = pos   # first sight, or a teleport / fast travel
		_placed = true


func play(anim: StringName, speed: float) -> void:
	if animator:
		animator.play_action(anim, speed)


func _refresh_label() -> void:
	if label == null:
		return
	var bars := int(round(health * 10.0))
	label.text = "%s\n%s" % [display_name, "▮".repeat(bars) + "▯".repeat(10 - bars)]
	label.modulate = Color(0.75, 0.92, 1.0) if health > 0.0 else Color(0.6, 0.6, 0.6)


func _process(delta: float) -> void:
	if not _placed:
		return
	var k := 1.0 - exp(-FOLLOW * delta)
	global_position = global_position.lerp(_to, k)
	rotation.y = lerp_angle(rotation.y, _yaw, k)
	if animator:
		animator.update_locomotion(_speed, _grounded, _vy)
	_footfalls()


## Prints and footstep sounds for a friend, worked out on this device from
## the replicated movement, as for the grass: no print crosses the network.
func _footfalls() -> void:
	var here := global_position
	if _last == Vector3.INF:
		_last = here
		return
	var moved := Vector2(here.x - _last.x, here.z - _last.z)
	_last = here
	if not _grounded or health <= 0.0 or moved.length() > 3.0:
		return   # in the air, down, or a teleport
	var v := maxf(_speed, 0.0)
	if v <= 0.6:
		return
	_step_accum += moved.length()
	var stride := lerpf(0.75, 1.55, clampf(v / Player.SPRINT_SPEED, 0.0, 1.0))
	if _step_accum < stride:
		return
	_step_accum = 0.0
	_step_i += 1
	steps += 1
	var side := 1 if _step_i % 2 == 0 else -1
	var surf := Reactions.step(here, Vector3(moved.x, 0.0, moved.y), side)
	Sfx.play_at(&"step_%d" % (_step_i % 4), here, -16.0 if surf == &"" else -19.0, randf_range(0.92, 1.08))


## How far round it the grass bends (m): a person.
func bend_radius() -> float:
	return 1.0


# --- what enemies on the host see -----------------------------------------

func is_alive() -> bool:
	return health > 0.0


func combat_candidate() -> Dictionary:
	return {"pos": global_position, "radius": 0.4}


func take_hit(hit: Hit) -> bool:
	if not Net.is_host() or health <= 0.0:
		return false
	Net.send_damage(peer_id, hit.amount, hit.kind, hit.knockback, hit.point)
	return true
