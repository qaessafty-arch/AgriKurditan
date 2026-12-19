class_name Hollow
extends CharacterBody3D
## The Veil's first enemy: a shadow-glass echo of a student.
##
## States: IDLE -> CHASE -> (ORBIT while waiting for an attack token)
## -> WINDUP (readable telegraph: glow + rising hiss) -> STRIKE -> RECOVER.
## STAGGER interrupts anything but death; RETURN walks home and heals when
## the player leaves the leash range. It never walks off a ledge.

signal died(hollow: Hollow)
signal damaged(hollow: Hollow, hit: Hit)

enum State { IDLE, CHASE, ORBIT, WINDUP, STRIKE, RECOVER, STAGGER, RETURN, DEAD }

const MAX_HEALTH := 60.0
const RUN_SPEED := 3.4
const ORBIT_SPEED := 1.6
const ACCEL := 14.0
const GRAVITY := 22.0
const AGGRO_RANGE := 9.0
const LEASH_RANGE := 18.0
const ATTACK_RANGE := 1.75
const ORBIT_RANGE := 3.0
const WINDUP_TIME := 0.6
const STRIKE_HIT_T := 0.14
const STRIKE_TIME := 0.45
const RECOVER_TIME := 0.7
const DAMAGE := 14.0
const REACH := 1.6
const ARC := 90.0

var team: StringName = &"hollow"
var health := MAX_HEALTH
var state := State.IDLE
var home := Vector3.ZERO
var target: Node3D
var model: CharacterModel
## The physics death, while the body falls (Ragdoll.fall); null otherwise.
var ragdoll: Ragdoll
var animator: PlayerAnimator
var mat: ShaderMaterial
var facing := Vector3.BACK
var _t := 0.0
var _hit_done := false
var _knock := Vector3.ZERO
## Directional lean on a blow (see HitFlinch), applied over the model.
var flinch := HitFlinch.new()
var _orbit_dir := 1.0
var _flash := 0.0
var _think := 0.0


func _ready() -> void:
	add_to_group(PlayerCombat.COMBATANT_GROUP)
	add_to_group(&"hollow")
	collision_layer = 4
	collision_mask = 1 | 2 | 4
	floor_snap_length = 0.35
	var shape := CapsuleShape3D.new()
	shape.radius = 0.32
	shape.height = 1.8
	var cs := CollisionShape3D.new()
	cs.shape = shape
	cs.position.y = 0.9
	add_child(cs)
	mat = ShaderMaterial.new()
	mat.shader = load("res://shaders/hollow.gdshader")
	model = CharacterModel.new()
	model.name = "Model"
	model.outfit = "ranger"      # cloak and hood, rendered as shadow-glass
	model.hood_up = true
	model.hair = ""
	model.override_material = mat
	model.scale = Vector3.ONE * 1.08
	add_child(model)
	animator = PlayerAnimator.new()
	animator.name = "Animator"
	add_child(animator)
	animator.setup(model)
	home = global_position
	_orbit_dir = 1.0 if randf() < 0.5 else -1.0


# --- combatant interface ---------------------------------------------------

func is_alive() -> bool:
	return state != State.DEAD


func combat_candidate() -> Dictionary:
	return {"pos": global_position, "radius": 0.35}


func take_hit(hit: Hit) -> bool:
	if state == State.DEAD:
		return false
	if Cheats.one_hit and Cheats.from_player(hit):
		hit.amount = maxf(hit.amount, health)
	var r := CombatResolver.apply_damage(health, hit.amount, false)
	health = r.health
	_flash = 1.0
	_release_token()
	if hit.source and target == null:
		target = hit.source
	damaged.emit(self, hit)
	if health <= 0.0:
		_die(hit)
		return true
	flinch.kick(HitFlinch.push_of(hit, self), atan2(facing.x, facing.z), HitFlinch.peak_for(hit.kind))
	_knock = HitFlinch.knock_for(hit)
	if hit.kind == Hit.Kind.HEAVY and is_on_floor():
		velocity.y = HitFlinch.HEAVY_HOP
	_enter(State.STAGGER)
	_t = -hit.stagger   # STAGGER counts up to 0
	animator.play_action(&"Hit_Chest" if hit.kind == Hit.Kind.LIGHT else &"Hit_Head", 1.4 if hit.kind == Hit.Kind.LIGHT else 1.0)
	Sfx.play_at(&"hollow_hurt", global_position + Vector3.UP, -4.0, randf_range(0.9, 1.15))
	return true


## Back to its post at full health (used when the player is downed).
func reset_to_home() -> void:
	if state == State.DEAD:
		return
	_release_token()
	global_position = home
	velocity = Vector3.ZERO
	health = MAX_HEALTH
	target = null
	_enter(State.IDLE)


# --- AI ------------------------------------------------------------------

func _player() -> Player:
	return get_tree().get_first_node_in_group("player") as Player


func _enter(s: State) -> void:
	state = s
	_t = 0.0
	_hit_done = false
	mat.set_shader_parameter("charge", 0.0)


func _release_token() -> void:
	var d := CombatDirector.find(get_tree())
	if d:
		d.release_token(self)


func _physics_process(delta: float) -> void:
	_t += delta
	_flash = maxf(0.0, _flash - delta * 6.0)
	mat.set_shader_parameter("flash", _flash)
	if state == State.DEAD:
		_t = minf(_t, 10.0)
		mat.set_shader_parameter("dissolve", clampf((_t - 0.7) / 1.4, 0.0, 1.0))
		velocity = velocity.move_toward(Vector3(0, velocity.y, 0), ACCEL * delta)
		if not is_on_floor():
			velocity.y -= GRAVITY * delta
		move_and_slide()
		return
	var p := _player()
	var want := Vector3.ZERO     # desired horizontal velocity
	var to_p := Vector3.ZERO
	var dist := INF
	var player_ok := p != null and p.is_alive() and p.can_process()
	if player_ok:
		to_p = p.global_position - global_position
		to_p.y = 0.0
		dist = to_p.length()
	_think -= delta
	match state:
		State.IDLE:
			if player_ok and dist < AGGRO_RANGE and _can_see(p):
				target = p
				_enter(State.CHASE)
		State.CHASE, State.ORBIT:
			if not player_ok or global_position.distance_to(home) > LEASH_RANGE:
				_release_token()
				_enter(State.RETURN)
			elif dist <= ATTACK_RANGE and _has_token():
				_enter(State.WINDUP)
				animator.play_action(&"Punch_Cross", 0.25)
				Sfx.play_at(&"hollow_windup", global_position + Vector3.UP * 1.2, -2.0)
			elif dist <= ORBIT_RANGE + 0.6 and not _request_token():
				state = State.ORBIT
				# circle the player at a respectful distance until it's our turn
				var side := to_p.normalized().cross(Vector3.UP) * _orbit_dir
				var radial := to_p.normalized() * (dist - ORBIT_RANGE + 0.2)
				want = (side + radial).limit_length(1.0) * ORBIT_SPEED
				if _think <= 0.0:
					_think = randf_range(1.5, 3.0)
					if randf() < 0.3:
						_orbit_dir = -_orbit_dir
			else:
				state = State.CHASE
				want = to_p.normalized() * RUN_SPEED
				if dist > ORBIT_RANGE + 2.0:
					_release_token()   # don't hog a turn while far away
			if dist < INF:
				facing = facing.slerp(to_p.normalized(), clampf(10.0 * delta, 0, 1)).normalized()
		State.WINDUP:
			mat.set_shader_parameter("charge", clampf(_t / WINDUP_TIME, 0.0, 1.0))
			if player_ok and dist > 0.05:
				# tracks the player while charging, then commits
				facing = facing.slerp(to_p.normalized(), clampf(6.0 * delta, 0, 1)).normalized()
			if _t >= WINDUP_TIME:
				_enter(State.STRIKE)
				animator.tree.set("parameters/action_speed/scale", 1.7)
				velocity += facing * 3.0
		State.STRIKE:
			mat.set_shader_parameter("charge", 1.0 - _t / STRIKE_TIME)
			if not _hit_done and _t >= STRIKE_HIT_T:
				_hit_done = true
				_strike(p)
			if _t >= STRIKE_TIME:
				_release_token()
				_enter(State.RECOVER)
		State.RECOVER:
			if _t >= RECOVER_TIME:
				_enter(State.CHASE if player_ok else State.RETURN)
		State.STAGGER:
			want = Vector3.ZERO
			if _t >= 0.0:
				_enter(State.CHASE if player_ok else State.RETURN)
		State.RETURN:
			var to_home := home - global_position
			to_home.y = 0.0
			if to_home.length() < 0.6:
				health = MAX_HEALTH
				target = null
				_enter(State.IDLE)
			else:
				want = to_home.normalized() * RUN_SPEED
				facing = facing.slerp(to_home.normalized(), clampf(8.0 * delta, 0, 1)).normalized()
				if player_ok and dist < AGGRO_RANGE * 0.6 and global_position.distance_to(home) < LEASH_RANGE * 0.7:
					_enter(State.CHASE)
	want += _separation() * 1.5
	want = _avoid_ledges(want)
	var hv := Vector3(velocity.x, 0, velocity.z)
	if _knock.length() > 0.01:
		hv = _knock
		_knock = Vector3.ZERO
	hv = hv.move_toward(want, (HitFlinch.KNOCK_FRICTION if state == State.STAGGER else ACCEL) * delta)
	hv = _avoid_ledges(hv)
	velocity.x = hv.x
	velocity.z = hv.z
	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	move_and_slide()
	var lean := flinch.update(delta)
	model.rotation = Vector3(lean.x, atan2(facing.x, facing.z), lean.y)
	animator.update_locomotion(Vector3(velocity.x, 0, velocity.z).length(), is_on_floor(), velocity.y)
	if global_position.y < -14.0:
		reset_to_home()


func _request_token() -> bool:
	var d := CombatDirector.find(get_tree())
	return d == null or d.request_token(self)


func _has_token() -> bool:
	var d := CombatDirector.find(get_tree())
	return d == null or self in d._holders


func _strike(p: Player) -> void:
	if p == null or not p.is_alive():
		return
	var hits := CombatResolver.cone_targets(global_position, facing, REACH, ARC, [p.combat_candidate()])
	if hits.is_empty():
		return
	var hit := Hit.make(DAMAGE, Hit.Kind.LIGHT, self, facing * 4.0, 0.35)
	hit.point = p.global_position + Vector3.UP * 1.1
	p.take_hit(hit)


func _can_see(p: Node3D) -> bool:
	var q := PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * 1.5, p.global_position + Vector3.UP * 1.2, 1)
	return get_world_3d().direct_space_state.intersect_ray(q).is_empty()


func _separation() -> Vector3:
	var push := Vector3.ZERO
	for n in get_tree().get_nodes_in_group(&"hollow"):
		if n == self or not (n as Hollow).is_alive():
			continue
		var d := global_position - (n as Node3D).global_position
		d.y = 0.0
		var l := d.length()
		if l < 1.3 and l > 0.001:
			push += d / l * (1.3 - l)
	return push


## Cancels horizontal motion that would carry the body over an edge
## (the Veil's chasm): probes for ground a little ahead.
func _avoid_ledges(v: Vector3) -> Vector3:
	if v.length() < 0.05 or not is_on_floor():
		return v
	var ahead := global_position + v.normalized() * 0.7 + Vector3.UP * 0.5
	var q := PhysicsRayQueryParameters3D.create(ahead, ahead + Vector3.DOWN * 1.6, 1)
	if get_world_3d().direct_space_state.intersect_ray(q).is_empty():
		return Vector3.ZERO
	return v


func _die(hit: Hit) -> void:
	_enter(State.DEAD)
	collision_layer = 0
	_knock = Vector3.ZERO
	velocity = Vector3(hit.knockback.x, 0, hit.knockback.z) * 0.5
	ragdoll = Ragdoll.fall(model, Vector3(hit.knockback.x, 1.0, hit.knockback.z))
	if ragdoll == null:
		animator.play_action(&"Death01", 1.0)
	Sfx.play_at(&"hollow_die", global_position + Vector3.UP)
	Events.haptic_requested.emit("medium")
	died.emit(self)
	get_tree().create_timer(2.6, false).timeout.connect(queue_free)
