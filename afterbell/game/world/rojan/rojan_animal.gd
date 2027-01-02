class_name RojanAnimal
extends CharacterBody3D
## A wild animal of the Rojan map (docs/ROJAN.md, Stage 3; docs/HUNTING.md).
## What its species is stands in WildKinds, what it feels like doing in
## WildMind, what hour and weather do to its senses in WildAir.
##
## Left alone it feeds, drinks, rests and keeps watch by the hour. It sees,
## hears and smells a hunter, listens to a sound before it believes it, and
## runs, its herd with it, until it is tired; small ones then lie hidden. A
## gunshot sends every animal within its reach away. A hit that does not kill
## leaves it bleeding: it runs, leaves a blood trail and drops when the wound
## has bled it out. A dead one can be taken and handed in at the lodge.
##
## Wolves and foxes hunt: they stalk, chase and feed. A bear or a boar stands
## its ground when someone comes too near, warns, and comes on only when the
## warning is not heeded or its young are there.
##
## Like the soldiers, animals stand on RojanTerrain.height() rather than
## physics ground, since the ground's collision only exists round the player.

signal died(animal: RojanAnimal)
signal taken(animal: RojanAnimal, by: Node3D)

signal did(animal: RojanAnimal, what: String)   ## feed, drink, rest, run, warn, hunt: for the journal

enum State { GRAZE, ALERT, FLEE, PROWL, CHASE, DEAD, DRINK, REST, LISTEN, GUARD, STALK, EAT, HIDE }

const SPECIES := WildKinds.ALL
const TEAM := &"wild"
const THINK := 0.25
const LOW_SIGHT := 0.5         ## a crouching hunter is seen from this share of the range
const NOTICE := 1.2            ## seconds of looking before a deer bolts
const HEAR_SHARE := 0.8        ## a shot is heard this far into its reach
const FLEE_TIME := 9.0
const BLOOD_EVERY := 2.0       ## metres between blood marks
const BLOOD_MAX := 80
const HOME_LEASH := 260.0      ## grazing never strays further than this from home
const MAP_EDGE := 2700.0
const WARNING := 5.0           ## seconds a bear or boar warns before it comes on
const STALK_TO := 24.0         ## a hunter creeps this near before it runs
const PREY_WITHIN := 150.0
const HUNT_AT := 0.72         ## this hungry, a hunter of animals goes hunting
const HIDDEN := 7.0            ## one that lies hidden bolts only when someone is this near
const MEAL := 45.0             ## seconds it feeds on what it caught
const STEADY := 150.0          ## past this from the camera it is moved every third tick

## The terrain animals stand on; set by the scene (RojanWildlife).
static var terrain: RojanTerrain
## The wind they smell a hunter on (Hunting.wind, set by RojanTracks); none
## where nobody keeps a wind, as in co-op.
static var wind := Vector2.ZERO

var species := "doe"
var def := {}
var team: StringName = TEAM
var herd := ""                  ## animals of one herd or pack run together
var home := Vector3.ZERO
var max_health := 70.0
var health := 70.0
var state := State.GRAZE
var facing := Vector3.FORWARD
var bleeding := 0.0             ## health lost a second from a wound
var threat: Node3D
var threat_at := Vector3.INF
var model: Node3D
var body: HerdBody
var mind := WildMind.new()
var young := false              ## keeps by its mother, is never game
var mother: RojanAnimal
var prey: RojanAnimal
var wildlife: RojanWildlife     ## who knows the neighbours; none in a test of one animal
var activity := ""              ## what it is at while it grazes: feed, drink, rest, watch, walk
var carcass: Interactable
var rng := RandomNumberGenerator.new()
var blood_marks := 0
var attacked := false           ## a predator that came for someone of itself
var hurt_at := Vector3.INF      ## where the first wound was given
## One that stalks keeps low, and is as hard to see as a hunter that does.
var crouching: bool:
	get:
		return state == State.STALK
var killer: Node3D:
	get:
		return _killer if is_instance_valid(_killer) else null

var _think := 0.0
var _noticed := 0.0
var _flee_t := 0.0
var _graze_to := Vector3.INF
var _graze_t := 0.0
var _bite := 0.0
var _hv := Vector3.ZERO
var _last_blood := Vector3.INF
var _puff := 1.0                ## wind left to run on, 0..1
var _warn := 0.0
var _meal := 0.0
var _owed := 0.0
var _ticks := 0
var _killer: Node3D
var _was := 0.0


## Configure before adding to the tree.
func setup(p_species: String, at: Vector3, seed_value: int, p_herd := "", p_young := false) -> RojanAnimal:
	species = p_species if SPECIES.has(p_species) else "doe"
	def = SPECIES[species]
	rng.seed = seed_value
	young = p_young
	_ticks = seed_value % 3
	max_health = float(def.health) * (0.4 if young else 1.0)
	health = max_health
	herd = p_herd
	home = at
	position = at
	facing = Vector3.FORWARD.rotated(Vector3.UP, rng.randf() * TAU)
	state = State.PROWL if is_predator() else State.GRAZE
	mind.begin(rng, Vector2(at.x, at.z))
	name = "%s_%d" % [species.capitalize(), seed_value % 100000]
	return self


func _ready() -> void:
	if def.is_empty():
		setup(species, global_position, 1)
	add_to_group(&"rojan_animal")
	add_to_group(&"rojan_ears")
	add_to_group(PlayerCombat.COMBATANT_GROUP)
	collision_layer = 4
	collision_mask = 0
	var shape := SphereShape3D.new()
	shape.radius = float(def.radius) * size()
	var cs := CollisionShape3D.new()
	cs.shape = shape
	cs.position.y = float(def.aim) * size()
	add_child(cs)
	_build_model()
	_think = rng.randf() * THINK
	_play("idle")


func is_predator() -> bool:
	return def.get("predator", false)


func size() -> float:
	return HerdBody.CHILD if young else 1.0


## Something that stands up for itself: a bear or a boar.
func is_proud() -> bool:
	return def.has("guard") and not young


func is_alive() -> bool:
	return state != State.DEAD


func combat_candidate() -> Dictionary:
	return {"pos": global_position, "radius": float(def.radius) * size()}


func health_fraction() -> float:
	return health / max_health


## The point a shooter aims at, and how close a round must pass
## (Firearm.pick reads both), so a hare is a small mark.
func aim_point() -> Vector3:
	return global_position + Vector3.UP * float(def.aim) * size()


var hit_radius: float:
	get:
		return float(def.get("hit", 0.4)) * size()


func head_point() -> Vector3:
	return body.head() 


func display_name() -> String:
	return ("Young " + str(def.name).to_lower()) if young else str(def.name)


func take_hit(hit: Hit) -> bool:
	if state == State.DEAD:
		return false
	health = maxf(0.0, health - hit.amount)
	Events.damage_number.emit(hit.point, hit.amount, hit.crit, Color(1.0, 0.85, 0.4) if hit.crit else Color.WHITE)
	if hit.source and is_instance_valid(hit.source):
		_killer = hit.source
	if hurt_at == Vector3.INF:
		hurt_at = global_position
	if health <= 0.0:
		_die()
		return true
	# wounded: it bleeds until it drops (a light wound bleeds slowly)
	bleeding += float(def.bleed) * clampf(hit.amount / max_health * 3.0, 0.5, 3.0)
	_drop_blood()
	var from: Vector3 = hit.source.global_position if hit.source and is_instance_valid(hit.source) else global_position - facing
	if (is_predator() or is_proud()) and not young and health > max_health * 0.3 and hit.source is Node3D:
		threat = hit.source
		state = State.CHASE
	else:
		_bolt(from)
	return true


## A shot was heard at `at`, carrying `reach` metres.
func heard_shot(shooter: Node3D, at: Vector3, reach: float) -> void:
	if state == State.DEAD or not can_process() or shooter == self:
		return
	if global_position.distance_to(at) > reach * HEAR_SHARE:
		return
	if is_predator():
		if state in [State.PROWL, State.STALK, State.EAT, State.REST] and global_position.distance_to(at) < float(def.chase):
			threat = shooter
			state = State.CHASE
		elif state != State.CHASE:
			_bolt(at)
		return
	_bolt(at)


## Run from `from`, and the herd with it.
func _bolt(from: Vector3, spread := true) -> void:
	if state == State.DEAD:
		return
	threat_at = from
	_flee_t = FLEE_TIME
	prey = null
	if state != State.FLEE:
		state = State.FLEE
		_graze_to = Vector3.INF
		_play("run")
		did.emit(self, "run")
	if spread and herd != "":
		for a: Node in get_tree().get_nodes_in_group(&"rojan_animal"):
			var o := a as RojanAnimal
			if o != self and o.herd == herd and o.state != State.FLEE and o.is_alive():
				o._bolt(from, false)


# --- senses -------------------------------------------------------------

## How far away `who` is seen (WildSenses).
func sees(who: Node3D) -> bool:
	return WildSenses.sees(self, who)


func _look_around() -> void:
	var seen: Node3D = null
	var best := INF
	for h in WildSenses.hunters(self):
		var d := global_position.distance_to(h.global_position)
		if d < best and sees(h):
			best = d
			seen = h
	var smelled := false
	if seen == null and not is_predator() and wind != Vector2.ZERO:
		var me := Vector2(global_position.x, global_position.z)
		for h in WildSenses.hunters(self):
			if h is Player and Hunting.smells(me, Vector2(h.global_position.x, h.global_position.z), wind, float(def.nose) * WildAir.scent()):
				seen = h
				smelled = true
	match state:
		State.FLEE:
			if seen:
				threat_at = seen.global_position
				_flee_t = FLEE_TIME
		State.HIDE:
			if seen and best < HIDDEN:
				_bolt(seen.global_position)
		State.CHASE:
			WildHunter.mind_the_chase(self)
		State.GUARD:
			WildHunter.stand_guard(self, seen, best)
		_:
			if is_predator():
				if seen and best < float(def.chase):
					threat = seen
					state = State.CHASE
					attacked = true
				elif state != State.EAT:
					WildHunter.look_for_prey(self)
			elif is_proud():
				if seen and not smelled and best < WildSenses.guards(self):
					threat = seen
					_warn = 0.0
					state = State.GUARD
					did.emit(self, "warn")
				elif seen:
					_leave(seen.global_position)
			else:
				_be_wary(seen, smelled, best)


## Someone is about: it stops, looks, and runs when it is sure. A scent or a
## sound alone takes longer to believe than a sight.
func _be_wary(seen: Node3D, smelled: bool, best: float) -> void:
	if seen == null:
		var heard := WildSenses.heard(self)
		if heard != Vector3.INF:
			_noticed += THINK * 0.45
			threat_at = heard
			threat = null
			if state != State.ALERT:
				state = State.LISTEN
				_play("look")
			if _noticed >= NOTICE * 2.0:
				_bolt(heard)
			return
		_noticed = maxf(0.0, _noticed - THINK)
		if state in [State.ALERT, State.LISTEN]:
			if _noticed <= 0.0:
				state = State.GRAZE
		elif not (def.get("hunts", []) as Array).is_empty() and state != State.EAT:
			WildHunter.look_for_prey(self)
		return
	# close up, or a hunter that keeps coming, sends it running
	_noticed += THINK * (0.6 if smelled else (2.0 if best < float(def.sight) * 0.35 else 1.0))
	threat = seen
	if state != State.ALERT:
		state = State.ALERT
		_play("look")
	if _noticed >= NOTICE:
		_bolt(seen.global_position)


## Goes off at a walk, its back to whoever it is.
func _leave(from: Vector3) -> void:
	threat = null
	state = State.GRAZE
	var away := Vector3(global_position.x - from.x, 0.0, global_position.z - from.z).normalized()
	_go(global_position + away * 45.0, "walk")


func calm() -> State:
	return State.PROWL if is_predator() else State.GRAZE


# --- body ---------------------------------------------------------------

func _physics_process(delta: float) -> void:
	if wildlife and is_instance_valid(wildlife.focus) and global_position.distance_to(wildlife.focus.global_position) > STEADY:
		_owed += delta
		if (Engine.get_physics_frames() + _ticks) % 3 != 0:
			return
		delta = _owed
	_owed = 0.0
	var way := atan2(facing.x, facing.z)
	body.step(delta, _hv.length(), wrapf(way - _was, -PI, PI) / maxf(delta, 0.001), terrain.height if terrain else Callable())
	_was = way
	if state == State.DEAD:
		return
	_think -= delta
	if _think <= 0.0:
		_think = THINK
		_look_around()
	if bleeding > 0.0:
		health -= bleeding * delta
		if health <= 0.0:
			health = 0.0
			_die()
			return
	_bite = maxf(0.0, _bite - delta)
	mind.step(delta, _hv.length())
	_puff = clampf(_puff - delta / float(def.wind_secs) if _hv.length() > float(def.run) * 0.5 else _puff + delta / 35.0, 0.0, 1.0)
	_move(_want(delta), delta)


## How it means to move now.
func _want(delta: float) -> Vector3:
	match state:
		State.GRAZE, State.PROWL, State.DRINK, State.REST:
			return WildLife.live(self, delta)
		State.ALERT, State.GUARD:
			if threat and is_instance_valid(threat):
				_turn_to(threat.global_position - global_position, delta, 3.0)
		State.LISTEN:
			_turn_to(threat_at - global_position, delta, 2.0)
		State.FLEE:
			_flee_t -= delta
			var away := global_position - threat_at
			away.y = 0.0
			if away.length() < 0.1:
				away = facing
			if _flee_t <= 0.0 and bleeding <= 0.0:
				_noticed = 0.0
				_graze_t = 0.0
				home = home.lerp(global_position, 0.5)       # and keeps away from there a while
				state = calm()
				_play("idle")
				if def.get("hides", false):
					state = State.HIDE
					_graze_t = rng.randf_range(15.0, 30.0)
					_play("rest")
			return WildLife.keep_on_map(self, away.normalized()) * _fast()
		State.HIDE:
			_graze_t -= delta
			if _graze_t <= 0.0:
				state = State.GRAZE
		State.STALK:
			if is_instance_valid(prey):
				var to := prey.global_position - global_position
				to.y = 0.0
				return to.normalized() * float(def.walk) * 1.3
		State.CHASE:
			return WildHunter.chase(self)
		State.EAT:
			_meal -= delta
			if _meal <= 0.0:
				mind.hunger = 0.0
				state = calm()
				_play("idle")
	return Vector3.ZERO


## Its fastest just now: one that has run itself out of breath is slower.
func _fast() -> float:
	return float(def.run) * (0.85 if young else 1.0) * lerpf(0.6, 1.0, smoothstep(0.0, 0.3, _puff))


## Walks to `at`, for a minute at most.
func _go(at: Vector3, what: String) -> void:
	if Vector2(at.x, at.z).length() >= MAP_EDGE:
		return
	activity = what
	_graze_to = at
	_graze_t = 60.0
	if state in [State.REST, State.DRINK]:
		state = calm()
	_play("idle")


func _move(want: Vector3, delta: float) -> void:
	_hv = _hv.move_toward(want, delta * (14.0 if want.length() > _hv.length() else 8.0))
	var p := global_position + _hv * delta
	if terrain:
		p.y = terrain.height(p.x, p.z)
	global_position = p
	velocity = _hv
	if _hv.length() > 0.2:
		_turn_to(_hv, delta, 5.0)
	if bleeding > 0.0 and (_last_blood == Vector3.INF or global_position.distance_to(_last_blood) > BLOOD_EVERY):
		_drop_blood()


func _turn_to(dir: Vector3, delta: float, rate: float) -> void:
	var flat := Vector3(dir.x, 0.0, dir.z)
	if flat.length() < 0.01:
		return
	facing = facing.slerp(flat.normalized(), clampf(rate * delta, 0.0, 1.0)).normalized()
	body.rotation.y = atan2(facing.x, facing.z)


func _drop_blood() -> void:
	if blood_marks >= BLOOD_MAX or not is_inside_tree():
		return
	blood_marks += 1
	_last_blood = global_position
	var p := global_position + Vector3(rng.randf_range(-0.2, 0.2), 0.03, rng.randf_range(-0.2, 0.2))
	if terrain:
		p.y = terrain.height(p.x, p.z) + 0.03
	WildBlood.drop(get_parent(), p, rng.randf_range(0.12, 0.22) * (1.0 if species != "hare" else 0.6), rng.randf() * TAU)


func _die() -> void:
	state = State.DEAD
	bleeding = 0.0
	threat = null
	_hv = Vector3.ZERO
	velocity = Vector3.ZERO
	collision_layer = 0
	remove_from_group(PlayerCombat.COMBATANT_GROUP)
	remove_from_group(&"rojan_ears")
	_play("death")
	_drop_blood()
	carcass = Interactable.create("Take %s" % display_name().to_lower(), maxf(1.4, float(def.radius) * 3.0), 1.6)
	carcass.name = "Carcass"
	add_child(carcass)
	carcass.interacted.connect(take)
	died.emit(self)


## Picked up by a hunter: the body goes with them.
func take(by: Node3D) -> void:
	if state != State.DEAD or carcass == null:
		return
	carcass.enabled = false
	taken.emit(self, by)
	queue_free()


# --- model --------------------------------------------------------------

## Every species' model, for loading in the background (S7, RojanPreload).
static func model_paths() -> Array:
	return WildKinds.files()


func _build_model() -> void:
	body = (HareBody.new() if species == "hare" else HerdBody.new()).setup(str(def.body), rng.randi(), young)
	model = body
	add_child(body)
	_was = atan2(facing.x, facing.z)
	body.rotation.y = _was


func _play(key: String) -> void:
	body.mood = {"eat": HerdBody.Mood.GRAZE, "look": HerdBody.Mood.LOOK, "death": HerdBody.Mood.DEAD, "rest": HerdBody.Mood.REST}.get(key, HerdBody.Mood.STAND)
