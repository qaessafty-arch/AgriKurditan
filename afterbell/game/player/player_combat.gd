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
signal parried(attacker: Node3D)
signal blocked(hit: Hit)
signal guard_broken

const COMBATANT_GROUP := &"combatant"
const ATTACKS := [
	{"anim": &"Punch_Jab", "speed": 1.7, "hit_t": 0.16, "end_t": 0.36, "damage": 10.0, "reach": 1.4, "arc": 110.0, "knockback": 2.0, "stagger": 0.35, "lunge": 3.2, "kind": Hit.Kind.LIGHT},
	{"anim": &"Punch_Cross", "speed": 1.6, "hit_t": 0.2, "end_t": 0.4, "damage": 12.0, "reach": 1.45, "arc": 110.0, "knockback": 2.5, "stagger": 0.4, "lunge": 3.6, "kind": Hit.Kind.LIGHT},
	{"anim": &"Spell_Simple_Shoot", "speed": 1.1, "hit_t": 0.22, "end_t": 0.55, "damage": 22.0, "reach": 2.1, "arc": 80.0, "knockback": 9.0, "stagger": 0.9, "lunge": 2.0, "kind": Hit.Kind.HEAVY},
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
const CHARGE_MIN := 0.25          # held this long after a swing: a charged strike
const CHARGE_FULL := 1.0          # full charge
const AIR_STRIKES := 2            # aerial strikes per jump before the plunge
const PLUNGE_SPEED := 18.0
const PARRY_WINDOW := 0.18        # guard raised this close before a hit
const PARRY_STUN := 1.3
const PARRY_ENERGY := 12.0
const GUARD_ARC := 150.0          # degrees in front that the guard covers
const BLOCK_CHIP := 0.2           # fraction of a blocked hit that still lands
const BLOCK_STAMINA := 0.9        # stamina per point of blocked damage
const GUARD_MOVE := 0.4           # movement speed while guarding
const STAFF_ENERGY_PER_HIT := 2.0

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
var armor := 0.0:
	set(v):
		if not is_equal_approx(v, armor):
			armor = v
			if player and not player.is_queued_for_deletion():
				Events.player_armor_changed.emit(clampf(armor, 0.0, 0.6))
var iframe_bonus := 0.0
## The move being played (a chain step, charged, air or plunge strike).
var _move := {}
var _move_kind := ""
var attack_held := false
var charging := false
var charge := 0.0
var _air_count := 0
var guarding := false
var _since_guard := 99.0
var _guard_fx: MeshInstance3D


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


## The active chain: fists until Wren has a blade, then the blade's family
## moveset, plus the Fourth Verse finisher when learned.
func chain() -> Array:
	if _weapon() == "":
		return ATTACKS
	var c := WeaponFamily.chain(family())
	if Campaign.stat("fourth_strike") > 0.0:
		c.append(WeaponFamily.finisher())
	return c


func chain_length() -> int:
	return chain().size()


func family() -> String:
	return Arsenal.family(_weapon())


func _weapon() -> String:
	return Campaign.weapon if player.sword != null else ""


func _attack_speed() -> float:
	var style := float(ArtStyle.rule("attack_speed"))
	if _weapon() == "":
		return style
	return float(Arsenal.weapon(_weapon()).get("speed", 1.0)) * (1.0 + Campaign.stat("attack_speed")) * style


func is_attacking() -> bool:
	return combo_index >= 0 or charging


func is_invulnerable() -> bool:
	return _mercy > 0.0 or (player.is_dodging() and _since_dodge < IFRAME_TIME + iframe_bonus)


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
		_end_charge_fx()
	attack_held = true
	_buffered = BUFFER_TIME


## The attack button was let go: release a charged strike if one is ready.
func release_attack() -> void:
	attack_held = false
	if charging:
		charging = false
		if charge >= CHARGE_MIN and player.is_on_floor() and not player.stats.is_down():
			_begin(WeaponFamily.charged(family()), "charged", 0)
		else:
			_end_charge_fx()


## The swing trail, tied to the sword (made on the first bladed swing).
var trail: BladeTrail


func _trail_start() -> void:
	if player.sword == null:
		return
	if trail == null:
		trail = BladeTrail.new()
		trail.name = "BladeTrail"
		trail.base_at = player.sword.base_position
		trail.tip_at = player.sword.tip_position
		player.add_child(trail)
	trail.start(Color(1.0, 0.5, 0.2) if brand_time > 0.0 else Arsenal.weapon_color(_weapon()))


func _trail_stop() -> void:
	if trail:
		trail.stop()


func cancel_attack() -> void:
	_trail_stop()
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
	if player.is_dodging() or guarding or charging:
		return
	if not player.is_on_floor():
		_try_air()
		return
	var idx := _next_index if _chain_left > 0.0 else 0
	if combo_index >= 0:
		if _move_kind != "chain" or _t < float(_move.end_t) / _attack_speed():
			return   # still swinging: keep the buffer
		idx = (combo_index + 1) % chain_length()
	idx = idx % chain_length()
	_start(idx)


func _try_air() -> void:
	if combo_index >= 0:
		return
	_buffered = 0.0
	if _air_count < AIR_STRIKES:
		_air_count += 1
		player.velocity.y = maxf(player.velocity.y, 2.2)   # hang for a moment
		_begin(WeaponFamily.air(family()), "air", 0)
	elif _move_kind != "plunge":
		player.velocity = Vector3(0, -PLUNGE_SPEED, 0)
		_begin(WeaponFamily.plunge(family()), "plunge", 0)


func _start(idx: int) -> void:
	_begin(chain()[idx], "chain", idx)


func _begin(a: Dictionary, kind: String, idx: int) -> void:
	_buffered = 0.0
	combo_index = idx
	_move = a
	_move_kind = kind
	_t = 0.0
	_hit_done = false
	var spd := _attack_speed()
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
	player.lock_movement(a.end_t / spd if kind != "plunge" else 1.5)
	if kind == "charged":
		_end_charge_fx()
		Sfx.play_at(&"whoosh_0", player.global_position + Vector3.UP, -2.0, 0.7)
	player.animator.play_action(a.anim, a.speed * spd)
	if _weapon() != "":
		_trail_start()
		Sfx.play_at(&"sword_swing_%d" % (2 if a.kind == Hit.Kind.HEAVY else mini(idx, 1)), player.global_position + Vector3.UP, -4.0, randf_range(0.95, 1.08) * spd)
		player.sword.pulse_glow(7.0)
	else:
		Sfx.play_at(&"whoosh_%d" % (idx % 2), player.global_position + Vector3.UP, -6.0, randf_range(0.95, 1.1))
	attacked.emit(idx)


func _resolve_hit() -> void:
	_hit_done = true
	var a: Dictionary = _move
	var origin := player.global_position
	var wid := _weapon()
	var fx_parent: Node = get_tree().current_scene if get_tree().current_scene else player.get_parent()
	if wid != "" and (trail == null or not trail.active):
		_draw_slash(a, fx_parent)   # no blade to follow: the drawn arc
	var cands := candidates_for(get_tree(), player.team if player else &"player")
	var hits := CombatResolver.radius_targets(origin, a.reach, cands) if a.get("plunge", false) \
		else CombatResolver.cone_targets(origin, _aim, a.reach, a.arc, cands)
	if a.get("plunge", false):
		VFX.shockwave(fx_parent, origin, Arsenal.weapon_color(wid) if wid != "" else Color(0.6, 0.85, 1.0), a.reach, 0.4)
		Sfx.play_at(&"slam", origin, -2.0)
		Events.haptic_requested.emit("heavy")
		Reactions.blast(origin, a.reach + 0.8, 4.5)
	var struck: Array[Node3D] = []
	for h: Dictionary in hits:
		var target := h.id as Node3D
		if not _line_of_sight(origin, target.global_position):
			continue
		var hit := blade_hit(a, target, origin)
		if target.call(&"take_hit", hit):
			struck.append(target)
			landed_hit.emit(target, hit)
			if wid != "" and family() == "staff":
				player.stats.add_energy(STAFF_ENERGY_PER_HIT)
			if wid != "":
				VFX.impact(fx_parent, hit.point, Color(1.0, 0.6, 0.3) if hit.crit else Arsenal.weapon_color(wid), hit.crit or a.kind == Hit.Kind.HEAVY)
			if a.kind == Hit.Kind.HEAVY:
				Reactions.blast(target.global_position, 1.8, 0.0, 0.6)
		if a.kind == Hit.Kind.LIGHT and wid == "":
			break   # bare-handed light hits strike one target; blades cleave
	if not struck.is_empty() and wid != "":
		Sfx.play_at(&"sword_hit", struck[0].global_position + Vector3.UP, -2.0, randf_range(0.92, 1.1))
		if (combo_index >= 2 or _move_kind in ["charged", "plunge"]) and _special(wid, "chain"):
			_chain_lightning(struck, fx_parent, a)
	if a.kind == Hit.Kind.HEAVY and wid == "":
		VFX.burst(fx_parent, origin + _aim * 1.2 + Vector3.UP * 1.1, Color(0.6, 0.85, 1.0), 24, 4.0, 0.35)


## Builds the hit one blade (or fist) strike deals to `target`, with every
## modifier: weapon, skills, crit, execute, Warbrand and weapon specials.
func blade_hit(a: Dictionary, target: Node3D, origin: Vector3) -> Hit:
	var wid := _weapon()
	var dmg: float = a.damage
	if a == _move and _move_kind == "charged":
		dmg *= charge_multiplier(charge)
	var status := {}
	var crit := false
	if wid != "":
		dmg *= float(Arsenal.weapon(wid).get("damage", 1.0)) * (1.0 + Campaign.stat("blade_damage"))
		if brand_time > 0.0:
			dmg *= 1.5
			status["burn"] = 3.0
		var crit_chance := Campaign.stat("crit_chance") + (0.25 if _special(wid, "crit") else 0.0) + float(ArtStyle.rule("crit", 0.0))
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
	dmg *= float(ArtStyle.rule("damage_out")) * player.stats.buff_value("damage")
	var hit := Hit.make(dmg, a.kind, player, to.normalized() * a.knockback * float(ArtStyle.rule("knockback")), a.stagger)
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
	for c: Dictionary in candidates_for(get_tree(), player.team if player else &"player"):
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
	_since_guard += delta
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
	var spd := _attack_speed()
	if _move_kind == "plunge":
		player.velocity.y = minf(player.velocity.y, -PLUNGE_SPEED * 0.5)
		if not _hit_done and (player.is_on_floor() or _t > 1.4):
			_resolve_hit()
			_t = 0.0
			_move_kind = "plunge_land"
			player.lock_movement(float(a.end_t))
		return
	if not _hit_done and _t >= a.hit_t / spd:
		_resolve_hit()
	if _t >= a.end_t / spd:
		_trail_stop()
		if _move_kind == "chain":
			var n := chain_length()
			_next_index = (combo_index + 1) % n
			_chain_left = CHAIN_WINDOW if combo_index < n - 1 else 0.0
			if combo_index == n - 1:
				_next_index = 0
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
	charging = true
	charge = 0.0


func _update_charge(delta: float) -> void:
	if player.stats.is_down() or not player.is_on_floor():
		charging = false
		_end_charge_fx()
		return
	var before := charge
	charge = minf(CHARGE_FULL, charge + delta)
	player.lock_movement(0.1)
	if player.sword:
		player.sword.pulse_glow(3.0 + 6.0 * charge / CHARGE_FULL)
	if before < CHARGE_FULL and charge >= CHARGE_FULL:
		var col := Arsenal.weapon_color(_weapon()) if _weapon() != "" else Color(0.6, 0.85, 1.0)
		var fx_parent: Node = get_tree().current_scene if get_tree().current_scene else player.get_parent()
		VFX.burst(fx_parent, player.global_position + Vector3.UP, col, 20, 2.5, 0.35)
		Sfx.play_ui(&"perfect_dodge", -8.0)


func _end_charge_fx() -> void:
	if player.sword:
		player.sword.pulse_glow(2.5)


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
		_since_guard = 0.0
		player.animator.play_action(&"Spell_Simple_Idle", 1.0)
	else:
		guarding = false


## How much of normal speed the player keeps (guarding slows movement).
func move_factor() -> float:
	return GUARD_MOVE if guarding else 1.0


func _update_guard_fx() -> void:
	if not guarding:
		if _guard_fx:
			_guard_fx.visible = false
		return
	if _guard_fx == null:
		_guard_fx = MeshInstance3D.new()
		var m := CylinderMesh.new()
		m.top_radius = 0.75
		m.bottom_radius = 0.75
		m.height = 0.04
		m.radial_segments = 24
		_guard_fx.mesh = m
		var mat := StandardMaterial3D.new()
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color = Color(0.55, 0.8, 1.0, 0.28)
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		_guard_fx.material_override = mat
		_guard_fx.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		player.add_child(_guard_fx)
	_guard_fx.visible = true
	_guard_fx.global_position = player.global_position + Vector3.UP * 1.0 + player.facing * 0.6
	_guard_fx.look_at(_guard_fx.global_position + player.facing, Vector3.UP)
	_guard_fx.rotate_object_local(Vector3.RIGHT, PI * 0.5)
	var mat := _guard_fx.material_override as StandardMaterial3D
	mat.albedo_color.a = 0.55 if _since_guard < PARRY_WINDOW + parry_bonus() else 0.28


func parry_bonus() -> float:
	return Campaign.stat("parry_window")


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
	if guarding:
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
	player.stats.add_energy(PERFECT_ENERGY)
	Sfx.play_ui(&"perfect_dodge")
	Events.haptic_requested.emit("medium")
	perfect_dodge.emit()


## Resolves a hit against a raised guard. Returns -1 when the guard does
## not apply (hit from behind or guard broken), 0 when parried (no hit), 1
## when blocked (chip damage only).
func _guard(hit: Hit) -> float:
	var from := hit.source.global_position if is_instance_valid(hit.source) else hit.point
	var out := CombatResolver.guard_outcome(player.facing, from - player.global_position, _since_guard,
		PARRY_WINDOW + parry_bonus(), player.stats.stamina, hit.amount, hit.kind == Hit.Kind.HEAVY,
		1.0 - clampf(Campaign.stat("guard_cost"), 0.0, 0.6))
	var fx_parent: Node = get_tree().current_scene if get_tree().current_scene else player.get_parent()
	var at := player.global_position + Vector3.UP * 1.1 + player.facing * 0.6
	match out.result:
		"parry":
			_since_guard = 99.0
			_mercy = 0.3
			player.stats.add_energy(PARRY_ENERGY)
			if is_instance_valid(hit.source) and hit.source.get(&"status") is Dictionary:
				var st: Dictionary = hit.source.get(&"status")
				st["stun"] = maxf(float(st.get("stun", 0.0)), PARRY_STUN)
			VFX.burst(fx_parent, at, Color(1.0, 0.95, 0.7), 30, 4.0, 0.4)
			VFX.shockwave(fx_parent, player.global_position, Color(1.0, 0.9, 0.6), 1.6, 0.3)
			Sfx.play_at(&"sword_hit", at, 0.0, 1.5)
			Events.haptic_requested.emit("medium")
			parried.emit(hit.source)
			return 0.0
		"block":
			player.stats.drain_stamina(float(out.stamina))
			player.stats.damage(float(out.damage) * (1.0 - clampf(armor, 0.0, 0.6)), true)
			_mercy = 0.2
			var push := player.global_position - from
			push.y = 0.0
			player.velocity += push.normalized() * 2.5
			VFX.burst(fx_parent, at, Color(0.6, 0.85, 1.0), 12, 2.5, 0.25)
			Sfx.play_at(&"sword_hit", at, -4.0, 0.8)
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
