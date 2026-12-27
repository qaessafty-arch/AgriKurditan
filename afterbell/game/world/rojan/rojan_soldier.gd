class_name RojanSoldier
extends CharacterBody3D
## A rifle-armed soldier of Rojan (docs/ROJAN.md, Stage 2): a Peshmerga
## ally or a Varn Militia fighter, as a rifleman or a sniper, at one of the
## bot levels below.
##
## What it knows comes from sight (a view cone, a physics line of sight
## for walls and sandbags, and a line over the analytic terrain, because
## the ground's collision only exists round the player) and from hearing
## gunshots. Riflemen fire bursts and move to see a target they lost;
## snipers stay put, take aim for a while (a small scope glint gives them
## away) and fire at where the target was when they settled their aim, so
## a target that keeps moving is missed.
##
## Soldiers stand on RojanTerrain.height() rather than physics ground, so
## they stay put even where the ground's collision is not built.

signal died(soldier: RojanSoldier)
signal spotted(soldier: RojanSoldier, target: Node3D)
## Lost its enemy, looked for it and went back to its post.
signal gave_up(soldier: RojanSoldier)
## A round left the muzzle (the co-op host sends it on to the clients).
signal fired(soldier: RojanSoldier, from: Vector3, to: Vector3)
## A grenade left its hand (likewise).
signal threw(soldier: RojanSoldier, from: Vector3, vel: Vector3)

enum State { IDLE, PATROL, ALERT, FIGHT, DEAD, SEARCH, RETREAT }

## Bot levels: health, how long it takes to see and react, how long it
## settles its aim, its spread in degrees and how far it sees (metres).
const LEVELS := {
	"recruit": {"name": "Recruit", "health": 80.0, "react": 0.9, "aim": 1.2, "spread": 0.9, "sight": 110.0},
	"regular": {"name": "Regular", "health": 100.0, "react": 0.6, "aim": 0.9, "spread": 0.55, "sight": 150.0},
	"veteran": {"name": "Veteran", "health": 125.0, "react": 0.4, "aim": 0.7, "spread": 0.38, "sight": 190.0},
	"elite": {"name": "Elite", "health": 150.0, "react": 0.25, "aim": 0.55, "spread": 0.25, "sight": 230.0},
}
## Roles: damage a round, rounds a burst, time between rounds and bursts,
## magazine and reload, reach, walking pace; snipers multiply their sight,
## aim time and spread.
const ROLES := {
	"rifleman": {"damage": 8.0, "burst": 3, "gap": 0.13, "pause": 1.3, "magazine": 30, "reload": 2.6,
		"range": 170.0, "speed": 3.6, "sight_mult": 1.0, "aim_mult": 1.0, "spread_mult": 1.0},
	"sniper": {"damage": 48.0, "burst": 1, "gap": 0.0, "pause": 3.6, "magazine": 5, "reload": 3.8,
		"range": 420.0, "speed": 0.0, "sight_mult": 1.9, "aim_mult": 2.4, "spread_mult": 0.18},
}
const TEAMS := {"peshmerga": &"player", "militia": &"enemy"}
const VIEW_ARC := 140.0
const HEAR := 6.0             ## a target this close is noticed in any direction
const CALL := 70.0            ## a soldier who spots someone calls allies this close
const KNEE := 0.62            ## a round lower than this strikes a leg
const LIMP := 2.5             ## seconds a struck leg slows them
const LEASH := 70.0           ## riflemen never chase further than this from their post
const ALERT_TIME := 14.0
const LOSE_AFTER := 6.0
const LOW_SIGHT := 0.6        ## a crouching target is seen from this share of the range
const FLAT_SIGHT := 0.34      ## and one lying down from this
const EYE := 1.55
const SPEED_SPREAD := 5.0     ## the spread doubles at this target speed (m/s)
const RECOIL := 0.12          ## degrees added by each round of a burst
const THINK := 0.25

## The terrain soldiers stand on and see over; set by the scene.
static var terrain: RojanTerrain
## Co-op (Stage 4): on a client, every soldier is a puppet of the host's.
## A hit on a puppet goes through this hook to the host (RojanNet); with
## no hook it is refused.
static var net_hit_hook: Callable
## The group of players (this machine's and the others') on the map.
const FIGHTERS := &"rojan_fighter"

var _was_at := Vector3.INF
var side := "militia"
var role := "rifleman"
var level := "regular"
var team: StringName = &"enemy"
var place := ""
var post := Vector3.ZERO      ## where it stands guard (world)
var ground_offset := 0.0      ## standing this far above the terrain (a fort tower)
var post_dir := Vector3.FORWARD
var patrol: Array[Vector3] = []
var max_health := 100.0
var health := 100.0
var damage_mult := 1.0
var state := State.IDLE
var facing := Vector3.FORWARD
var crouching := false
var target: Node3D
var last_seen := Vector3.INF
var unseen := 0.0
var ammo := 0
var shots_fired := 0
var model: CharacterModel
var animator: PlayerAnimator
var ragdoll: Ragdoll
var rng := RandomNumberGenerator.new()

var _lv := {}
var _rl := {}
var _think := 0.0
var _seen_for := 0.0          ## how long the current target has been in sight
var _aim := 0.0               ## seconds of aim settled on the target
var _aim_at := Vector3.INF    ## a sniper's locked aim point
var _cool := 0.0              ## until the next round may leave
var _burst_left := 0
var _limp := 0.0
var momentum := Momentum.new()
var _reload := 0.0
var _alert_t := 0.0
var _patrol_i := 0
var _hv := Vector3.ZERO
var _glint: MeshInstance3D
var tactics := RojanTactics.new()
var drill := RojanDrill.new()
var manoeuvre := RojanManoeuvre.new()
var squad := 0                ## how many were posted at its place (RojanForces)
var hold: RifleHold
var _raised := false          ## the rifle is at the shoulder (clients: from the host)
var puppet := false           ## co-op client: moved by the host's snapshots
var _net_to := Vector3.INF
var _net_yaw := 0.0
var _net_aim := false


## Configure before adding to the tree.
func setup(p_side: String, p_role: String, p_level: String, at: Vector3, look: Vector3, seed_value: int) -> RojanSoldier:
	side = p_side if TEAMS.has(p_side) else "militia"
	role = p_role if ROLES.has(p_role) else "rifleman"
	level = p_level if LEVELS.has(p_level) else "regular"
	team = TEAMS[side]
	_lv = LEVELS[level]
	_rl = ROLES[role]
	rng.seed = seed_value
	max_health = float(_lv.health) * (Difficulty.value("health") if side == "militia" else 1.0)
	health = max_health
	damage_mult = Difficulty.value("damage") if side == "militia" else 1.0
	ammo = int(_rl.magazine)
	post = at
	position = at
	post_dir = Vector3(look.x, 0.0, look.z).normalized() if Vector2(look.x, look.z).length() > 0.01 else Vector3.FORWARD
	facing = post_dir
	name = "%s_%s_%d" % [side.capitalize(), role.capitalize(), seed_value % 10000]
	return self


func _ready() -> void:
	SmoothStep.on(self)
	if _lv.is_empty():
		setup(side, role, level, global_position, facing, 1)
	add_to_group(&"rojan_soldier")
	add_to_group(&"rojan_ears")   # everything that hears a gunshot
	add_to_group(PlayerCombat.COMBATANT_GROUP)
	collision_layer = 4
	collision_mask = 0
	var shape := CapsuleShape3D.new()
	shape.radius = 0.32
	shape.height = 1.8
	var cs := CollisionShape3D.new()
	cs.shape = shape
	cs.position.y = 0.9
	add_child(cs)
	model = CharacterModel.new()
	model.name = "Model"
	model.outfit = side
	# by its post, so every machine in co-op dresses it the same
	model.outfit_variant = str(absi(hash(Vector2i(roundi(post.x), roundi(post.z)))) % FieldClothes.LOOKS)
	model.head = FieldClothes.others_head(side, int(model.outfit_variant))
	add_child(model)
	model.rotation.y = atan2(facing.x, facing.z)   # turned before its first step
	animator = PlayerAnimator.new()
	animator.name = "Animator"
	add_child(animator)
	animator.setup(model)
	RojanKit.rifle_attachment(model, gun_for(role, post))
	hold = RojanKit.hold_of(model)
	RojanHouse.light_people(model)
	if role == "sniper":
		crouching = true
		_make_glint()
	_set_crouch(crouching)
	_think = rng.randf() * THINK
	if not patrol.is_empty():
		state = State.PATROL


## What a soldier carries: marksmen the scoped rifle, the rest mostly
## automatics with some wooden carbines, the same on every machine.
static func gun_for(p_role: String, at: Vector3) -> String:
	if p_role == "sniper":
		return "rifle"
	return ["automatic", "automatic", "carbine"][absi(hash(Vector2i(roundi(at.x), roundi(at.z)))) / 7 % 3]


func is_alive() -> bool:
	return state != State.DEAD


func combat_candidate() -> Dictionary:
	return {"pos": global_position, "radius": 0.36}


func health_fraction() -> float:
	return health / max_health


## Where a shot must pass for a head shot (PlayerFirearm).
func head_point() -> Vector3:
	if model and model.skeleton:
		return model.bone_global_position("Head") + Vector3.UP * 0.06
	return global_position + Vector3.UP * (1.05 if crouching else 1.62)


## The point a shooter aims at: the chest, lower when crouched.
func aim_point() -> Vector3:
	return global_position + Vector3.UP * (0.75 if crouching else 1.2)


func take_hit(hit: Hit) -> bool:
	if state == State.DEAD:
		return false
	if puppet:
		return net_hit_hook.is_valid() and bool(net_hit_hook.call(self, hit))
	health = maxf(0.0, health - hit.amount)
	Events.damage_number.emit(hit.point, hit.amount, hit.crit, Color(1.0, 0.85, 0.4) if hit.crit else Color.WHITE)
	if hit.source and is_instance_valid(hit.source) and _hostile(hit.source):
		_learn(hit.source, hit.source.global_position, true)
	if health <= 0.0:
		_die(hit)
	else:
		_jolt(hit)
		if role == "rifleman" and not crouching and health < max_health * 0.5 and state != State.RETREAT:
			_set_crouch(true)   # wounded: keep low
	return true


## A hit throws the body and spoils the aim for a moment.
func _jolt(hit: Hit) -> void:
	tactics.flinch.kick(HitFlinch.push_of(hit, self), atan2(facing.x, facing.z), HitFlinch.HEAVY if hit.crit or hit.amount > 40.0 else HitFlinch.LIGHT)
	if hold:
		hold.struck(HitFlinch.push_of(hit, self), hit.point, hit.crit or hit.amount > 40.0)
	if hit.ranged and hit.point.y - global_position.y < KNEE:
		_limp = LIMP
	_aim *= 0.4
	_aim_at = Vector3.INF
	_burst_left = 0
	_cool = maxf(_cool, RojanTactics.FLINCH)


## A round went by: close ones keep a rifleman's head down and spoil anyone's
## aim.
func shot_passed(shooter: Node3D, from: Vector3, to: Vector3) -> void:
	if state == State.DEAD or puppet or not can_process() or not _hostile(shooter):
		return
	var p := RojanTactics.pressure(GunFx.passes(from, to, aim_point()))
	if p <= 0.0:
		return
	tactics.pinned = maxf(tactics.pinned, RojanTactics.PIN_TIME * (0.4 + 0.6 * p))
	_aim *= 1.0 - 0.5 * p
	if role == "rifleman" and not crouching and state != State.RETREAT:
		_set_crouch(true)


## A shot was heard at `at` from `shooter`, carrying `reach` metres.
func heard_shot(shooter: Node3D, at: Vector3, reach: float) -> void:
	if state == State.DEAD or not can_process() or shooter == self:
		return
	if global_position.distance_to(at) > reach or not _hostile(shooter):
		return
	if target == null or state == State.SEARCH:
		_learn(shooter, at, false)


## Told by an ally where an enemy is.
func called(by: RojanSoldier, enemy: Node3D) -> void:
	if state == State.DEAD or target != null or by == self:
		return
	_learn(enemy, enemy.global_position, false)


func _learn(who: Node3D, at: Vector3, sure: bool) -> void:
	last_seen = at
	unseen = 0.0
	if sure or state != State.FIGHT:
		target = who
	if state not in [State.FIGHT, State.RETREAT]:
		state = State.ALERT
		_alert_t = ALERT_TIME


func _hostile(n: Node3D) -> bool:
	if n is RojanSoldier or n.is_in_group(FIGHTERS):
		return n.get(&"team") != team
	return team == &"enemy" and n.is_in_group(&"player")


# --- senses -----------------------------------------------------------

## Everyone this soldier would fight that is alive and awake.
func _foes() -> Array[Node3D]:
	var out: Array[Node3D] = []
	# the players on the other side: this machine's and, on the co-op
	# host, the others' (RemotePlayer). Outside Rojan's scene nobody is in
	# the group, so the lone player counts as Peshmerga.
	var fighters := get_tree().get_nodes_in_group(FIGHTERS)
	if fighters.is_empty() and team == &"enemy":
		var p := get_tree().get_first_node_in_group(&"player") as Node3D
		if p and p.call(&"is_alive"):
			out.append(p)
	for f: Node in fighters:
		if f.get(&"team") != team and f.call(&"is_alive") and (f as Node3D).is_inside_tree():
			out.append(f as Node3D)
	for s: Node in get_tree().get_nodes_in_group(&"rojan_soldier"):
		var o := s as RojanSoldier
		if o.team != team and o.is_alive() and o.can_process():
			out.append(o)
	return out


func sight_range() -> float:
	return float(_lv.sight) * float(_rl.sight_mult)


## Whether this soldier can see `who` now.
func sees(who: Node3D) -> bool:
	var at := _point_of(who)
	var to := at - global_position
	to.y = 0.0
	var d := to.length()
	var low: bool = who.get(&"crouching") == true
	if d > sight_range() * (FLAT_SIGHT if who.get(&"prone") == true else (LOW_SIGHT if low else 1.0)):
		return false
	if d > HEAR and d > 0.01 and rad_to_deg(Vector3(facing.x, 0.0, facing.z).angle_to(to)) > VIEW_ARC * 0.5:
		return false
	var eye := global_position + Vector3.UP * (1.0 if crouching else EYE)
	return clear_terrain(eye, at) and _clear_physics(eye, at, who)


## A line over the terrain: false where the ground rises above it.
static func clear_terrain(a: Vector3, b: Vector3) -> bool:
	if terrain == null:
		return true
	var d := a.distance_to(b)
	var steps := int(d / 6.0)
	for i in range(1, steps):
		var p := a.lerp(b, float(i) / steps)
		if terrain.height(p.x, p.z) > p.y + 0.15:
			return false
	return true


func _clear_physics(a: Vector3, b: Vector3, who: Node3D) -> bool:
	var q := PhysicsRayQueryParameters3D.create(a, b, 1)
	var ex: Array[RID] = [get_rid()]
	if who is CollisionObject3D:
		ex.append((who as CollisionObject3D).get_rid())
	q.exclude = ex
	return get_world_3d().direct_space_state.intersect_ray(q).is_empty()


func _point_of(who: Node3D) -> Vector3:
	if who.has_method(&"aim_point"):
		return who.call(&"aim_point")
	var low: bool = who.get(&"crouching") == true
	return who.global_position + Vector3.UP * (0.3 if who.get(&"prone") == true else (0.8 if low else 1.15))


# --- thinking ---------------------------------------------------------

func _physics_process(delta: float) -> void:
	_was_at = SmoothStep.moved(self, _was_at)
	if state == State.DEAD:
		return
	if puppet:
		_puppet_step(delta)
		return
	_think -= delta
	if _think <= 0.0:
		_think = THINK
		_look_around()
	_cool = maxf(0.0, _cool - delta)
	tactics.update(delta)
	_raised = (state == State.FIGHT and unseen <= 0.0 and not manoeuvre.flanking()) or state == State.SEARCH
	if role == "rifleman" and crouching and tactics.pinned <= 0.0 and health >= max_health * 0.5 \
			and not (tactics.in_cover and (_cool > 0.4 or _reload > 0.0)):
		_set_crouch(false)
	_limp = maxf(0.0, _limp - delta)
	if _reload > 0.0:
		_reload -= delta
		if _reload <= 0.0:
			ammo = int(_rl.magazine)
	var want := Vector3.ZERO
	match state:
		State.IDLE:
			_turn_to(post_dir, delta, 2.0)
			if global_position.distance_to(post) > 1.0:
				want = _walk_to(post, 0.45)
		State.PATROL:
			if patrol.is_empty():
				state = State.IDLE
			else:
				var p := patrol[_patrol_i]
				if Vector2(p.x - global_position.x, p.z - global_position.z).length() < 1.2:
					_patrol_i = (_patrol_i + 1) % patrol.size()
				want = _walk_to(p, 0.4)
		State.ALERT:
			_alert_t -= delta
			if last_seen != Vector3.INF:
				_turn_to(last_seen - global_position, delta, 4.0)
				if role == "rifleman" and _home_ok(last_seen) and global_position.distance_to(last_seen) > 12.0:
					want = _walk_to(last_seen, 0.55)
				elif role == "rifleman" and _home_ok(last_seen) and _alert_t < ALERT_TIME - 1.0:
					_search()   # there, and nobody: look about
			if _alert_t <= 0.0:
				_calm()
		State.FIGHT:
			want = _fight(delta)
		State.SEARCH:
			want = drill.search(self, delta)
			if drill.spots.is_empty():
				_calm()
				gave_up.emit(self)
		State.RETREAT:
			want = _fall_back(delta)
	var away := RojanManoeuvre.flee(self)
	if away != Vector3.ZERO:
		want = away
		if crouching:
			_set_crouch(false)
	_move(want, delta)
	_pose(delta)
	_update_glint()


## Re-checks what it can see, a few times a second.
func _look_around() -> void:
	var foes := _foes()
	var best: Node3D = null
	var best_d := INF
	for f in foes:
		var d := f.global_position.distance_to(global_position)
		if d < best_d and (d <= sight_range() or f == target) and sees(f):
			best = f
			best_d = d
	if best:
		var was := state
		if best != target:
			_seen_for = 0.0
			_aim = 0.0
			_aim_at = Vector3.INF
			tactics.new_target()
		target = best
		last_seen = _point_of(best)
		unseen = 0.0
		if state == State.RETREAT:
			return   # it knows; first it gets away
		state = State.FIGHT
		if role == "rifleman" and not drill.fell_back and RojanDrill.should_fall_back(health_fraction(), _squad_left(), squad) \
				and drill.start_back(self, last_seen):
			state = State.RETREAT
			_burst_left = 0
			_set_crouch(false)
		if was != State.FIGHT:
			spotted.emit(self, best)
			for s: Node in get_tree().get_nodes_in_group(&"rojan_soldier"):
				var o := s as RojanSoldier
				if o.team == team and o != self and o.global_position.distance_to(global_position) < CALL:
					o.called(self, best)
	elif state == State.FIGHT:
		unseen += THINK
		if target == null or not is_instance_valid(target) or not target.call(&"is_alive") or unseen > LOSE_AFTER:
			target = null
			state = State.ALERT
			_alert_t = ALERT_TIME
			if role == "rifleman" and unseen > LOSE_AFTER:
				_search()


## Goes over the ground where the enemy was lost, unless that is further
## than its leash: then it only watches, and lets them go.
func _search() -> void:
	drill.start_search(self, last_seen)
	if not drill.spots.is_empty():
		state = State.SEARCH
		_set_crouch(false)


## Runs to the spot picked in RojanDrill, back turned; then fights on from
## there, low.
func _fall_back(delta: float) -> Vector3:
	drill.left -= delta
	var to := drill.goal - global_position
	to.y = 0.0
	if to.length() < 0.8 or drill.left <= 0.0:
		state = State.FIGHT if unseen <= 0.0 and target != null else State.ALERT
		_alert_t = ALERT_TIME
		_aim = 0.0
		tactics.new_target()
		tactics.in_cover = true
		_set_crouch(true)
		return Vector3.ZERO
	return _walk_to(drill.goal, 1.25)


## Alive at the same post, this one included.
func _squad_left() -> int:
	if squad <= 0:
		return 0
	var n := 0
	for s: Node in get_tree().get_nodes_in_group(&"rojan_soldier"):
		if (s as RojanSoldier).place == place and (s as RojanSoldier).is_alive():
			n += 1
	return n


func _fight(delta: float) -> Vector3:
	if target == null or not is_instance_valid(target) or not target.call(&"is_alive"):
		target = null
		state = State.ALERT
		_alert_t = ALERT_TIME * 0.5
		return Vector3.ZERO
	var see := unseen <= 0.0
	var at := _point_of(target) if see else last_seen
	if role == "rifleman":
		var go := manoeuvre.step(self, delta, see, at)
		if go != Vector3.INF:
			_aim = 0.0
			_burst_left = 0
			return go
	_turn_to(at - global_position, delta, 6.0)
	if not see:
		_aim = 0.0
		_seen_for = 0.0
		# riflemen go to where they last saw it, within their leash
		if role == "rifleman" and _home_ok(last_seen) and global_position.distance_to(last_seen) > 8.0:
			return _walk_to(last_seen, 0.8)
		return Vector3.ZERO
	_seen_for += delta
	if _seen_for < float(_lv.react):
		return Vector3.ZERO
	var dist := global_position.distance_to(at)
	if dist > float(_rl.range):
		if role == "rifleman" and _home_ok(at):
			return _walk_to(at, 0.8)
		return Vector3.ZERO
	_aim += delta
	var aim_need := float(_lv.aim) * float(_rl.aim_mult)
	if role == "sniper" and _aim >= aim_need - 0.3 and _aim_at == Vector3.INF:
		_aim_at = _point_of(target)   # the aim settles here; moving now makes it miss
	if role == "rifleman" and tactics.goal != Vector3.INF and _burst_left <= 0:
		# between bursts: to cover or a few steps aside, then on with it
		var step := _walk_to(tactics.goal, 0.85)
		if step != Vector3.ZERO and (_cool > 0.0 or _reload > 0.0 or _aim < aim_need):
			return step
		if step == Vector3.ZERO:
			tactics.in_cover = tactics.covered(self, at)
			if tactics.in_cover:
				_set_crouch(_cool > 0.4 or _reload > 0.0)
		tactics.goal = Vector3.INF
	if _aim >= aim_need and _cool <= 0.0 and _reload <= 0.0:
		if _burst_left <= 0:
			_burst_left = int(_rl.burst)
		_fire(at if role == "rifleman" else _aim_at)
		_burst_left -= 1
		if _burst_left <= 0:
			_cool = float(_rl.pause) * rng.randf_range(0.8, 1.25) * (0.6 if manoeuvre.covering > 0.0 else 1.0)
			_aim_at = Vector3.INF
			if role == "sniper":
				_aim = 0.0
			else:
				_aim = aim_need * 0.6   # keeps most of its aim between bursts
				tactics.after_burst(self, at)
				if tactics.in_cover:
					_set_crouch(true)
		else:
			_cool = float(_rl.gap)
	return Vector3.ZERO


func _fire(at: Vector3) -> void:
	if ammo <= 0:
		_reload = float(_rl.reload)
		return
	ammo -= 1
	shots_fired += 1
	var muzzle := global_position + Vector3.UP * (1.05 if crouching else 1.4) + facing * 0.7
	at += _lead(muzzle.distance_to(at))
	var aim := (at - muzzle).normalized()
	var spread := float(_lv.spread) * float(_rl.spread_mult)
	spread += RECOIL * (int(_rl.burst) - _burst_left)
	if target and is_instance_valid(target) and role == "rifleman":
		var tv: Variant = target.get(&"velocity")
		if tv is Vector3:
			spread *= 1.0 + Vector2((tv as Vector3).x, (tv as Vector3).z).length() / SPEED_SPREAD
	if role == "rifleman":
		spread *= tactics.spread_mult()
	var dir := Firearm.spread_dir(aim, spread, rng)
	var reach := float(_rl.range) * 1.2
	var end := muzzle + dir * reach
	var q := PhysicsRayQueryParameters3D.create(muzzle, end, 1)
	q.exclude = [get_rid()]
	var wall := get_world_3d().direct_space_state.intersect_ray(q)
	var max_d := reach if wall.is_empty() else muzzle.distance_to(wall.position)
	var ground := GunSight.ground_distance(muzzle, dir, max_d)
	# where it will end if nobody moves: what friends' devices draw
	var picked := Firearm.pick(muzzle, dir, max_d, _foes(), 0.42, 1.0 if role == "rifleman" else 1.1)
	if not picked.is_empty() and clear_terrain(muzzle, picked.point):
		end = picked.point
	else:
		end = muzzle + dir * ground
	_shot_fx(muzzle, end, true)
	var v := Bullets.Volley.new()
	v.shooter = self
	v.radius = 0.42
	v.height = 1.0 if role == "rifleman" else 1.1
	v.targets = _foes
	v.strike = _round_strikes
	var flying := Bullets.of(get_parent())
	flying.fire(v, muzzle, Bullets.lifted(dir, muzzle.distance_to(at), _speed()), _speed(), reach, hold.muzzle() if hold else Vector3.INF)
	flying.loose(v)
	fired.emit(self, muzzle, end)
	var heard := 300.0 if role == "sniper" else 200.0
	for s: Node in get_tree().get_nodes_in_group(&"rojan_ears"):
		if s != self:
			s.call(&"heard_shot", self, muzzle, heard)
			if s is RojanSoldier:
				(s as RojanSoldier).shot_passed(self, muzzle, end)
	if ammo <= 0:
		_reload = float(_rl.reload)


func _speed() -> float:
	return Bullets.speed_of(hold.gun if hold else "rifle")


## Aims ahead of a target that runs, by where it will be if it runs on.
func _lead(distance: float) -> Vector3:
	var v: Variant = target.get(&"velocity") if target and is_instance_valid(target) else null
	return Vector3((v as Vector3).x, 0.0, (v as Vector3).z).limit_length(9.0) * distance / _speed() if v is Vector3 else Vector3.ZERO


## One of this soldier's rounds has got there.
func _round_strikes(blows: Dictionary, way: Vector3) -> void:
	for tgt: Node3D in blows:
		var hit := Hit.make(float(_rl.damage) * damage_mult, Hit.Kind.LIGHT, self, way * 2.0, 0.2 if role == "rifleman" else 0.6)
		hit.point = blows[tgt][1]
		hit.ranged = true
		tgt.call(&"take_hit", hit)


## The tracer, the report and the recoil of one round (also drawn by a
## co-op client's puppet when the host's soldier fires).
func _shot_fx(muzzle: Vector3, end: Vector3, flown := false) -> void:
	var far := float(_rl.range) * 1.2 - 1.0
	if flown:              # the round itself is drawn by Bullets
		if GunFx._seen(get_parent(), muzzle):
			MuzzleFx.show(get_parent(), hold.gun if hold else "rifle", hold.muzzle() if hold else muzzle, (end - muzzle).normalized())
	else:
		GunFx.shot(get_parent(), hold.muzzle() if hold else muzzle, end, muzzle.distance_to(end) < far)
	_sound_near_miss(muzzle, end)
	GunModels.report(hold.gun if hold else "rifle", muzzle, 2.0 if role == "sniper" else 4.0)
	if hold:
		hold.aim_dir = (end - muzzle).normalized()
		hold.fire()


## A round that passes this machine's player close by shakes the view a
## little: shot at is something you feel before you are hit.
func _sound_near_miss(from: Vector3, to: Vector3) -> void:
	var p := get_tree().get_first_node_in_group(&"player") as Node3D
	if p == null or not _hostile(p):
		return
	var miss := GunFx.passes(from, to, p.global_position + Vector3.UP * 1.3)
	if miss < 2.0:
		Events.camera_shake_requested.emit(0.1 * RojanTactics.pressure(miss))
		Sfx.play_at(&"shot_crack", p.global_position + Vector3.UP * 1.6, -4.0 - 5.0 * miss, rng.randf_range(0.9, 1.15))


## `from` turned a share `by` of the way to `to`, both unit vectors. Not
## slerp: between two directions a hair apart its axis is rounding noise,
## and the engine reports it.
static func turned(from: Vector3, to: Vector3, by: float) -> Vector3:
	return from.lerp(to, clampf(by, 0.0, 1.0)).normalized() if from.dot(to) > -0.95 else to


## The rifle follows what the soldier is doing.
func _pose(delta: float) -> void:
	if hold == null:
		return
	hold.raised = _raised
	hold.reloading = clampf(1.0 - _reload / float(_rl.reload), 0.01, 1.0) if _reload > 0.0 else 0.0
	var want := facing
	if not puppet and _raised and target and is_instance_valid(target):
		want = (_point_of(target) - (global_position + Vector3.UP * (1.05 if crouching else 1.4))).normalized()
	hold.aim_dir = turned(hold.aim_dir, want, delta * 8.0)
	var lean := tactics.flinch.lean + momentum.update(velocity, model.rotation.y, delta)
	model.rotation.x = lean.x
	model.rotation.z = lean.y


# --- co-op puppet -----------------------------------------------------

## Client: the host's latest word on this soldier.
func net_apply(pos: Vector3, yaw: float, p_health: float, flags: int) -> void:
	if state == State.DEAD:
		return
	if not pos.is_finite():
		return
	if _net_to == Vector3.INF or pos.distance_to(global_position) > 30.0:
		global_position = pos
	_net_to = pos
	_net_yaw = yaw
	var before := health
	health = clampf(p_health, 0.0, 1.0) * max_health
	if health < before - 0.5:
		var push := Vector3(sin(yaw), 0.0, cos(yaw)) * -1.0
		tactics.flinch.kick(push, yaw, HitFlinch.LIGHT)
		if hold:
			hold.struck(push, aim_point() + model.global_basis.x * rng.randf_range(-0.2, 0.2), before - health > 40.0)
	_net_aim = (flags & 4) != 0
	_raised = (flags & 8) != 0
	var low := (flags & 1) != 0
	if low != crouching:
		_set_crouch(low)
	if (flags & 2) != 0:
		var h := Hit.make(0.0, Hit.Kind.LIGHT, null, Vector3(sin(yaw), 0.0, cos(yaw)) * -2.0)
		_die(h)


## Client: the host's soldier fired; draw it.
func net_fire(from: Vector3, to: Vector3) -> void:
	if state != State.DEAD:
		_shot_fx(from, to)


## Client: the host's soldier threw a grenade, which leaves its hand now.
func net_toss() -> void:
	if state != State.DEAD and hold:
		hold.toss(RifleHold.TOSS_GOES - 0.12)


func _puppet_step(delta: float) -> void:
	if _net_to == Vector3.INF:
		return
	var before := global_position
	global_position = global_position.lerp(_net_to, clampf(delta * 10.0, 0.0, 1.0))
	facing = Vector3(sin(_net_yaw), 0.0, cos(_net_yaw))
	var v := (global_position - before) / maxf(delta, 0.001)
	velocity = Vector3(v.x, 0.0, v.z)
	_step_legs(velocity, delta)
	tactics.update(delta)
	_pose(delta)
	_update_glint()


## The host's state for the clients: x, y, z, yaw, health share, flags
## (1 crouching, 2 dead, 4 a sniper aiming: its scope glints, 8 the rifle
## at the shoulder).
func net_state() -> PackedFloat32Array:
	var aiming := _glint != null and state == State.FIGHT and unseen <= 0.0 and _seen_for >= float(_lv.react)
	var f := (1 if crouching else 0) | (2 if state == State.DEAD else 0) | (4 if aiming else 0) | (8 if _raised else 0)
	return PackedFloat32Array([global_position.x, global_position.y, global_position.z,
		atan2(facing.x, facing.z), health_fraction(), float(f)])


func _calm() -> void:
	target = null
	last_seen = Vector3.INF
	drill.fell_back = false
	manoeuvre.calm()
	_aim = 0.0
	state = State.PATROL if not patrol.is_empty() else State.IDLE
	if role == "rifleman" and crouching and health >= max_health * 0.5:
		_set_crouch(false)


func _home_ok(p: Vector3) -> bool:
	return Vector2(p.x - post.x, p.z - post.z).length() < LEASH


# --- body -------------------------------------------------------------

func _walk_to(p: Vector3, pace: float) -> Vector3:
	var to := p - global_position
	to.y = 0.0
	if to.length() < 0.5:
		return Vector3.ZERO
	return to.normalized() * float(_rl.speed) * pace * (0.6 if crouching else 1.0) * (0.45 if _limp > 0.0 else 1.0)


func _turn_to(dir: Vector3, delta: float, rate: float) -> void:
	var d := Vector3(dir.x, 0.0, dir.z)
	if d.length() < 0.01:
		return
	d = d.normalized()
	# a hair apart, slerp's axis is rounding noise and the engine reports it
	facing = d if facing.dot(d) > 0.99999 else facing.slerp(d, clampf(delta * rate, 0.0, 1.0)).normalized()


func _move(want: Vector3, delta: float) -> void:
	_hv = _hv.move_toward(want, delta * 10.0)
	var p := global_position + _hv * delta
	if terrain:
		p.y = terrain.height(p.x, p.z) + ground_offset
	global_position = p
	velocity = _hv
	if _hv.length() > 0.2 and state != State.FIGHT:
		_turn_to(_hv, delta, 6.0)
	_step_legs(_hv, delta)


## The legs follow the movement while the chest aims (Footwork), so a
## sidestep is a step and not a slide.
func _step_legs(v: Vector3, delta: float) -> void:
	var l := Footwork.legs(v, facing)
	if model:
		model.rotation.y = lerp_angle(model.rotation.y, l.yaw, clampf(delta * 9.0, 0.0, 1.0))
	if animator:
		animator.backwards = l.back
		animator.turned = l.turn
		animator.set_health(health_fraction())
		animator.update_locomotion(Vector2(v.x, v.z).length(), true, 0.0)


func _set_crouch(on: bool) -> void:
	crouching = on
	if animator:
		animator.set_mode("crouch" if on else "ground")


func _make_glint() -> void:
	_glint = MeshInstance3D.new()
	_glint.name = "ScopeGlint"
	var q := QuadMesh.new()
	q.size = Vector2(0.012, 0.012)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.fixed_size = true
	m.albedo_color = Color(0.95, 0.95, 0.9)
	m.no_depth_test = false
	q.material = m
	_glint.mesh = q
	_glint.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_glint.visible = false
	add_child(_glint)


## A sniper's scope catches the light while it aims at someone.
func _update_glint() -> void:
	if _glint == null:
		return
	var aiming := _net_aim if puppet else (state == State.FIGHT and unseen <= 0.0 and _seen_for >= float(_lv.react))
	_glint.visible = aiming and fmod(Time.get_ticks_msec() / 1000.0, 1.4) < 0.9
	_glint.position = Vector3.UP * 1.08 + facing * 0.45


func _die(hit: Hit) -> void:
	state = State.DEAD
	target = null
	if hold:
		hold.let_go(true, get_parent(), velocity + hit.knockback * 0.5)
		hold.queue_free()
		hold = null
	collision_layer = 0
	remove_from_group(PlayerCombat.COMBATANT_GROUP)
	if _glint:
		_glint.visible = false
	ragdoll = Ragdoll.fall(model, Vector3(hit.knockback.x, 0.6, hit.knockback.z), hit.point if hit.ranged else Vector3.INF) if model else null
	if animator and ragdoll == null:
		animator.play_death()
	died.emit(self)
	get_tree().create_timer(30.0, false).timeout.connect(queue_free)
