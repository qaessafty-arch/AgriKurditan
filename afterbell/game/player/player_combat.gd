class_name PlayerCombat
extends Node
## The player's side of combat:
##  * a three-hit chain of the fists (jab, cross, palm strike) with input buffering
##    and a short window to continue it;
##  * soft aim: attacks turn toward the nearest enemy in front, so touch
##    play does not need precise facing;
##  * lock-on (optional) that the camera follows;
##  * receiving hits: dodge-roll invulnerability, "perfect dodge" reward,
##    stagger, knockback and being downed.
##
## Damage numbers and geometry come from CombatResolver so the same rules
## can be checked by a server later.

signal attacked(index: int)
signal landed_hit(target: Node3D, hit: Hit)
signal hurt(hit: Hit)
signal perfect_dodge
signal downed
signal lock_changed(target: Node3D)
signal parried(attacker: Node3D)
signal blocked(hit: Hit)
signal guard_broken

const COMBATANT_GROUP := &"combatant"
const ATTACKS := [
	{"anim": &"Punch_Jab", "speed": 1.7, "hit_t": 0.16, "end_t": 0.36, "damage": 10.0, "reach": 1.4, "arc": 110.0, "knockback": 2.0, "stagger": 0.35, "lunge": 3.2, "kind": Hit.Kind.LIGHT},
	{"anim": &"Punch_Cross", "speed": 1.6, "hit_t": 0.2, "end_t": 0.4, "damage": 12.0, "reach": 1.45, "arc": 110.0, "knockback": 2.5, "stagger": 0.4, "lunge": 3.6, "kind": Hit.Kind.LIGHT},
	{"anim": &"Spell_Simple_Shoot", "speed": 1.1, "hit_t": 0.22, "end_t": 0.55, "damage": 22.0, "reach": 2.1, "arc": 80.0, "knockback": 9.0, "stagger": 0.9, "lunge": 2.0, "kind": Hit.Kind.HEAVY},
]
## Released after holding the strike; its damage grows with the hold.
const CHARGED := {"anim": &"Spell_Simple_Shoot", "speed": 1.0, "hit_t": 0.26, "end_t": 0.6, "damage": 30.0, "reach": 2.3, "arc": 90.0, "knockback": 11.0, "stagger": 1.1, "lunge": 3.0, "kind": Hit.Kind.HEAVY}
const AIR := {"anim": &"Punch_Cross", "speed": 2.2, "hit_t": 0.16, "end_t": 0.36, "damage": 14.0, "reach": 2.1, "arc": 160.0, "knockback": 3.0, "stagger": 0.45, "lunge": 2.0, "kind": Hit.Kind.LIGHT}
const PLUNGE := {"anim": &"Spell_Simple_Shoot", "speed": 1.0, "hit_t": 0.0, "end_t": 0.35, "damage": 28.0, "reach": 2.8, "arc": 360.0, "knockback": 9.0, "stagger": 1.0, "lunge": 0.0, "kind": Hit.Kind.HEAVY, "plunge": true}
const CHAIN_WINDOW := 0.35        # after an attack ends, time to continue the chain
const BUFFER_TIME := 0.3          # an early press is remembered this long
const SOFT_AIM_RANGE := 3.5
const SOFT_AIM_ARC := 120.0
const LOCK_RANGE := 14.0
const IFRAME_TIME := 0.32         # first part of a dodge roll ignores hits
const PERFECT_WINDOW := 0.22      # dodge started this close before a hit
const HURT_IFRAMES := 0.5         # brief mercy after being hit
const CHARGE_MIN := 0.25          # held this long after a swing: a charged strike
const CHARGE_FULL := 1.0          # full charge
const AIR_STRIKES := 2            # aerial strikes per jump before the plunge
const PLUNGE_SPEED := 18.0
const PARRY_WINDOW := 0.18        # guard raised this close before a hit
const PARRY_STUN := 1.3
const FLUTTER := 0.28              # a shield lowered less than this ago only stops the next blow; it turns none
const GUARD_ARC := 150.0          # degrees in front that the guard covers
const BLOCK_CHIP := 0.2           # fraction of a blocked hit that still lands
const BLOCK_STAMINA := 0.9        # stamina per point of blocked damage
const REBOUND := 0.42             # held up by an enemy's shield
const GUARD_MOVE := 0.4           # movement speed while guarding

var player: Player
var combo_index := -1             # attack playing, -1 = none
var lock_target: Node3D
var _t := 0.0
var _hit_done := false
var _buffered := 0.0
var _chain_left := 0.0
var _next_index := 0
var _since_dodge := 99.0
var _mercy := 0.0
var _aim := Vector3.FORWARD
## Fraction of incoming damage ignored (a vest).
var armor := 0.0:
	set(v):
		if not is_equal_approx(v, armor):
			armor = v
			if player and not player.is_queued_for_deletion():
				Events.player_armor_changed.emit(clampf(armor, 0.0, 0.6))
## The move being played (a chain step, charged, air or plunge strike).
var _move := {}
var _move_kind := ""
var attack_held := false
var charging := false
var charge := 0.0
var _air_count := 0
var guarding := false
var _since_guard := 99.0
var _since_down := 99.0
var _guard_fx: GuardDisc
## What is in the hands (Blade): {} is the bare fists. PlayerArms sets it.
var arms := {}


func _ready() -> void:
	player = get_parent() as Player


static func candidates_for(tree: SceneTree, team: StringName) -> Array:
	var out: Array = []
	for n in tree.get_nodes_in_group(COMBATANT_GROUP):
		if n.get(&"team") == team or not n.call(&"is_alive") or not (n as Node).can_process():
			continue
		var c: Dictionary = n.call(&"combat_candidate")
		c["id"] = n
		out.append(c)
	return out


## The blows of the chain, with what is in the hands.
func chain() -> Array:
	return arms.get("chain", ATTACKS)


func is_attacking() -> bool:
	return combo_index >= 0 or charging


func is_invulnerable() -> bool:
	return _mercy > 0.0 or (player.is_dodging() and _since_dodge < IFRAME_TIME)


## Called by Player when a dodge starts.
func on_dodge() -> void:
	_since_dodge = 0.0
	cancel_attack()
	set_guard(false)


func request_attack() -> void:
	if not player.input_enabled or player.stats.is_down() or player.traversal.busy():
		return
	if charging:   # a fresh press means the button was let go: keep the chain going
		charging = false
	attack_held = true
	_buffered = BUFFER_TIME


## The attack button was let go: release a charged strike if one is ready.
func release_attack() -> void:
	attack_held = false
	if charging:
		charging = false
		if charge >= CHARGE_MIN and player.is_on_floor() and not player.stats.is_down():
			_begin(arms.get("charged", CHARGED), "charged", 0)


func cancel_attack() -> void:
	combo_index = -1
	_move_kind = ""
	_buffered = 0.0
	charging = false
	charge = 0.0


## Damage multiplier of a charged strike: 1.0 at the minimum hold, 1.8 at
## full charge.
static func charge_multiplier(held: float) -> float:
	var k := clampf((held - CHARGE_MIN) / (CHARGE_FULL - CHARGE_MIN), 0.0, 1.0)
	return lerpf(1.0, 1.8, k)


func _try_start() -> void:
	if player.is_dodging() or guarding or charging or _winded():
		return
	if not player.is_on_floor():
		_try_air()
		return
	var idx := _next_index if _chain_left > 0.0 else 0
	if combo_index >= 0:
		if _move_kind != "chain" or _t < float(_move.end_t):
			return   # still swinging: keep the buffer
		idx = (combo_index + 1) % chain().size()
	idx = idx % chain().size()
	_start(idx)


func _try_air() -> void:
	if combo_index >= 0:
		return
	_buffered = 0.0
	if _air_count < AIR_STRIKES:
		_air_count += 1
		player.velocity.y = maxf(player.velocity.y, 2.2)   # hang for a moment
		_begin(arms.get("air", AIR), "air", 0)
	elif arms.is_empty() and _move_kind != "plunge":
		player.velocity = Vector3(0, -PLUNGE_SPEED, 0)
		_begin(PLUNGE, "plunge", 0)


func _start(idx: int) -> void:
	_begin(chain()[idx], "chain", idx)


func _begin(a: Dictionary, kind: String, idx: int) -> void:
	_buffered = 0.0
	combo_index = idx
	_move = a
	_move_kind = kind
	_t = 0.0
	_hit_done = false
	if a.has("cost"):
		player.stats.drain_stamina(a.cost)
	var cands := candidates_for(get_tree(), player.team if player else &"player")
	var facing := player.facing
	if lock_target and is_instance_valid(lock_target):
		var to := lock_target.global_position - player.global_position
		to.y = 0.0
		if to.length() > 0.05:
			facing = to.normalized()
	else:
		var wish := player.wish_direction()
		if wish.length() > 0.3:
			facing = wish.normalized()
		# Aim assist scales the soft-aim cone; 0 turns it off entirely.
		var assist: float = Settings.get_value("gameplay/aim_assist")
		if assist > 0.01:
			facing = CombatResolver.soft_aim(player.global_position, facing, SOFT_AIM_RANGE, SOFT_AIM_ARC * assist, cands)
	_aim = facing
	player.facing = facing
	player.velocity = Vector3(facing.x * a.lunge, player.velocity.y, facing.z * a.lunge)
	player.lock_movement(a.end_t if kind != "plunge" else 1.5)
	if kind == "charged":
		Sfx.play_at(&"whoosh_0", player.global_position + Vector3.UP, -2.0, 0.7)
	player.animator.play_action(a.anim, a.speed)
	Sfx.play_at(&"whoosh_%d" % (idx % 2), player.global_position + Vector3.UP, -6.0, randf_range(0.95, 1.1))
	attacked.emit(idx)


func _resolve_hit() -> void:
	_hit_done = true
	var a: Dictionary = _move
	var origin := player.global_position
	var fx_parent: Node = get_tree().current_scene if get_tree().current_scene else player.get_parent()
	var cands := candidates_for(get_tree(), player.team if player else &"player")
	var hits := CombatResolver.radius_targets(origin, a.reach, cands) if a.get("plunge", false) \
		else CombatResolver.cone_targets(origin, _aim, a.reach, a.arc, cands)
	if a.get("plunge", false):
		VFX.dust(fx_parent, origin, 1.0, Color(0.5, 0.46, 0.38))
		Sfx.play_at(&"slam", origin, -2.0)
		Events.haptic_requested.emit("heavy")
	for h: Dictionary in hits:
		var target := h.id as Node3D
		if not _line_of_sight(origin, target.global_position):
			continue
		var hit := strike_hit(a, target, origin)
		if target.call(&"take_hit", hit):
			landed_hit.emit(target, hit)
		if a.kind == Hit.Kind.LIGHT:
			break   # a light blow strikes one target


## The hit one strike deals to `target`.
func strike_hit(a: Dictionary, target: Node3D, origin: Vector3) -> Hit:
	var dmg: float = a.damage
	if a == _move and _move_kind == "charged":
		dmg *= charge_multiplier(charge)
	var to := target.global_position - origin
	to.y = 0.0
	var hit := Hit.make(dmg, a.kind, player, to.normalized() * a.knockback, a.stagger)
	hit.point = target.global_position + Vector3.UP * 1.1 - to.normalized() * 0.3
	return hit


func _line_of_sight(from: Vector3, to: Vector3) -> bool:
	var q := PhysicsRayQueryParameters3D.create(from + Vector3.UP * 1.1, to + Vector3.UP * 1.1, 1)
	return player.get_world_3d().direct_space_state.intersect_ray(q).is_empty()


func _physics_process(delta: float) -> void:
	_since_dodge += delta
	_mercy = maxf(0.0, _mercy - delta)
	_buffered = maxf(0.0, _buffered - delta)
	_chain_left = maxf(0.0, _chain_left - delta)
	_since_guard += delta
	_since_down += delta
	if player.is_on_floor() and _move_kind != "plunge":
		_air_count = 0
	if combo_index >= 0:
		_t += delta
		_update_move(delta)
	elif charging:
		_update_charge(delta)
	if _buffered > 0.0:
		_try_start()
	_update_lock()
	_update_guard_fx()


func _update_move(_delta: float) -> void:
	var a := _move
	if _move_kind == "plunge":
		player.velocity.y = minf(player.velocity.y, -PLUNGE_SPEED * 0.5)
		if not _hit_done and (player.is_on_floor() or _t > 1.4):
			_resolve_hit()
			_t = 0.0
			_move_kind = "plunge_land"
			player.lock_movement(float(a.end_t))
		return
	if not _hit_done and _t >= a.hit_t:
		_resolve_hit()
	if _t >= a.end_t:
		if _move_kind == "chain":
			var n := chain().size()
			_next_index = (combo_index + 1) % n        # after the last, the first
			_chain_left = CHAIN_WINDOW if combo_index < n - 1 else 0.0
		else:
			_next_index = 0
			_chain_left = 0.0
		var was_chain := _move_kind == "chain"
		combo_index = -1
		_move_kind = ""
		# Still holding attack after a swing on the ground: start charging.
		if was_chain and attack_held and player.is_on_floor() and _buffered <= 0.0 and player.input_enabled:
			_start_charge()


func _start_charge() -> void:
	if _winded():
		return
	charging = true
	charge = 0.0
	if arms.has("raise"):
		player.animator.play_action(arms.raise, 1.4)


## Out of breath: a blade weighs what it weighs. Fists never tire.
func _winded() -> bool:
	return not arms.is_empty() and player.stats.exhausted


## A shield stopped the blow: the arm is thrown back, open for a moment.
func rebound() -> void:
	cancel_attack()
	_chain_left = 0.0
	player.lock_movement(REBOUND)
	player.animator.play_action(&"Hit_Chest", 1.3)


func _update_charge(delta: float) -> void:
	if player.stats.is_down() or not player.is_on_floor():
		charging = false
		return
	charge = minf(CHARGE_FULL, charge + delta)
	player.lock_movement(0.1)


# --------------------------------------------------------------------------
# guard and parry

func set_guard(on: bool) -> void:
	if on == guarding:
		return
	if on:
		if player.stats.is_down() or player.is_dodging() or not player.input_enabled:
			return
		cancel_attack()
		guarding = true
		# with a shield on the arm, tapping the button turns nothing: it has to be
		# down for a moment, and go up as the blow falls
		_since_guard = 0.0 if arms.is_empty() or _since_down > FLUTTER else 99.0
		if arms.is_empty():
			player.animator.play_action(&"Spell_Simple_Idle", 1.0)
		else:
			player.animator.play_upper(arms.guard, 1.0)
	else:
		guarding = false
		_since_down = 0.0
		if not arms.is_empty():
			player.animator.stop_upper()


## How much of normal speed the player keeps (guarding slows movement).
func move_factor() -> float:
	return GUARD_MOVE if guarding else 1.0


func _update_guard_fx() -> void:
	if _guard_fx:
		_guard_fx.visible = false
	if not guarding or not arms.is_empty():      # a shield is seen
		return
	if _guard_fx == null:
		_guard_fx = GuardDisc.new()
		player.add_child(_guard_fx)
	_guard_fx.hold(player, _since_guard < PARRY_WINDOW)


# --------------------------------------------------------------------------
# lock-on

func toggle_lock(view_dir: Vector3) -> void:
	if lock_target:
		set_lock(null)
		return
	var cands := candidates_for(get_tree(), player.team if player else &"player")
	var i := CombatResolver.pick_lock_target(player.global_position, view_dir, LOCK_RANGE, cands)
	if i >= 0:
		set_lock(cands[i].id)
	else:
		Events.toast_requested.emit("No target in view")


func set_lock(t: Node3D) -> void:
	if t == lock_target:
		return
	lock_target = t
	if t:
		Sfx.play_ui(&"lock_on", -6.0)
	lock_changed.emit(t)


func _update_lock() -> void:
	if lock_target == null:
		return
	if not is_instance_valid(lock_target) or not lock_target.call(&"is_alive") or not lock_target.can_process() \
			or lock_target.global_position.distance_to(player.global_position) > LOCK_RANGE + 4.0:
		set_lock(null)


# --------------------------------------------------------------------------
# being hit

## Returns true if the hit landed.
func take_hit(hit: Hit) -> bool:
	if player.stats.is_down():
		return false
	if player.is_dodging() and _since_dodge < IFRAME_TIME:
		if _since_dodge < PERFECT_WINDOW:
			_on_perfect_dodge()
		return false
	if _mercy > 0.0:
		return false
	if guarding and hit.gun != "ball":     # a lead ball goes through hide
		var g := _guard(hit)
		if g >= 0.0:
			return g > 0.0
	player.stats.damage(player.saddle.shield(hit.amount) * (1.0 - clampf(armor, 0.0, 0.6)), true)
	if hit.ranged and player.firearm.gun_first and not player.stats.is_down():
		# a bullet in a firefight: it hurts and jolts, but never holds the
		# player still or takes the rifle down
		_mercy = 0.12
		player.flinch.kick(HitFlinch.push_of(hit, player), atan2(player.facing.x, player.facing.z), HitFlinch.LIGHT * 0.8)
		var hold := RojanKit.hold_of(player.model)
		if hold:
			hold.struck(HitFlinch.push_of(hit, player), hit.point, hit.crit or hit.amount > 30.0)
		Sfx.play_at(&"player_hurt", player.global_position + Vector3.UP, -4.0)
		Events.haptic_requested.emit("heavy")
		Events.camera_shake_requested.emit(clampf(hit.amount / 60.0, 0.15, 0.6))
		hurt.emit(hit)
		return true
	_mercy = HURT_IFRAMES
	cancel_attack()
	player.lock_movement(hit.stagger)
	var kb := hit.knockback
	player.velocity = Vector3(kb.x, player.velocity.y + (2.5 if hit.kind == Hit.Kind.HEAVY else 0.0), kb.z)
	player.flinch.kick(HitFlinch.push_of(hit, player), atan2(player.facing.x, player.facing.z), HitFlinch.peak_for(hit.kind))
	player.animator.play_action(&"Hit_Chest" if randf() < 0.5 else &"Hit_Head", 1.3)
	Sfx.play_at(&"player_hurt", player.global_position + Vector3.UP)
	Events.haptic_requested.emit("heavy")
	hurt.emit(hit)
	if player.stats.is_down():
		set_lock(null)
		downed.emit()
	return true


func _on_perfect_dodge() -> void:
	_since_dodge = 99.0   # once per roll
	Sfx.play_ui(&"perfect_dodge")
	Events.haptic_requested.emit("medium")
	perfect_dodge.emit()


## Resolves a hit against a raised guard. Returns -1 when the guard does
## not apply (hit from behind or guard broken), 0 when parried (no hit), 1
## when blocked (chip damage only).
func _guard(hit: Hit) -> float:
	var from := hit.source.global_position if is_instance_valid(hit.source) else hit.point
	var out := CombatResolver.guard_outcome(player.facing, from - player.global_position, _since_guard,
		float(arms.get("parry", PARRY_WINDOW)), player.stats.stamina, hit.amount, hit.kind == Hit.Kind.HEAVY, 1.0)
	var at := player.global_position + Vector3.UP * 1.1 + player.facing * 0.6
	match out.result:
		"parry":
			_since_guard = 99.0
			_mercy = 0.3
			if is_instance_valid(hit.source) and hit.source.get(&"status") is Dictionary:
				var st: Dictionary = hit.source.get(&"status")
				st["stun"] = maxf(float(st.get("stun", 0.0)), PARRY_STUN)
			PlayerArms.turned(player, at, true)
			Events.haptic_requested.emit("medium")
			parried.emit(hit.source)
			return 0.0
		"block":
			player.stats.drain_stamina(float(out.stamina))
			player.stats.damage(float(out.damage) * (1.0 - clampf(armor, 0.0, 0.6)))     # what a guard lets through never kills
			_mercy = 0.2
			var push := player.global_position - from
			push.y = 0.0
			player.velocity += push.normalized() * 2.5
			PlayerArms.turned(player, at, false)
			Events.haptic_requested.emit("light")
			blocked.emit(hit)
			return 1.0
		"break":
			player.stats.drain_stamina(player.stats.stamina + 1.0)
			guarding = false
			guard_broken.emit()
			Sfx.play_at(&"sword_hit", at, 0.0, 0.6)
			return -1.0
	return -1.0
