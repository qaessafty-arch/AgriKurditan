class_name PlayerCombat
extends Node
## The player's side of combat:
##  * a three-hit chain (jab, cross, Veil palm strike) with input buffering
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

const COMBATANT_GROUP := &"combatant"
const ATTACKS := [
	{"anim": &"Punch_Jab", "speed": 1.7, "hit_t": 0.16, "end_t": 0.36, "damage": 10.0, "reach": 1.4, "arc": 110.0, "knockback": 2.0, "stagger": 0.35, "lunge": 3.2, "kind": Hit.Kind.LIGHT},
	{"anim": &"Punch_Cross", "speed": 1.6, "hit_t": 0.2, "end_t": 0.4, "damage": 12.0, "reach": 1.45, "arc": 110.0, "knockback": 2.5, "stagger": 0.4, "lunge": 3.6, "kind": Hit.Kind.LIGHT},
	{"anim": &"Spell_Simple_Shoot", "speed": 1.1, "hit_t": 0.22, "end_t": 0.55, "damage": 22.0, "reach": 2.1, "arc": 80.0, "knockback": 9.0, "stagger": 0.9, "lunge": 2.0, "kind": Hit.Kind.HEAVY},
]
const CHAIN_WINDOW := 0.35        # after an attack ends, time to continue the chain
const BUFFER_TIME := 0.3          # an early press is remembered this long
const SOFT_AIM_RANGE := 3.5
const SOFT_AIM_ARC := 120.0
const LOCK_RANGE := 14.0
const IFRAME_TIME := 0.32         # first part of a dodge roll ignores hits
const PERFECT_WINDOW := 0.22      # dodge started this close before a hit
const PERFECT_ENERGY := 15.0
const HURT_IFRAMES := 0.5         # brief mercy after being hit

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


func is_attacking() -> bool:
	return combo_index >= 0


func is_invulnerable() -> bool:
	return _mercy > 0.0 or (player.is_dodging() and _since_dodge < IFRAME_TIME)


## Called by Player when a dodge starts.
func on_dodge() -> void:
	_since_dodge = 0.0
	cancel_attack()


func request_attack() -> void:
	if not player.input_enabled or player.stats.is_down():
		return
	_buffered = BUFFER_TIME


func cancel_attack() -> void:
	combo_index = -1
	_buffered = 0.0


func _try_start() -> void:
	if not player.is_on_floor() or player.is_dodging():
		return
	var idx := _next_index if _chain_left > 0.0 else 0
	if combo_index >= 0:
		var a: Dictionary = ATTACKS[combo_index]
		if _t < a.end_t:
			return   # still swinging: keep the buffer
		idx = (combo_index + 1) % ATTACKS.size()
	_start(idx)


func _start(idx: int) -> void:
	_buffered = 0.0
	combo_index = idx
	_t = 0.0
	_hit_done = false
	var a: Dictionary = ATTACKS[idx]
	var cands := candidates_for(get_tree(), &"player")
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
	player.lock_movement(a.end_t)
	player.animator.play_action(a.anim, a.speed)
	Sfx.play_at(&"whoosh_%d" % (idx % 2), player.global_position + Vector3.UP, -6.0, randf_range(0.95, 1.1))
	attacked.emit(idx)


func _resolve_hit() -> void:
	_hit_done = true
	var a: Dictionary = ATTACKS[combo_index]
	var origin := player.global_position
	var hits := CombatResolver.cone_targets(origin, _aim, a.reach, a.arc, candidates_for(get_tree(), &"player"))
	var any := false
	for h: Dictionary in hits:
		var target := h.id as Node3D
		if not _line_of_sight(origin, target.global_position):
			continue
		var to := target.global_position - origin
		to.y = 0.0
		var hit := Hit.make(a.damage, a.kind, player, to.normalized() * a.knockback, a.stagger)
		hit.point = target.global_position + Vector3.UP * 1.1 - to.normalized() * 0.3
		if target.call(&"take_hit", hit):
			any = true
			landed_hit.emit(target, hit)
		if a.kind == Hit.Kind.LIGHT:
			break   # light hits strike one target; the palm strike cleaves
	if a.kind == Hit.Kind.HEAVY:
		VFX.burst(get_tree().current_scene if get_tree().current_scene else player.get_parent(), origin + _aim * 1.2 + Vector3.UP * 1.1, Color(0.6, 0.85, 1.0), 24, 4.0, 0.35)
	if not any:
		return


func _line_of_sight(from: Vector3, to: Vector3) -> bool:
	var q := PhysicsRayQueryParameters3D.create(from + Vector3.UP * 1.1, to + Vector3.UP * 1.1, 1)
	return player.get_world_3d().direct_space_state.intersect_ray(q).is_empty()


func _physics_process(delta: float) -> void:
	_since_dodge += delta
	_mercy = maxf(0.0, _mercy - delta)
	_buffered = maxf(0.0, _buffered - delta)
	_chain_left = maxf(0.0, _chain_left - delta)
	if combo_index >= 0:
		_t += delta
		var a: Dictionary = ATTACKS[combo_index]
		if not _hit_done and _t >= a.hit_t:
			_resolve_hit()
		if _t >= a.end_t:
			_next_index = (combo_index + 1) % ATTACKS.size()
			_chain_left = CHAIN_WINDOW if combo_index < ATTACKS.size() - 1 else 0.0
			if combo_index == ATTACKS.size() - 1:
				_next_index = 0
			combo_index = -1
	if _buffered > 0.0:
		_try_start()
	_update_lock()


# --------------------------------------------------------------------------
# lock-on

func toggle_lock(view_dir: Vector3) -> void:
	if lock_target:
		set_lock(null)
		return
	var cands := candidates_for(get_tree(), &"player")
	var i := CombatResolver.pick_lock_target(player.global_position, view_dir, LOCK_RANGE, cands)
	if i >= 0:
		set_lock(cands[i].id)
	else:
		Events.ability_failed.emit(&"lock", "no_target")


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
	player.stats.damage(hit.amount, true)
	_mercy = HURT_IFRAMES
	cancel_attack()
	player.lock_movement(hit.stagger)
	var kb := hit.knockback
	player.velocity = Vector3(kb.x, player.velocity.y + (2.5 if hit.kind == Hit.Kind.HEAVY else 0.0), kb.z)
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
	player.stats.energy = minf(PlayerStats.MAX_ENERGY, player.stats.energy + PERFECT_ENERGY)
	player.stats._emit()
	Sfx.play_ui(&"perfect_dodge")
	Events.haptic_requested.emit("medium")
	perfect_dodge.emit()
