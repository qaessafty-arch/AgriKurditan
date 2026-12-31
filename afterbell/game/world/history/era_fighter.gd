class_name EraFighter
extends CharacterBody3D
## Somebody of a history chapter who fights: comes on, waits for an opening,
## strikes, guards, reels and falls (DuelRules has the numbers). The same body
## serves the shah's men and the defenders beside the player. EraFight says
## when they may strike and where they wait; they know nothing of the story.

signal fell(who: EraFighter)

enum Is {COME, WAIT, RAISE, STRIKE, REST, REEL, OPEN, AIM, DOWN, KNEEL, LEAVE}

const STEP := 1.1              ## the most they climb or drop in a stride
const LIES := 16.0             ## seconds before the fallen are taken away

var kind := "footman"
var n := {}                    ## DuelRules.numbers
var team: StringName = &"foe"
var health := 60.0
var status := {}               ## "stun": the player's parry writes it
var target: Node3D
var fight: EraFight
var model: CharacterModel
var animator: PlayerAnimator
var state := Is.COME
var facing := Vector3.BACK
var goes_to := Vector3.INF     ## a place they were sent to take, before any man
var spare := false             ## kneels when beaten and is not killed
var struck_out := 0            ## blows they have begun
var landed := 0
var charge: EraCharge          ## while he is in the saddle
var lock: EraMatchlock         ## his gun, if he has one
var _t := 0.0
var _poise := 1.0
var _wise := 0.0
var _reeled := 0
var _stands := 0.0
var _cool := 0.6
var _in_row := 0
var _feint := false
var _hit_done := false
var _side := 1.0
var _look_t := 0.0
var _push := Vector3.ZERO
var _guard_up := false
var _flinch := HitFlinch.new()
var _leave_to := Vector3.INF
var _held: Array[Node3D] = []
var _breath := 0.0
var _pace := 0.0
var _caught := 0.0             ## seconds against something that will not give way
var _round := 0.0              ## seconds of going round it still
var _round_side := 1.0
var _blind := false            ## something stands between them and whom they face


func setup(p_kind: String, looks: Array, at: Vector3, to: Vector3, p_team: StringName) -> EraFighter:
	kind = p_kind
	n = DuelRules.numbers(kind)
	team = p_team
	health = n.health
	_poise = n.poise
	position = at
	var d := to - at
	facing = Vector3(d.x, 0, d.z).normalized() if Vector2(d.x, d.z).length() > 0.05 else Vector3.BACK
	model = CharacterModel.new()
	model.outfit = looks[0]
	model.outfit_variant = str(looks[1])
	model.head = looks[2] if looks.size() > 2 and looks[2] != "" else FieldClothes.others_head(looks[0], int(looks[1]))
	_side = 1.0 if int(at.x * 7.0 + at.z * 3.0) % 2 == 0 else -1.0
	name = kind.capitalize()
	return self


func _ready() -> void:
	motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	collision_layer = 4
	collision_mask = 1
	add_to_group(PlayerCombat.COMBATANT_GROUP)
	var cs := CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = 0.3
	shape.height = 1.2
	cs.shape = shape
	cs.position.y = 1.15          # clear of kerbs and low steps
	add_child(cs)
	add_child(model)
	model.rotation.y = atan2(facing.x, facing.z)
	animator = PlayerAnimator.new()
	add_child(animator)
	animator.setup(model)
	BladeMoves.library(model.anim_library())
	animator.stand_as(&"Blade_Ready" if not n.has("aim") else &"Idle")
	RojanHouse.light_people(model)
	_held.append(BladeGrip.hand(model, n.hand, "r", 0.0, 120.0))
	if n.arm != "":
		_held.append(BladeGrip.forearm(model, n.arm, 120.0))
	if n.has("aim"):
		lock = EraMatchlock.new(self, _held[0])
	if n.has("mounted"):
		charge = EraCharge.new(self)


func _exit_tree() -> void:
	if charge:
		charge.gone()


func is_alive() -> bool:
	return not state in [Is.DOWN, Is.KNEEL, Is.LEAVE]


func combat_candidate() -> Dictionary:
	return {"pos": global_position, "radius": 0.36}


## In the act of a blow, or about to be.
func threatens() -> bool:
	return state in [Is.RAISE, Is.STRIKE] and not _feint


## The blow has fallen, on somebody or on nothing.
func spent() -> bool:
	return state == Is.STRIKE and _hit_done


func guarding() -> bool:
	return _guard_up


# --- being struck ------------------------------------------------------------------

func take_hit(hit: Hit) -> bool:
	if not is_alive():
		return false
	var from := hit.source.global_position - global_position if is_instance_valid(hit.source) else -facing
	from.y = 0.0
	var before := from.length() < 0.05 or rad_to_deg(facing.angle_to(from)) < DuelRules.ARC * 0.5
	var may := charge == null and state in [Is.COME, Is.WAIT] or (state == Is.REST and _t > float(n.rest) * 0.75)
	var was := {"guard": n.guard, "poise": _poise, "wise": _wise, "up": may, "open": state == Is.OPEN}
	var out := DuelRules.struck(was, hit.amount, hit.kind == Hit.Kind.HEAVY, before, randf())
	_poise = out.poise
	_wise = out.wise
	var at := global_position + Vector3.UP * 1.15 + from.normalized() * 0.35
	if out.result == "stopped":
		PlayerArms.clash(get_parent(), at, n.hand)
		animator.play_upper(&"Blade_Guard", 1.2)
		_push += -from.normalized() * 1.6
		_be(Is.WAIT)
		_cool = DuelRules.ANSWER
		if hit.source is Player:
			(hit.source as Player).combat.rebound()
		return false
	if out.result == "beaten":
		PlayerArms.clash(get_parent(), at, n.hand, true)
		_poise = n.poise
		_open(DuelRules.BEATEN)
	health -= float(out.damage)
	Sfx.play_at(&"impact_body", at, -3.0, randf_range(0.9, 1.1))
	# (no red cloud: it hung in the air like a ball, and hid the next blow)
	_flinch.kick(HitFlinch.push_of(hit, self), atan2(facing.x, facing.z), HitFlinch.peak_for(hit.kind))
	_push = HitFlinch.knock_for(hit)
	if health <= 0.0:
		if charge:
			charge.throw_off(false)
		_fall(hit)
		return true
	if charge:
		charge.throw_off()
		return true
	if hit.source and target == null:
		target = hit.source
	if out.result == "beaten" or state == Is.OPEN:
		animator.play_action(&"Hit_Head", 1.0)
		return true
	# a steady man finishes his blow; and nobody can be held reeling for ever:
	# whoever only hammers at them is struck through his own blows
	if _stands > 0.0:
		_cool = 0.0
		if state == Is.REST:
			_be(Is.WAIT)
	if _stands > 0.0 or (n.steady and state in [Is.RAISE, Is.STRIKE] and hit.kind == Hit.Kind.LIGHT):
		return true
	_reeled += 1
	if _reeled >= DuelRules.REELS:
		_reeled = 0
		_stands = DuelRules.STANDS
	_be(Is.REEL)
	_t = -hit.stagger
	animator.play_action(&"Hit_Chest" if randf() < 0.5 else &"Hit_Head", 1.2)
	return true


func _open(time: float) -> void:
	_be(Is.OPEN)
	_t = -time
	animator.stop_upper()
	animator.play_action(&"Hit_Head", 0.55)


func _fall(hit: Hit) -> void:
	if lock:
		lock.show_match(false)
	animator.stop_upper()
	if spare or team == &"player":
		_be(Is.KNEEL)
		animator.stop_action()
		animator.ease_idle(&"Fixing_Kneeling")
	else:
		_be(Is.DOWN)
		collision_layer = 0
		remove_from_group(PlayerCombat.COMBATANT_GROUP)
		if Ragdoll.fall(model, Vector3(hit.knockback.x, 0.6, hit.knockback.z)) == null:
			animator.play_death()
		get_tree().create_timer(LIES, false).timeout.connect(queue_free)
	fell.emit(self)


## A friend gets up again between two attacks.
func rise() -> void:
	if state != Is.KNEEL:
		return
	health = float(n.health) * 0.6
	animator.stand_as(&"Blade_Ready")
	_be(Is.WAIT)


## Turns and goes: the attack is broken.
func leave(to: Vector3) -> void:
	if not is_alive():
		return
	_leave_to = to
	if lock:
		lock.show_match(false)
	animator.stop_upper()
	collision_layer = 0
	remove_from_group(PlayerCombat.COMBATANT_GROUP)
	_be(Is.LEAVE)


# --- fighting ----------------------------------------------------------------------

func _be(what: Is) -> void:
	state = what
	_t = 0.0
	_guard_up = false


func _physics_process(delta: float) -> void:
	_t += delta
	_cool = maxf(0.0, _cool - delta)
	if lock:
		lock.left = maxf(0.0, lock.left - delta)
	_stands = maxf(0.0, _stands - delta)
	_breath += delta
	var stun := float(status.get("stun", 0.0))
	if stun > 0.0:
		status["stun"] = 0.0
		if charge:
			charge.throw_off()
		elif is_alive():
			_open(stun)
	_look_t -= delta
	if _look_t <= 0.0 and is_alive():
		_look_t = 0.35
		target = fight.whom(self) if fight else target
		_blind = fight != null and is_instance_valid(target) and _to().length() < 5.0 and not fight.clear_line(self, target)
	if charge:
		charge.step(delta)
		return
	var go := Vector3.ZERO
	match state:
		Is.COME, Is.WAIT:
			go = _seek()
		Is.RAISE:
			go = _raise()
		Is.STRIKE:
			_strike()
		Is.REST:
			if _t >= float(n.rest):
				_be(Is.WAIT)
		Is.REEL, Is.OPEN:
			if _t >= 0.0:
				_be(Is.WAIT)
				_cool = maxf(_cool, 0.25)
		Is.AIM:
			lock.aim(_t)
		Is.LEAVE:
			go = _flat(_leave_to - global_position)
			if go.length() < 1.5 or _t > 14.0:
				queue_free()
			go = go.normalized() * 5.2
	_move(go, delta)


static func _flat(v: Vector3) -> Vector3:
	return Vector3(v.x, 0.0, v.z)


func _to() -> Vector3:
	return _flat(target.global_position - global_position) if is_instance_valid(target) else Vector3.ZERO


## Comes to a place to strike from, or to the one they wait at.
func _seek() -> Vector3:
	if goes_to != Vector3.INF and (target == null or _to().length() > 3.2):
		var way := _flat(goes_to - global_position)
		if way.length() < 1.3:
			animator.ease_idle(&"Blade_Ready")
			if _cool <= 0.0:
				_cool = 1.5
				_turn(way)
				animator.play_action(&"Blade_Down", 0.9)
				Sfx.play_at(&"impact_wood", goes_to + Vector3.UP, 0.0, 0.7)
			return Vector3.ZERO
		_turn(way)
		return way.normalized() * float(n.speed)
	if target == null:
		return Vector3.ZERO
	var to := _to()
	var far := to.length()
	_turn(to)
	if lock and far > float(n.near) and not fight.last_one(self):
		return lock.stand_off(to, far)
	_guard_up = float(n.guard) > 0.0 and far < 4.0
	var reach := float(n.reach)
	# whoever draws back for a full blow in front of them has no shield up
	var bare := far < reach + 1.4 and target is Player and _drawn_back(target as Player)
	if (_cool <= 0.0 and far < reach + 2.6 and fight.may_strike(self)) or (bare and fight.may_strike(self, true)):
		_begin()
		return Vector3.ZERO
	if _blind:                       # round the post, and not at it
		return to.normalized().rotated(Vector3.UP, 1.0 * _side) * float(n.speed) * 0.8
	var where := fight.place_for(self)
	var go := _flat(where - global_position)
	if go.length() < 0.35:
		# never quite still: a step to the side, and back
		var side := to.normalized().cross(Vector3.UP) * _side
		if fmod(_breath, 2.6) < 0.05:
			_side = -_side
		return side * 0.7
	return go.normalized() * float(n.speed) * clampf(go.length() * 0.7, 0.35, 1.0)


## Only those who have learnt it: a shield man of the line still waits his turn.
func _drawn_back(p: Player) -> bool:
	return n.steady and p.combat.charging and p.combat.charge > DuelRules.SEEN


func _begin() -> void:
	_in_row = 0
	_be(Is.RAISE)
	struck_out += 1
	_feint = randf() < float(n.get("feints", 0.0))
	animator.stop_upper()
	animator.play_action(&"Blade_Draw_Back" if n.has("thrusts") or n.has("aim") else &"Blade_Raise", 1.0)
	fight.struck_at(target)


## The arm is up; they close to where it will reach.
func _raise() -> Vector3:
	var time := float(n.raise) * (0.6 if _in_row > 0 else 1.0)
	if target == null:
		_be(Is.WAIT)
		return Vector3.ZERO
	var to := _to()
	if _t < time - 0.10:
		_turn(to, 9.0)               # their feet are set for the last of it
	if _t >= time:
		if _feint:
			_feint = false           # held a moment longer: whoever moved too soon is caught
			_t = time - 0.42
			return Vector3.ZERO
		_be(Is.STRIKE)
		_hit_done = false
		animator.play_action(&"Blade_Push" if n.has("thrusts") or n.has("aim") else &"Blade_Fall", 1.15)
		Sfx.play_at(&"whoosh_0", global_position + Vector3.UP, -7.0, randf_range(0.8, 0.95))
		return Vector3.ZERO
	var want := float(n.reach) * 0.72
	return to.normalized() * clampf((to.length() - want) * 5.0, -1.5, 6.5)


func _strike() -> void:
	if not _hit_done and _t >= 0.14:
		_hit_done = true
		_land()
	if _t < 0.40:
		return
	_in_row += 1
	if _in_row < int(n.chain) and target and _to().length() < float(n.reach) + 1.6:
		_be(Is.RAISE)
		animator.play_action(&"Blade_Draw_Back" if n.has("thrusts") else &"Blade_Raise", 1.6)
		return
	_cool = randf_range(DuelRules.BREATH.x, DuelRules.BREATH.y)
	_be(Is.REST)


func _land() -> void:
	if not is_instance_valid(target):
		return
	var cand: Dictionary = {"pos": target.global_position, "radius": 0.36, "id": target}
	if not fight.clear_line(self, target) or CombatResolver.cone_targets(global_position, facing, float(n.reach), 70.0 if n.has("thrusts") else 100.0, [cand]).is_empty():
		return
	var last := int(n.chain) > 1 and _in_row == int(n.chain) - 1
	var hurt := float(n.get("butt", n.damage)) * (1.25 if last else 1.0)
	var hit := Hit.make(hurt, Hit.Kind.HEAVY if last else Hit.Kind.LIGHT, self, _to().normalized() * (5.0 if last else 2.4), 0.5 if last else 0.34)
	hit.point = target.global_position + Vector3.UP * 1.1
	if target.call(&"take_hit", hit):
		landed += 1


# --- the body ----------------------------------------------------------------------

func _turn(to: Vector3, rate := 7.0) -> void:
	if to.length() < 0.05:
		return
	var a := lerp_angle(atan2(facing.x, facing.z), atan2(to.x, to.z), minf(1.0, rate * get_physics_process_delta_time()))
	facing = Vector3(sin(a), 0.0, cos(a))


func _move(go: Vector3, delta: float) -> void:
	_push = _push.move_toward(Vector3.ZERO, HitFlinch.KNOCK_FRICTION * 1.6 * delta)
	go = _way_round(go, delta)
	var v := go + _push
	if fight and is_alive():
		v += fight.room(self) * 2.2
	velocity = Vector3(v.x, 0.0, v.z)
	var asked := velocity.length()
	if asked > 0.02:
		var was := global_position
		move_and_slide()
		global_position.y = was.y
		var y := ground(global_position)
		if y == -INF or was.y - y > STEP or y - was.y > STEP:
			global_position = was         # a wall's edge, or the cliff's
		else:
			global_position.y = lerpf(was.y, y, minf(1.0, delta * 16.0))
		var went := Vector2(global_position.x - was.x, global_position.z - was.z).length()
		_caught = _caught + delta if went < asked * delta * 0.3 and asked > 1.0 else 0.0
	if state == Is.DOWN:
		return
	if state == Is.LEAVE and go.length() > 0.1:
		_turn(go)
	model.rotation.y = atan2(facing.x, facing.z)
	var lean := _flinch.update(delta)
	model.rotation.x = lean.x
	model.rotation.z = lean.y
	var real := Vector2(velocity.x, velocity.z)
	_pace = lerpf(_pace, real.length(), minf(1.0, delta * 10.0))
	animator.backwards = real.dot(Vector2(facing.x, facing.z)) < -0.2
	animator.set_health(1.0)
	animator.update_locomotion(_pace, true, 0.0)


## Held up by a wall or an edge, they go along it for a moment, one way and
## then the other.
func _way_round(go: Vector3, delta: float) -> Vector3:
	if _round > 0.0:
		_round -= delta
		return go.rotated(Vector3.UP, 1.45 * _round_side)
	if _caught > 0.35 and state in [Is.COME, Is.WAIT, Is.LEAVE]:
		_caught = 0.0
		_round = 1.3
		_round_side = -_round_side
	return go


## What is underfoot there: -INF for nothing near.
func ground(at: Vector3) -> float:
	var q := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 1.2, at + Vector3.DOWN * 2.4, 1)
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	return hit.position.y if not hit.is_empty() else -INF
