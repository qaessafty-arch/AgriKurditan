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
## With a blade: two quick cuts, a heavy overhead and (Fourth Verse) a
## spinning cleave. tilt/flip shape the slash arc drawn for each.
const SWORD_ATTACKS := [
	{"anim": &"Sword_Attack", "speed": 2.1, "hit_t": 0.2, "end_t": 0.42, "damage": 16.0, "reach": 2.2, "arc": 140.0, "knockback": 2.5, "stagger": 0.35, "lunge": 3.6, "kind": Hit.Kind.LIGHT, "tilt": 0.5, "flip": false},
	{"anim": &"Sword_Attack", "speed": 2.4, "hit_t": 0.18, "end_t": 0.4, "damage": 18.0, "reach": 2.2, "arc": 140.0, "knockback": 2.5, "stagger": 0.4, "lunge": 3.8, "kind": Hit.Kind.LIGHT, "tilt": -0.5, "flip": true},
	{"anim": &"Sword_Attack", "speed": 1.55, "hit_t": 0.3, "end_t": 0.6, "damage": 30.0, "reach": 2.5, "arc": 170.0, "knockback": 8.0, "stagger": 0.9, "lunge": 4.2, "kind": Hit.Kind.HEAVY, "tilt": 1.3, "flip": false},
	{"anim": &"Spell_Simple_Shoot", "speed": 1.15, "hit_t": 0.24, "end_t": 0.58, "damage": 38.0, "reach": 2.9, "arc": 360.0, "knockback": 10.0, "stagger": 1.0, "lunge": 1.5, "kind": Hit.Kind.HEAVY, "tilt": 0.0, "flip": false},
]
const CRIT_MULT := 2.0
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
## Power-driven modifiers (Warbrand).
var brand_time := 0.0
## Fraction of incoming damage ignored (Stone Skin).
var armor := 0.0
var iframe_bonus := 0.0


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


## The active chain: fists until Wren has a blade.
func chain() -> Array:
	return SWORD_ATTACKS if _weapon() != "" else ATTACKS


func chain_length() -> int:
	if _weapon() == "":
		return ATTACKS.size()
	return 4 if Campaign.stat("fourth_strike") > 0.0 else 3


func _weapon() -> String:
	return Campaign.weapon if player.sword != null else ""


func _attack_speed() -> float:
	if _weapon() == "":
		return 1.0
	return float(Arsenal.weapon(_weapon()).get("speed", 1.0)) * (1.0 + Campaign.stat("attack_speed"))


func is_attacking() -> bool:
	return combo_index >= 0


func is_invulnerable() -> bool:
	return _mercy > 0.0 or (player.is_dodging() and _since_dodge < IFRAME_TIME + iframe_bonus)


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
		var a: Dictionary = chain()[combo_index]
		if _t < a.end_t / _attack_speed():
			return   # still swinging: keep the buffer
		idx = (combo_index + 1) % chain_length()
	idx = idx % chain_length()
	_start(idx)


func _start(idx: int) -> void:
	_buffered = 0.0
	combo_index = idx
	_t = 0.0
	_hit_done = false
	var a: Dictionary = chain()[idx]
	var spd := _attack_speed()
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
	player.lock_movement(a.end_t / spd)
	player.animator.play_action(a.anim, a.speed * spd)
	if _weapon() != "":
		Sfx.play_at(&"sword_swing_%d" % mini(idx, 2), player.global_position + Vector3.UP, -4.0, randf_range(0.95, 1.08) * spd)
		player.sword.pulse_glow(7.0)
	else:
		Sfx.play_at(&"whoosh_%d" % (idx % 2), player.global_position + Vector3.UP, -6.0, randf_range(0.95, 1.1))
	attacked.emit(idx)


func _resolve_hit() -> void:
	_hit_done = true
	var a: Dictionary = chain()[combo_index]
	var origin := player.global_position
	var wid := _weapon()
	var fx_parent: Node = get_tree().current_scene if get_tree().current_scene else player.get_parent()
	if wid != "":
		_draw_slash(a, fx_parent)
	var hits := CombatResolver.cone_targets(origin, _aim, a.reach, a.arc, candidates_for(get_tree(), &"player"))
	var struck: Array[Node3D] = []
	for h: Dictionary in hits:
		var target := h.id as Node3D
		if not _line_of_sight(origin, target.global_position):
			continue
		var hit := blade_hit(a, target, origin)
		if target.call(&"take_hit", hit):
			struck.append(target)
			landed_hit.emit(target, hit)
			if wid != "":
				VFX.impact(fx_parent, hit.point, Color(1.0, 0.6, 0.3) if hit.crit else Arsenal.weapon_color(wid), hit.crit or a.kind == Hit.Kind.HEAVY)
		if a.kind == Hit.Kind.LIGHT and wid == "":
			break   # bare-handed light hits strike one target; blades cleave
	if not struck.is_empty() and wid != "":
		Sfx.play_at(&"sword_hit", struck[0].global_position + Vector3.UP, -2.0, randf_range(0.92, 1.1))
		if combo_index >= 2 and _special(wid, "chain"):
			_chain_lightning(struck, fx_parent, a)
	if a.kind == Hit.Kind.HEAVY and wid == "":
		VFX.burst(fx_parent, origin + _aim * 1.2 + Vector3.UP * 1.1, Color(0.6, 0.85, 1.0), 24, 4.0, 0.35)


## Builds the hit one blade (or fist) strike deals to `target`, with every
## modifier: weapon, skills, crit, execute, Warbrand and weapon specials.
func blade_hit(a: Dictionary, target: Node3D, origin: Vector3) -> Hit:
	var wid := _weapon()
	var dmg: float = a.damage
	var status := {}
	var crit := false
	if wid != "":
		dmg *= float(Arsenal.weapon(wid).get("damage", 1.0)) * (1.0 + Campaign.stat("blade_damage"))
		if brand_time > 0.0:
			dmg *= 1.5
			status["burn"] = 3.0
		var crit_chance := Campaign.stat("crit_chance") + (0.25 if _special(wid, "crit") else 0.0)
		if randf() < crit_chance:
			crit = true
			dmg *= CRIT_MULT
		if _special(wid, "burn"):
			status["burn"] = 3.0
		if _special(wid, "bleed"):
			status["bleed"] = 4.0
		var hf: float = target.call(&"health_fraction") if target.has_method(&"health_fraction") else 1.0
		if hf < 0.3:
			dmg *= 1.0 + Campaign.stat("execute")
	var to := target.global_position - origin
	to.y = 0.0
	var hit := Hit.make(dmg, a.kind, player, to.normalized() * a.knockback, a.stagger)
	hit.point = target.global_position + Vector3.UP * 1.1 - to.normalized() * 0.3
	hit.status = status
	hit.crit = crit
	return hit


static func _special(wid: String, kind: String) -> bool:
	var sp: String = Arsenal.weapon(wid).get("special", "")
	return sp == kind or sp == "all"


func _draw_slash(a: Dictionary, parent: Node) -> void:
	var col := Arsenal.weapon_color(_weapon())
	if brand_time > 0.0:
		col = Color(1.0, 0.5, 0.2)
	var origin := player.global_position + Vector3.UP * (1.0 if a.arc < 300.0 else 0.7)
	VFX.slash(parent, origin, _aim, col, a.reach, minf(a.arc, 330.0), a.tilt, a.flip, 0.22 / _attack_speed() + 0.08, 0.9)
	if a.arc >= 300.0:
		VFX.slash(parent, origin + Vector3.UP * 0.25, -_aim, col, a.reach, 330.0, 0.0, true, 0.3, 0.7)


func _chain_lightning(struck: Array[Node3D], parent: Node, a: Dictionary) -> void:
	var from := struck[0]
	var jumps := 0
	for c: Dictionary in candidates_for(get_tree(), &"player"):
		var n := c.id as Node3D
		if n in struck or n.global_position.distance_to(from.global_position) > 6.0:
			continue
		VFX.streak(parent, from.global_position, n.global_position, Color(0.5, 0.85, 1.0), 0.3)
		var hit := Hit.make(a.damage * 0.5, Hit.Kind.LIGHT, player, Vector3.ZERO, 0.4)
		hit.point = n.global_position + Vector3.UP
		hit.status = {"stun": 0.5}
		if n.call(&"take_hit", hit):
			landed_hit.emit(n, hit)
		jumps += 1
		if jumps >= 2:
			break
	if jumps > 0:
		Sfx.play_at(&"lightning", from.global_position, -6.0, 1.3)


func _line_of_sight(from: Vector3, to: Vector3) -> bool:
	var q := PhysicsRayQueryParameters3D.create(from + Vector3.UP * 1.1, to + Vector3.UP * 1.1, 1)
	return player.get_world_3d().direct_space_state.intersect_ray(q).is_empty()


func _physics_process(delta: float) -> void:
	_since_dodge += delta
	_mercy = maxf(0.0, _mercy - delta)
	_buffered = maxf(0.0, _buffered - delta)
	_chain_left = maxf(0.0, _chain_left - delta)
	brand_time = maxf(0.0, brand_time - delta)
	if combo_index >= 0:
		_t += delta
		var a: Dictionary = chain()[combo_index]
		var spd := _attack_speed()
		if not _hit_done and _t >= a.hit_t / spd:
			_resolve_hit()
		if _t >= a.end_t / spd:
			var n := chain_length()
			_next_index = (combo_index + 1) % n
			_chain_left = CHAIN_WINDOW if combo_index < n - 1 else 0.0
			if combo_index == n - 1:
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
	if player.is_dodging() and _since_dodge < IFRAME_TIME + iframe_bonus:
		if _since_dodge < PERFECT_WINDOW:
			_on_perfect_dodge()
		return false
	if _mercy > 0.0:
		return false
	if player.ward and player.ward.absorb(hit):
		_mercy = 0.25
		return true
	player.stats.damage(hit.amount * (1.0 - clampf(armor, 0.0, 0.6)), true)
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
	player.stats.add_energy(PERFECT_ENERGY)
	Sfx.play_ui(&"perfect_dodge")
	Events.haptic_requested.emit("medium")
	perfect_dodge.emit()
