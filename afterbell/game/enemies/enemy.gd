class_name Enemy
extends CharacterBody3D
## Enemies of the generated chapters. One script, six archetypes:
##   grunt     shadow-glass duellist; plain readable melee
##   caster    keeps its distance and throws bolts
##   brute     big and slow; telegraphed ground slam; ignores light hits
##   swarm     small, fast, weak, attacks without waiting for a turn
##   stalker   near-invisible until close, then lunges
##   sentinel  a rooted construct that fires volleys
## and three from the Kingdom of Ash (M2):
##   ash_hound      low, fast pack hunter; a quick snap and a leaping bite
##   cinder_knight  armoured, guards often, a sweeping cut and an overhead
##                  slam; light blows do not stagger it
##   ember_wisp     drifts at range and throws slow, homing embers
## Every attack has a windup the player can read (glow + sound, and a
## ground ring for area attacks). Status effects from the player's blade
## and powers: burn and bleed (damage over time), slow, root, stun.
## Enemy.time_scale slows every enemy and its bolts (Ink Stillness).

signal died(enemy: Enemy)
signal damaged(enemy: Enemy, hit: Hit)

enum State { IDLE, CHASE, ORBIT, WINDUP, STRIKE, RECOVER, STAGGER, DEAD, GUARD, PATROL, ALERT, RETREAT, RETURN }

## Out of combat (open regions): an enemy idles or walks its patrol, sees
## the player in a view cone with line of sight (or hears them close by),
## calls allies within CALL_RANGE, and chases. If the player breaks line of
## sight for LOSE_AFTER seconds or drags it past `leash` from home, it goes
## to where the player was last seen, searches, then walks home. Archetypes
## with "retreat" fall back once at low health toward an ally, then return
## to the fight. aggro() (locked arenas) skips all of this: it never gives up.
const LOSE_AFTER := 3.0
const SEARCH_TIME := 3.0
const RETREAT_AT := 0.3
const RETREAT_TIME := 2.2
const CALL_RANGE := 11.0
const PATROL_PACE := 0.45

const GRAVITY := 22.0
const ACCEL := 14.0
const ORBIT_RANGE := 3.2
const BURN_DPS := 7.0
const BLEED_DPS := 5.0

const ARCHETYPES := {
	"grunt": {"health": 70.0, "speed": 3.4, "scale": 1.05, "xp": 12, "poise": false, "token": true, "guard": 0.35,
		"attacks": [{"kind": "melee", "range": 1.8, "windup": 0.6, "hit_t": 0.14, "time": 0.45, "recover": 0.7, "damage": 14.0, "reach": 1.7, "arc": 90.0, "anim": &"Punch_Cross"}]},
	"caster": {"health": 55.0, "speed": 2.6, "scale": 1.0, "xp": 16, "poise": false, "token": true, "keep_away": 7.0, "retreat": true,
		"attacks": [{"kind": "bolt", "range": 11.0, "windup": 0.8, "hit_t": 0.1, "time": 0.4, "recover": 1.1, "damage": 12.0, "speed": 11.0, "anim": &"Spell_Simple_Shoot"}]},
	"brute": {"health": 220.0, "speed": 2.4, "scale": 1.5, "xp": 40, "poise": true, "token": true, "guard": 0.2,
		"attacks": [{"kind": "slam", "range": 2.6, "windup": 1.0, "hit_t": 0.12, "time": 0.6, "recover": 1.2, "damage": 26.0, "radius": 2.8, "anim": &"Punch_Cross"},
			{"kind": "melee", "range": 2.2, "windup": 0.55, "hit_t": 0.15, "time": 0.5, "recover": 0.9, "damage": 18.0, "reach": 2.3, "arc": 120.0, "anim": &"Punch_Jab"}]},
	"swarm": {"health": 28.0, "speed": 5.2, "scale": 0.72, "xp": 6, "poise": false, "token": false, "retreat": true,
		"attacks": [{"kind": "melee", "range": 1.3, "windup": 0.35, "hit_t": 0.1, "time": 0.3, "recover": 0.6, "damage": 7.0, "reach": 1.3, "arc": 100.0, "anim": &"Punch_Jab"}]},
	"stalker": {"health": 80.0, "speed": 4.2, "scale": 1.0, "xp": 20, "poise": false, "token": true, "cloak": true, "guard": 0.25, "retreat": true,
		"attacks": [{"kind": "lunge", "range": 5.5, "windup": 0.45, "hit_t": 0.0, "time": 0.45, "recover": 0.8, "damage": 18.0, "reach": 1.4, "speed": 13.0, "anim": &"Sword_Attack"}]},
	"sentinel": {"health": 140.0, "speed": 0.0, "scale": 1.0, "xp": 24, "poise": true, "token": false, "construct": true,
		"attacks": [{"kind": "volley", "range": 14.0, "windup": 0.9, "hit_t": 0.1, "time": 0.5, "recover": 1.6, "damage": 10.0, "speed": 10.0, "count": 3}]},
	"ash_hound": {"health": 48.0, "speed": 5.6, "scale": 0.82, "xp": 10, "poise": false, "token": true, "retreat": false,
		"attacks": [{"kind": "melee", "range": 1.4, "windup": 0.38, "hit_t": 0.1, "time": 0.32, "recover": 0.55, "damage": 9.0, "reach": 1.4, "arc": 80.0, "anim": &"Punch_Jab"},
			{"kind": "lunge", "range": 6.0, "windup": 0.5, "hit_t": 0.0, "time": 0.4, "recover": 0.9, "damage": 14.0, "reach": 1.3, "speed": 12.0, "anim": &"Sword_Attack"}]},
	"cinder_knight": {"health": 260.0, "speed": 2.7, "scale": 1.25, "xp": 45, "poise": true, "token": true, "guard": 0.5,
		"attacks": [{"kind": "melee", "range": 2.3, "windup": 0.7, "hit_t": 0.15, "time": 0.55, "recover": 0.9, "damage": 22.0, "reach": 2.4, "arc": 140.0, "anim": &"Sword_Attack"},
			{"kind": "slam", "range": 2.6, "windup": 1.1, "hit_t": 0.12, "time": 0.6, "recover": 1.3, "damage": 30.0, "radius": 3.0, "anim": &"Punch_Cross"}]},
	"ember_wisp": {"health": 40.0, "speed": 3.2, "scale": 0.78, "xp": 14, "poise": false, "token": true, "keep_away": 8.0, "retreat": true,
		"attacks": [{"kind": "bolt", "range": 12.0, "windup": 0.9, "hit_t": 0.1, "time": 0.4, "recover": 1.4, "damage": 11.0, "speed": 7.0, "homing": 1.6, "anim": &"Spell_Simple_Shoot"}]},
}

## Global enemy time scale (Ink Stillness). 1 = normal.
static var time_scale := 1.0
## Co-op (net/net_world.gd): on a client the region's enemies are puppets of
## the host's; a blow on one goes to the host through this hook.
static var net_hit_hook: Callable
var puppet := false
var net_id := 0
var _net_to := Vector3.ZERO

var archetype := "grunt"
var team: StringName = &"enemy"
var max_health := 70.0
var health := 70.0
var damage_mult := 1.0
var color := Color(0.62, 0.36, 1.0)
var xp := 12
var state := State.IDLE
var home := Vector3.ZERO
var facing := Vector3.BACK
var model: CharacterModel
## The physics death, while the body falls (Ragdoll.fall); null otherwise.
var ragdoll: Ragdoll
var animator: PlayerAnimator
var mat: ShaderMaterial
## Humanoid hollows: `mat` holds the look's parameters (flash, charge,
## dissolve, rim) and `_skins` are the per-texture materials drawn on the
## outfit, which `_sync_look` keeps in step. Constructs draw `mat` itself.
var _skins: Array[ShaderMaterial] = []
var _synced := {}
const SKIN_TINT := Color(0.3, 0.27, 0.4)
const SKIN_SHADER := preload("res://shaders/hollow_skin.gdshader")
var aggro_range := 12.0
var senses := EnemySenses.new()
var patrol: Array[Vector3] = []    ## patrol route (world points); empty = hold home
var leash := 28.0                  ## gives up past this far from home
var _patrol_i := 0
var _retreated := false
var _relentless := false           ## aggro(): locked arenas, never gives up
var _search_t := -1.0

## Guarding (milestone D). After a light hit, an enemy with a "guard"
## chance may raise a guard for GUARD_TIME: light hits from the front are
## blocked (chip damage, the attacker is pushed back) until GUARD_HP of the
## enemy's health has been soaked; a heavy hit, a Pulse or the soak running
## out breaks it into a long stagger. Hits from behind always land. A guard
## that holds ends in an immediate counter. -1 = the archetype's chance.
signal guarded(enemy: Enemy, hit: Hit)
signal guard_broken(enemy: Enemy)
const GUARD_TIME := 1.6
const GUARD_ARC := 150.0
const GUARD_CHIP := 0.12
const GUARD_HP := 0.3
const GUARD_BREAK_STUN := 1.4
const GUARD_COOLDOWN := 4.0
const GUARD_COLOR := Color(0.55, 0.85, 1.0)
var guard_chance := -1.0
var _guard_hp := 0.0
var _guard_cd := 0.0
var _guard_next := false
var _ward: MeshInstance3D
var _ward_mat: StandardMaterial3D
var status := {}                 # name -> seconds left
var _def := {}

var _atk := {}
var _t := 0.0
var _hit_done := false
var _knock := Vector3.ZERO
var _orbit_dir := 1.0
var _flash := 0.0
var _think := 0.0
var _dot_tick := 0.0
var _slam_at := Vector3.ZERO
var _construct: Node3D
## Directional lean on a blow (see HitFlinch), applied over the model.
var flinch := HitFlinch.new()
var _hv := Vector3.ZERO          # horizontal velocity before time_scale


## Body scale against a person (bosses are 2 to 4).
func scale_factor() -> float:
	return float(_def.get("scale", 1.0))


## Holds the enemy still (no AI, no physics) while it keeps breathing:
## its model and animation still play. For intros.
func hold(on: bool) -> void:
	process_mode = Node.PROCESS_MODE_DISABLED if on else Node.PROCESS_MODE_INHERIT
	for n: Node in [model, animator]:
		if n:
			n.process_mode = Node.PROCESS_MODE_PAUSABLE if on else Node.PROCESS_MODE_INHERIT


## Configure before adding to the tree.
func setup(p_archetype: String, difficulty: float, p_color: Color) -> Enemy:
	archetype = p_archetype if ARCHETYPES.has(p_archetype) else "grunt"
	_def = ARCHETYPES[archetype]
	max_health = float(_def.health) * difficulty * Difficulty.value("health")
	health = max_health
	damage_mult = (1.0 + (difficulty - 1.0) * 0.7) * Difficulty.value("damage")
	color = p_color
	xp = int(round(float(_def.xp) * (0.8 + difficulty * 0.2)))
	name = archetype.capitalize()
	return self


func _ready() -> void:
	if _def.is_empty():
		setup(archetype, 1.0, color)
	add_to_group(PlayerCombat.COMBATANT_GROUP)
	add_to_group(&"enemy")
	add_to_group(Reactions.GROUP)   # grass parts around them
	collision_layer = 4
	collision_mask = 1 | 2 | 4
	floor_snap_length = 0.35
	var s: float = _def.scale
	var shape := CapsuleShape3D.new()
	shape.radius = 0.32 * s
	shape.height = 1.8 * s
	var cs := CollisionShape3D.new()
	cs.shape = shape
	cs.position.y = 0.9 * s
	add_child(cs)
	mat = ShaderMaterial.new()
	mat.shader = load("res://shaders/hollow.gdshader")
	mat.set_shader_parameter("rim", color)
	mat.set_shader_parameter("base", color.darkened(0.93))
	mat.set_shader_parameter("charge_color", Color(1.0, 0.42, 0.25))
	if _def.get("construct", false):
		_build_construct()
	else:
		model = CharacterModel.new()
		model.name = "Model"
		model.outfit = "ranger"
		model.hood_up = true
		model.hair = ""
		model.scale = Vector3.ONE * s
		add_child(model)
		_skin_model()
		_make_ward()
		animator = PlayerAnimator.new()
		animator.name = "Animator"
		add_child(animator)
		animator.setup(model)
		if archetype == "caster":
			_add_orb()
	home = global_position
	_orbit_dir = 1.0 if randf() < 0.5 else -1.0
	if _def.get("cloak", false):
		mat.set_shader_parameter("dissolve", 0.55)


## The outfit's own textures, darkened and cooled so faces and gear read at
## fighting distance, with the rim, telegraph and dissolve in one pass
## (shaders/hollow_skin.gdshader). One material per distinct texture.
func _skin_model() -> void:
	var by_tex := {}
	for m in model.skeleton.get_children():
		if not m is MeshInstance3D:
			continue
		var mi := m as MeshInstance3D
		for i in mi.mesh.get_surface_count():
			var src := mi.get_active_material(i) as StandardMaterial3D
			var key: Variant = src.albedo_texture if src else null
			if not by_tex.has(key):
				var sk := ShaderMaterial.new()
				sk.shader = SKIN_SHADER
				sk.set_shader_parameter("has_tex", key != null)
				if key != null:
					sk.set_shader_parameter("albedo_tex", key)
				var t := SKIN_TINT * (src.albedo_color if src else Color.WHITE)
				sk.set_shader_parameter("tint", Color(t.r, t.g, t.b))
				by_tex[key] = sk
				_skins.append(sk)
			mi.set_surface_override_material(i, by_tex[key])
	for p in ["flash", "charge", "dissolve", "guard"]:
		mat.set_shader_parameter(p, 0.0)
	_sync_look()


## The guard's ward: a pale half-disc in front of the chest, shown only
## while guarding, that flares when it stops a blow.
func _make_ward() -> void:
	_ward = MeshInstance3D.new()
	_ward.name = "Ward"
	_ward.mesh = Telegraph._fan_mesh(deg_to_rad(80.0))
	_ward_mat = StandardMaterial3D.new()
	_ward_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_ward_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ward_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_ward_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_ward_mat.albedo_color = Color(GUARD_COLOR, 0.3)
	_ward.material_override = _ward_mat
	_ward.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ward.rotation.x = -PI * 0.5
	_ward.position = Vector3(0, 0.55, 0.42)
	_ward.scale = Vector3.ONE * 0.95
	_ward.visible = false
	model.add_child(_ward)


func _guard_chance() -> float:
	return guard_chance if guard_chance >= 0.0 else float(_def.get("guard", 0.0))


func is_guarding() -> bool:
	return state == State.GUARD


func _start_guard() -> void:
	_release_token()
	_enter(State.GUARD)
	_guard_hp = max_health * GUARD_HP
	_guard_cd = GUARD_COOLDOWN + GUARD_TIME
	mat.set_shader_parameter("guard", 1.0)
	if _ward:
		_ward.visible = true
		_ward_mat.albedo_color.a = 0.3
	if animator:
		animator.play_action(&"Spell_Simple_Idle", 0.7)
	Sfx.play_at(&"sword_hit", global_position + Vector3.UP * 1.2, -8.0, 0.6)


func _drop_guard() -> void:
	mat.set_shader_parameter("guard", 0.0)
	if _ward:
		_ward.visible = false


## A blow against a raised guard. Returns true when it was blocked.
func _try_block(hit: Hit) -> bool:
	var from := hit.source.global_position if is_instance_valid(hit.source) else hit.point
	var to := from - global_position
	to.y = 0.0
	var front := to.length() < 0.05 or rad_to_deg(Vector3(facing.x, 0, facing.z).angle_to(to)) <= GUARD_ARC * 0.5
	if not front:
		_drop_guard()
		return false   # from behind: lands as normal
	if hit.kind != Hit.Kind.LIGHT or hit.amount >= _guard_hp:
		_drop_guard()
		status["stun"] = maxf(float(status.get("stun", 0.0)), GUARD_BREAK_STUN)
		VFX.burst(get_parent(), global_position + Vector3.UP * 1.2 + facing * 0.5, GUARD_COLOR, 26, 4.0, 0.5)
		Sfx.play_at(&"sword_hit", global_position + Vector3.UP * 1.2, 2.0, 0.5)
		Events.camera_shake_requested.emit(0.25)
		guard_broken.emit(self)
		return false
	_guard_hp -= hit.amount
	var chip := hit.amount * GUARD_CHIP
	health = maxf(1.0, health - chip)
	Events.damage_number.emit(hit.point, chip, false, Color(0.6, 0.8, 1.0))
	if _ward:
		_ward_mat.albedo_color.a = 0.9
	VFX.burst(get_parent(), global_position + Vector3.UP * 1.2 + facing * 0.55, GUARD_COLOR, 10, 2.5, 0.25)
	Sfx.play_at(&"sword_hit", global_position + Vector3.UP * 1.2, -2.0, 0.75)
	_knock = -to.normalized() * 1.2
	if is_instance_valid(hit.source) and hit.source is CharacterBody3D:
		(hit.source as CharacterBody3D).velocity += to.normalized() * 3.5
	Events.haptic_requested.emit("light")
	guarded.emit(self, hit)
	return true


## Copies changed look parameters from `mat` to the outfit materials.
func _sync_look() -> void:
	if _skins.is_empty():
		return
	for p in ["flash", "charge", "dissolve", "rim", "base", "charge_color", "guard"]:
		var v: Variant = mat.get_shader_parameter(p)
		if v == null or _synced.get(p) == v:
			continue
		_synced[p] = v
		for sk in _skins:
			sk.set_shader_parameter(p, v)


func _build_construct() -> void:
	_construct = Node3D.new()
	add_child(_construct)
	var body := MeshInstance3D.new()
	var pm := PrismMesh.new()
	pm.size = Vector3(1.0, 2.2, 1.0)
	body.mesh = pm
	body.material_override = mat
	body.position.y = 1.4
	body.rotation.z = PI
	_construct.add_child(body)
	var base := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.5
	cm.bottom_radius = 0.7
	cm.height = 0.35
	base.mesh = cm
	base.material_override = mat
	base.position.y = 0.17
	_construct.add_child(base)
	var eye := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.16
	sm.height = 0.32
	eye.mesh = sm
	var em := StandardMaterial3D.new()
	em.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	em.albedo_color = color.lightened(0.5)
	eye.material_override = em
	eye.position = Vector3(0, 1.85, 0.42)
	_construct.add_child(eye)


func _add_orb() -> void:
	var orb := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.14
	sm.height = 0.28
	orb.mesh = sm
	var em := StandardMaterial3D.new()
	em.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	em.albedo_color = color.lightened(0.4)
	orb.material_override = em
	var att := BoneAttachment3D.new()
	att.bone_name = "hand_l"
	model.skeleton.add_child(att)
	att.add_child(orb)


# --- combatant interface ---------------------------------------------------

func is_alive() -> bool:
	return state != State.DEAD


func combat_candidate() -> Dictionary:
	return {"pos": global_position, "radius": 0.35 * float(_def.scale)}


func health_fraction() -> float:
	return health / max_health


func take_hit(hit: Hit) -> bool:
	if state == State.DEAD:
		return false
	if puppet:
		# the host decides; show the blow landing now so it feels immediate
		_flash = 1.0
		if net_hit_hook.is_valid():
			net_hit_hook.call(self, hit)
		return true
	var cheat_kill := Cheats.one_hit and Cheats.from_player(hit)
	if not cheat_kill and state == State.GUARD and _try_block(hit):
		return false
	if cheat_kill:
		hit.amount = maxf(hit.amount, health)
	health = maxf(0.0, health - hit.amount)
	_flash = 1.0
	Events.damage_number.emit(hit.point, hit.amount, hit.crit, Color(1.0, 0.85, 0.4) if hit.crit else Color.WHITE)
	for k in hit.status:
		status[k] = maxf(float(status.get(k, 0.0)), float(hit.status[k]))
	if _def.get("cloak", false):
		mat.set_shader_parameter("dissolve", 0.0)
	damaged.emit(self, hit)
	if health <= 0.0:
		_die(hit)
		return true
	_on_damaged(hit)
	return true


## Interrupts unless the enemy has poise and the hit is light.
func _on_damaged(hit: Hit) -> void:
	if hit.source and is_instance_valid(hit.source):
		var was_calm := is_calm() or state == State.ALERT
		senses.alert(hit.source.global_position)
		if was_calm:
			_call_allies(hit.source.global_position)
	var poised: bool = _def.get("poise", false) and hit.kind == Hit.Kind.LIGHT and float(status.get("stun", 0.0)) <= 0.0
	# every blow shows where it came from; a poised body barely sways
	flinch.kick(HitFlinch.push_of(hit, self), atan2(facing.x, facing.z),
		HitFlinch.peak_for(hit.kind, float(_def.scale)) * (0.45 if poised else 1.0))
	Sfx.play_at(&"hollow_hurt", global_position + Vector3.UP, -4.0, randf_range(0.9, 1.15) / sqrt(float(_def.scale)))
	var will_guard := hit.kind == Hit.Kind.LIGHT and state != State.GUARD and _guard_cd <= 0.0 \
		and float(status.get("stun", 0.0)) <= 0.0 and randf() < _guard_chance()
	if poised:
		if will_guard:
			_start_guard()
		return
	_guard_next = will_guard
	_release_token()
	_knock = HitFlinch.knock_for(hit, float(_def.scale))
	if hit.kind == Hit.Kind.HEAVY and is_on_floor() and float(_def.speed) > 0.0:
		velocity.y = HitFlinch.HEAVY_HOP / sqrt(float(_def.scale))
	_enter(State.STAGGER)
	_t = -maxf(hit.stagger, float(status.get("stun", 0.0)))
	if animator:
		animator.play_action(&"Hit_Chest" if hit.kind == Hit.Kind.LIGHT else &"Hit_Head", 1.4)


## Starts chasing right away (waves spawned into a locked arena).
func aggro() -> void:
	if state in [State.IDLE, State.PATROL, State.ALERT, State.RETURN]:
		_enter(State.CHASE)
	aggro_range = 60.0
	_relentless = true
	var t := _target()
	if t:
		senses.alert(t.global_position)


## Out-of-combat states: the enemy is not fighting anyone.
func is_calm() -> bool:
	return state in [State.IDLE, State.PATROL, State.RETURN]


## Wakes allies near this one (group coordination): they head for the
## same spot. Only calm or searching allies answer.
func _call_allies(at: Vector3) -> void:
	for n in get_tree().get_nodes_in_group(&"enemy"):
		var e := n as Enemy
		if e == null or e == self or not e.is_alive():
			continue
		if e.global_position.distance_to(global_position) > CALL_RANGE:
			continue
		if e.is_calm() or e.state == State.ALERT:
			e.senses.alert(at)
			e._enter(State.CHASE)


## Walks toward `p` at `pace` of full speed; returns the wish velocity and
## turns to face the way it goes.
func _walk_to(p: Vector3, pace: float, delta: float) -> Vector3:
	var to := p - global_position
	to.y = 0.0
	if to.length() < 0.05:
		return Vector3.ZERO
	facing = facing.slerp(to.normalized(), clampf(6.0 * delta, 0, 1)).normalized()
	return to.normalized() * _speed() * pace


func _home_dist() -> float:
	var d := global_position - home
	d.y = 0.0
	return d.length()


# --- AI ------------------------------------------------------------------

## Who to fight: a Mirror Double if there is one, else the player.
func _target() -> Node3D:
	for d in get_tree().get_nodes_in_group(&"decoy"):
		if (d as Node3D).global_position.distance_to(global_position) < 16.0 and d.call(&"is_alive"):
			return d
	var best: Node3D = null
	var bd := INF
	var p := get_tree().get_first_node_in_group(&"player") as Node3D
	if p and p.has_method(&"is_alive") and p.call(&"is_alive") and p.can_process():
		best = p
		bd = p.global_position.distance_squared_to(global_position)
	for r in get_tree().get_nodes_in_group(&"net_player"):
		var n := r as Node3D
		if n.call(&"is_alive") and n.global_position.distance_squared_to(global_position) < bd:
			best = n
			bd = n.global_position.distance_squared_to(global_position)
	return best


func _enter(s: State) -> void:
	if state == State.GUARD and s != State.GUARD:
		_drop_guard()
	state = s
	_t = 0.0
	_search_t = -1.0
	_hit_done = false
	mat.set_shader_parameter("charge", 0.0)


func _release_token() -> void:
	var d := CombatDirector.find(get_tree())
	if d:
		d.release_token(self)


func _request_token() -> bool:
	if not _def.get("token", true):
		return true
	var d := CombatDirector.find(get_tree())
	return d == null or d.request_token(self)


func _choose_attack(dist: float) -> Dictionary:
	var list: Array = _def.attacks
	var ok: Array = []
	for a: Dictionary in list:
		if dist <= float(a.range):
			ok.append(a)
	return ok[randi() % ok.size()] if not ok.is_empty() else {}


func _speed() -> float:
	var s: float = _def.speed
	if float(status.get("slow", 0.0)) > 0.0:
		s *= 0.5
	if float(status.get("root", 0.0)) > 0.0:
		s = 0.0
	return s


func _tick_status(delta: float) -> void:
	_dot_tick += delta
	var tick := _dot_tick >= 0.5
	if tick:
		_dot_tick = 0.0
	for k in status.keys():
		status[k] = float(status[k]) - delta
		if tick and k in ["burn", "bleed"]:
			var dps := BURN_DPS if k == "burn" else BLEED_DPS
			var amount := dps * 0.5
			health = maxf(0.0, health - amount)
			Events.damage_number.emit(global_position + Vector3.UP * 2.0, amount, false, Color(1.0, 0.55, 0.2) if k == "burn" else Color(0.9, 0.2, 0.25))
			VFX.burst(get_parent(), global_position + Vector3.UP * 1.2, Color(1.0, 0.5, 0.15) if k == "burn" else Color(0.7, 0.05, 0.1), 5, 1.5, 0.4)
			if health <= 0.0:
				var h := Hit.make(0.0, Hit.Kind.LIGHT, null)
				_die(h)
				return
		if float(status[k]) <= 0.0:
			status.erase(k)


func _physics_process(real_delta: float) -> void:
	var delta := real_delta * time_scale
	_flash = maxf(0.0, _flash - real_delta * 6.0)
	mat.set_shader_parameter("flash", _flash)
	if state == State.DEAD:
		_t += real_delta
		mat.set_shader_parameter("dissolve", clampf((_t - 0.7) / 1.4, 0.0, 1.0))
		velocity = velocity.move_toward(Vector3(0, velocity.y, 0), ACCEL * real_delta)
		if not is_on_floor():
			velocity.y -= GRAVITY * real_delta
		move_and_slide()
		_sync_look()
		return
	if puppet:
		_puppet_step(real_delta)
		return
	_t += delta
	_tick_status(delta)
	if state == State.DEAD:
		return
	if animator:
		animator.tree.set("parameters/action_speed/scale", time_scale)
	var tgt := _target()
	var to := Vector3.ZERO
	var dist := INF
	if tgt:
		to = tgt.global_position - global_position
		to.y = 0.0
		dist = to.length()
	var want := Vector3.ZERO
	var spd := _speed()
	_think -= delta
	_guard_cd = maxf(0.0, _guard_cd - delta)
	var stunned := float(status.get("stun", 0.0)) > 0.0
	if stunned and state not in [State.STAGGER]:
		_release_token()
		_enter(State.STAGGER)
		_t = -float(status.stun)
	senses.update(self, facing, tgt, aggro_range, delta)
	if state in [State.CHASE, State.ORBIT, State.RECOVER] and not _relentless and tgt:
		if bool(_def.get("retreat", false)) and not _retreated and health < max_health * RETREAT_AT:
			_retreated = true
			_release_token()
			_enter(State.RETREAT)
		elif senses.unseen_for > LOSE_AFTER or _home_dist() > leash:
			_release_token()
			_enter(State.ALERT)
	match state:
		State.IDLE, State.PATROL, State.RETURN:
			if tgt and (senses.sees or (_relentless and dist < aggro_range)):
				_enter(State.CHASE)
				_call_allies(tgt.global_position)
			elif state == State.RETURN:
				want = _walk_to(home, 0.6, delta)
				if _home_dist() < 1.0:
					_enter(State.IDLE)
			elif not patrol.is_empty():
				state = State.PATROL
				var p: Vector3 = patrol[_patrol_i % patrol.size()]
				want = _walk_to(p, PATROL_PACE, delta)
				var d := p - global_position
				d.y = 0.0
				if d.length() < 0.8:
					_patrol_i += 1
			elif _home_dist() > 1.5:
				_enter(State.RETURN)
		State.ALERT:
			# Search: go to the last seen spot (up to 8 s), then look around.
			if tgt and senses.sees and _home_dist() <= leash:
				_enter(State.CHASE)
			elif not senses.has_memory() or _home_dist() > leash + 6.0:
				senses.forget()
				_enter(State.RETURN)
			else:
				var d := senses.last_seen - global_position
				d.y = 0.0
				if d.length() > 1.2 and _t < 8.0 and _search_t < 0.0:
					want = _walk_to(senses.last_seen, 0.7, delta)
				else:
					_search_t = maxf(_search_t, 0.0) + delta
					facing = facing.rotated(Vector3.UP, delta * 1.6 * _orbit_dir).normalized()
					if _search_t >= SEARCH_TIME:
						senses.forget()
						_enter(State.RETURN)
		State.RETREAT:
			# Fall back toward the nearest ally (or straight away), then rejoin.
			var away := -to.normalized() if dist < INF and dist > 0.05 else -facing
			var ally := _nearest_ally()
			if ally:
				var ta := ally.global_position - global_position
				ta.y = 0.0
				if ta.length() > 2.0:
					away = (away + ta.normalized() * 1.5).normalized()
			want = away * _speed() * 1.1
			facing = facing.slerp(away, clampf(8.0 * delta, 0, 1)).normalized()
			if _t >= RETREAT_TIME:
				_enter(State.CHASE)
		State.CHASE, State.ORBIT:
			if tgt == null:
				_enter(State.ALERT if senses.has_memory() and not _relentless else State.IDLE)
			else:
				var atk := _choose_attack(dist) if _think <= 0.0 else {}
				if not atk.is_empty() and _request_token():
					_start_attack(atk, tgt)
				elif _def.has("keep_away"):
					var keep: float = _def.keep_away
					var radial := to.normalized() * clampf(dist - keep, -1.0, 1.0)
					var side := to.normalized().cross(Vector3.UP) * _orbit_dir * 0.6
					want = (radial + side).limit_length(1.0) * spd
				elif dist <= ORBIT_RANGE + 0.6 and _def.get("token", true) and not _request_token():
					state = State.ORBIT
					var side := to.normalized().cross(Vector3.UP) * _orbit_dir
					var radial := to.normalized() * (dist - ORBIT_RANGE + 0.2)
					want = (side + radial).limit_length(1.0) * spd * 0.5
				else:
					state = State.CHASE
					want = to.normalized() * spd
					if dist > ORBIT_RANGE + 3.0:
						_release_token()
				if _think <= 0.0:
					_think = randf_range(0.2, 0.5)
					if randf() < 0.1:
						_orbit_dir = -_orbit_dir
				if dist < INF and dist > 0.05:
					facing = facing.slerp(to.normalized(), clampf(10.0 * delta, 0, 1)).normalized()
		State.WINDUP:
			mat.set_shader_parameter("charge", clampf(_t / float(_atk.windup), 0.0, 1.0))
			if tgt and dist > 0.05 and _atk.kind != "slam":
				facing = facing.slerp(to.normalized(), clampf(6.0 * delta, 0, 1)).normalized()
			if _t >= float(_atk.windup):
				_enter(State.STRIKE)
				if animator:
					animator.tree.set("parameters/action_speed/scale", 1.7 * time_scale)
				if _atk.kind == "melee":
					_knock = facing * 3.0
		State.STRIKE:
			mat.set_shader_parameter("charge", 1.0 - _t / float(_atk.time))
			if _atk.kind == "lunge":
				want = facing * float(_atk.speed)
				_knock = facing * float(_atk.speed)
				if not _hit_done and tgt and dist < float(_atk.reach) + 0.4:
					_hit_done = true
					_melee(tgt, _atk)
			elif not _hit_done and _t >= float(_atk.hit_t):
				_hit_done = true
				_execute(_atk, tgt)
			if _t >= float(_atk.time):
				_release_token()
				_enter(State.RECOVER)
		State.RECOVER:
			if _t >= float(_atk.recover):
				_after_recover()
				_enter(State.CHASE)
		State.STAGGER:
			if _t >= 0.0 and not stunned:
				if _guard_next:
					_guard_next = false
					_start_guard()
				else:
					_enter(State.CHASE)
		State.GUARD:
			# Hold the line: face the target, give a little ground, then
			# counter at once if it is in reach.
			if tgt and dist > 0.05:
				facing = facing.slerp(to.normalized(), clampf(12.0 * delta, 0, 1)).normalized()
				want = -to.normalized() * spd * 0.15
			if _ward:
				_ward_mat.albedo_color.a = move_toward(_ward_mat.albedo_color.a, 0.3, delta * 2.0)
			if _t >= GUARD_TIME:
				var atk := _choose_attack(dist) if tgt else {}
				if not atk.is_empty() and _request_token():
					_start_attack(atk, tgt)
				else:
					_enter(State.CHASE)
	if float(_def.speed) <= 0.0:
		want = Vector3.ZERO
	want += _separation() * 1.5
	var hv := _hv
	if _knock.length() > 0.01:
		hv = _knock
		_knock = Vector3.ZERO
	# a knocked body slides further than a walking one stops
	hv = hv.move_toward(want, (HitFlinch.KNOCK_FRICTION if state == State.STAGGER else ACCEL) * delta)
	hv = _avoid_ledges(hv)
	_hv = hv
	velocity.x = hv.x * time_scale
	velocity.z = hv.z * time_scale
	if float(status.get("root", 0.0)) > 0.0 or float(_def.speed) <= 0.0:
		velocity.x = 0.0
		velocity.z = 0.0
	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	move_and_slide()
	var yaw := atan2(facing.x, facing.z)
	var lean := flinch.update(delta)
	if model:
		model.rotation = Vector3(lean.x, yaw, lean.y)
		animator.update_locomotion(Vector3(velocity.x, 0, velocity.z).length(), is_on_floor(), velocity.y)
	elif _construct:
		_construct.rotation = Vector3(lean.x, yaw, lean.y)
	if _def.get("cloak", false) and tgt and state != State.DEAD:
		var vis := 0.0 if dist < 5.0 or state in [State.WINDUP, State.STRIKE, State.STAGGER] else 0.55
		var cur: float = mat.get_shader_parameter("dissolve")
		mat.set_shader_parameter("dissolve", move_toward(cur, vis, real_delta * 1.5))
	_sync_look()
	if global_position.y < -14.0:
		global_position = home
		velocity = Vector3.ZERO


func _start_attack(atk: Dictionary, tgt: Node3D) -> void:
	var w := Difficulty.value("windup")
	if not is_equal_approx(w, 1.0):
		atk = atk.duplicate()
		atk.windup = float(atk.windup) * w
	_atk = atk
	_enter(State.WINDUP)
	if animator and atk.has("anim"):
		animator.play_action(atk.anim, 0.3)
	Sfx.play_at(&"hollow_windup", global_position + Vector3.UP * 1.2, -2.0, 1.0 / sqrt(float(_def.scale)))
	_on_windup(atk, tgt)


## Hook for telegraphs (slams mark the ground when the windup starts).
func _on_windup(atk: Dictionary, tgt: Node3D) -> void:
	if atk.kind == "slam":
		_slam_at = global_position + facing * 1.2 if tgt == null else tgt.global_position
		var r: float = atk.radius
		Telegraph.spawn(get_parent(), _slam_at, r, float(atk.windup) / time_scale + float(atk.hit_t), Color(1.0, 0.35, 0.2))
	elif atk.kind == "melee" or atk.kind == "lunge":
		# The swing's reach and arc on the ground, turning with the enemy
		# while it tracks the player, so the safe side is readable.
		# Same reach as the hit test in _strike_melee (scaled by sqrt(scale)).
		var reach: float = float(atk.get("reach", 1.7)) * float(_def.scale) ** 0.5 + 0.35
		var arc: float = float(atk.get("arc", 90.0))
		if atk.kind == "lunge":
			reach = float(atk.range) + 0.5
			arc = 22.0
		Telegraph.spawn_arc(get_parent(), global_position, facing, reach, arc,
			float(atk.windup) / time_scale + float(atk.hit_t), Color(1.0, 0.4, 0.2), self)


func _after_recover() -> void:
	pass


func _execute(atk: Dictionary, tgt: Node3D) -> void:
	match String(atk.kind):
		"melee":
			_melee(tgt, atk)
		"bolt":
			_bolt(tgt, atk, 0.0)
		"volley":
			var n := int(atk.get("count", 3))
			for i in n:
				_bolt(tgt, atk, (i - (n - 1) * 0.5) * 0.22)
		"slam":
			_slam(_slam_at, atk)


func _melee(tgt: Node3D, atk: Dictionary) -> void:
	if tgt == null or not tgt.call(&"is_alive"):
		return
	var hits := CombatResolver.cone_targets(global_position, facing, float(atk.get("reach", 1.7)) * float(_def.scale) ** 0.5, float(atk.get("arc", 90.0)), [tgt.call(&"combat_candidate")])
	if hits.is_empty():
		return
	var hit := Hit.make(float(atk.damage) * damage_mult, Hit.Kind.LIGHT, self, facing * 4.0, 0.35)
	hit.point = tgt.global_position + Vector3.UP * 1.1
	if tgt.call(&"take_hit", hit):
		VFX.impact(get_parent(), hit.point, color)


func _bolt(tgt: Node3D, atk: Dictionary, spread: float) -> void:
	var from := global_position + Vector3.UP * 1.5 * float(_def.scale) + facing * 0.6
	var aim := facing
	if tgt:
		aim = (tgt.global_position + Vector3.UP * 1.0 - from).normalized()
	aim = aim.rotated(Vector3.UP, spread)
	var p := Projectile.fire(get_parent(), from, aim * float(atk.speed), &"enemy", float(atk.damage) * damage_mult, color.lightened(0.2), self, 0.28)
	p.homing = float(atk.get("homing", 0.0))
	Sfx.play_at(&"bolt_fire", from, -6.0, randf_range(0.9, 1.1))


func _slam(at: Vector3, atk: Dictionary) -> void:
	var r: float = atk.radius
	VFX.shockwave(get_parent(), at, color, r, 0.4)
	Reactions.blast(at, r + 1.0, 4.0)
	VFX.burst(get_parent(), at + Vector3.UP * 0.3, color, 30, 5.0, 0.5)
	Sfx.play_at(&"slam", at, 0.0, 1.0)
	Events.camera_shake_requested.emit(0.35)
	for c: Dictionary in PlayerCombat.candidates_for(get_tree(), team):
		var d := Vector2((c.pos as Vector3).x - at.x, (c.pos as Vector3).z - at.z).length()
		if d <= r + float(c.radius):
			var n := c.id as Node3D
			var dir := (n.global_position - at)
			dir.y = 0
			var hit := Hit.make(float(atk.damage) * damage_mult, Hit.Kind.HEAVY, self, dir.normalized() * 7.0, 0.6)
			hit.point = n.global_position + Vector3.UP
			n.call(&"take_hit", hit)


func _nearest_ally() -> Enemy:
	var best: Enemy = null
	var bd := 14.0
	for n in get_tree().get_nodes_in_group(&"enemy"):
		var e := n as Enemy
		if e == null or e == self or not e.is_alive():
			continue
		var d := e.global_position.distance_to(global_position)
		if d < bd:
			bd = d
			best = e
	return best


func _separation() -> Vector3:
	var push := Vector3.ZERO
	for n in get_tree().get_nodes_in_group(&"enemy"):
		if n == self or not (n as Enemy).is_alive():
			continue
		var d := global_position - (n as Node3D).global_position
		d.y = 0.0
		var l := d.length()
		var min_d := 0.9 + 0.4 * float(_def.scale)
		if l < min_d and l > 0.001:
			push += d / l * (min_d - l)
	return push


func _avoid_ledges(v: Vector3) -> Vector3:
	if v.length() < 0.05 or not is_on_floor():
		return v
	var ahead := global_position + v.normalized() * 0.8 + Vector3.UP * 0.5
	var q := PhysicsRayQueryParameters3D.create(ahead, ahead + Vector3.DOWN * 1.6, 1)
	if get_world_3d().direct_space_state.intersect_ray(q).is_empty():
		return Vector3.ZERO
	return v


## A puppet's state from the host's snapshot.
func net_update(pos: Vector3, yaw: float, health_frac: float, dead: bool) -> void:
	if dead:
		if is_alive():
			_die(Hit.make(0.0, Hit.Kind.LIGHT, null))
		return
	health = clampf(health_frac, 0.0, 1.0) * max_health
	_net_to = pos
	facing = Vector3(sin(yaw), 0, cos(yaw))


func _puppet_step(delta: float) -> void:
	if _net_to == Vector3.ZERO:
		_net_to = global_position
	var before := global_position
	global_position = global_position.lerp(_net_to, 1.0 - exp(-12.0 * delta))
	var v := (global_position - before) / maxf(delta, 0.001)
	if model:
		model.rotation.y = atan2(facing.x, facing.z)
		animator.update_locomotion(Vector3(v.x, 0, v.z).length(), true, 0.0)
	elif _construct:
		_construct.rotation.y = atan2(facing.x, facing.z)
	_sync_look()


func _die(hit: Hit) -> void:
	_release_token()
	_enter(State.DEAD)
	status.clear()
	collision_layer = 0
	_knock = Vector3.ZERO
	velocity = Vector3(hit.knockback.x, 0, hit.knockback.z) * 0.5
	mat.set_shader_parameter("dissolve", 0.0)
	ragdoll = Ragdoll.fall(model, Vector3(hit.knockback.x, 1.0, hit.knockback.z)) if model else null
	if animator and ragdoll == null:
		animator.tree.set("parameters/action_speed/scale", 1.0)
		animator.play_action(&"Death01", 1.0)
	VFX.burst(get_parent(), global_position + Vector3.UP, color, 24, 3.0, 0.7)
	Sfx.play_at(&"hollow_die", global_position + Vector3.UP, 0.0, 1.0 / sqrt(float(_def.scale)))
	Events.haptic_requested.emit("medium")
	died.emit(self)
	get_tree().create_timer(2.6, false).timeout.connect(queue_free)
