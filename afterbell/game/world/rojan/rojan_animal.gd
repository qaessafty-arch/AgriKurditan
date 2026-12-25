class_name RojanAnimal
extends CharacterBody3D
## A wild animal of Rojan's hunting grounds (docs/ROJAN.md, Stage 3): a
## doe or a stag of a deer herd, a hare, or a wolf of a pack.
##
## Game animals graze, look up, and run from what they see or hear: a
## standing hunter is seen from twice as far as a crouching one, and a
## gunshot sends every animal within its reach running away from it (a
## herd runs together). A hit that does not kill leaves the animal bleeding:
## it runs, leaves a blood trail on the ground, and drops when the wound
## has bled it out. A dead animal can be taken ("Take") and handed in at
## the Hunting Lodge (RojanWildlife).
##
## Wolves are predators: a pack prowls, closes on a hunter it sees within
## its reach and bites; a wolf hurt badly enough breaks off and runs.
##
## Like the soldiers, animals stand on RojanTerrain.height() rather than
## physics ground, since the ground's collision only exists round the
## player. The deer are this project's own (`body`: HerdBody moves them); the
## hare is a low-poly CC0 model, a placeholder, and the wolf is the story's.

signal died(animal: RojanAnimal)
signal taken(animal: RojanAnimal, by: Node3D)

enum State { GRAZE, ALERT, FLEE, PROWL, CHASE, DEAD }

const DIR := "res://assets/rojan/animals/"
## Everything a species is. scale: model to metres; sight and flee in
## metres; aim: the body's centre above the feet, hit: its radius for a
## bullet; head: the bone a head shot must pass; clips map our names to the
## model's; tex maps a material name to its texture (the GLBs import white),
## colors gives a flat-coloured material its colour, and tint warms or darkens
## every surface (under strong sun the raw colours read too pale).
const SPECIES := {
	"doe": {"name": "Doe", "game": true, "body": "doe",
		"health": 70.0, "walk": 1.1, "run": 11.0, "sight": 95.0, "flee": 90.0, "bleed": 4.0,
		"aim": 0.8, "hit": 0.38, "radius": 0.45},
	"stag": {"name": "Stag", "game": true, "body": "stag",
		"health": 110.0, "walk": 1.1, "run": 10.5, "sight": 110.0, "flee": 100.0, "bleed": 4.0,
		"aim": 0.94, "hit": 0.45, "radius": 0.55},
	"hare": {"name": "Hare", "game": true, "model": DIR + "hare/hare.glb", "scale": 0.042,
		"health": 18.0, "walk": 0.6, "run": 12.0, "sight": 45.0, "flee": 50.0, "bleed": 3.0,
		"aim": 0.3, "hit": 0.22, "radius": 0.2, "head": "Head",
		"clips": {"idle": "Sitting_000", "eat": "Sitting_001", "look": "Guarding", "run": "Running", "death": "Dying_000"},
		"run_clip_speed": 9.0,
		"tex": {"Fur": DIR + "hare/hare-fur.png", "Fur.001": DIR + "hare/hare-skin.png"}},
	"wolf": {"name": "Wolf", "game": true, "predator": true, "model": "res://assets/creatures/Wolf_UAA.glb", "scale": 0.36,
		"health": 90.0, "walk": 1.6, "run": 8.5, "sight": 70.0, "flee": 120.0, "bleed": 3.0,
		"aim": 0.65, "hit": 0.4, "radius": 0.45, "head": "Head",
		"damage": 12.0, "reach": 1.8, "bite_every": 1.3, "chase": 60.0,
		"clips": {"idle": "Idle", "eat": "Eating", "look": "Idle_2_HeadLow", "walk": "Walk", "run": "Gallop",
			"attack": "Attack", "death": "Death"},
		"run_clip_speed": 8.0, "tex": {}, "tint": Color(0.86, 0.79, 0.7)},
}
const TEAM := &"wild"
const THINK := 0.25
const LOW_SIGHT := 0.5         ## a crouching hunter is seen from this share of the range
const NOTICE := 1.2            ## seconds of looking before a deer bolts
const HEAR_SHARE := 0.8        ## a shot is heard this far into its reach
const FLEE_TIME := 9.0
const BLOOD_EVERY := 2.0       ## metres between blood marks
const BLOOD_MAX := 80
const HOME_LEASH := 260.0      ## grazing never strays further than this from home
const MAP_EDGE := 1850.0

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
var anim: AnimationPlayer
var body: HerdBody              ## the deer: made and moved here, no clips
var carcass: Interactable
var rng := RandomNumberGenerator.new()
var blood_marks := 0
var attacked := false           ## a predator that came for someone of itself
var hurt_at := Vector3.INF      ## where the first wound was given
var killer: Node3D:
	get:
		return _killer if is_instance_valid(_killer) else null

var _clips := {}
var _think := 0.0
var _noticed := 0.0
var _flee_t := 0.0
var _graze_to := Vector3.INF
var _graze_t := 0.0
var _bite := 0.0
var _hv := Vector3.ZERO
var _last_blood := Vector3.INF
var _skeleton: Skeleton3D
var _head_bone := -1
var _mats: Array[StandardMaterial3D] = []
var _killer: Node3D
var _was := 0.0


## Configure before adding to the tree.
func setup(p_species: String, at: Vector3, seed_value: int, p_herd := "") -> RojanAnimal:
	species = p_species if SPECIES.has(p_species) else "doe"
	def = SPECIES[species]
	rng.seed = seed_value
	max_health = float(def.health)
	health = max_health
	herd = p_herd
	home = at
	position = at
	facing = Vector3.FORWARD.rotated(Vector3.UP, rng.randf() * TAU)
	state = State.PROWL if is_predator() else State.GRAZE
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
	shape.radius = float(def.radius)
	var cs := CollisionShape3D.new()
	cs.shape = shape
	cs.position.y = float(def.aim)
	add_child(cs)
	_build_model()
	_think = rng.randf() * THINK
	_play("idle")


func is_predator() -> bool:
	return def.get("predator", false)


func is_alive() -> bool:
	return state != State.DEAD


func combat_candidate() -> Dictionary:
	return {"pos": global_position, "radius": float(def.radius)}


func health_fraction() -> float:
	return health / max_health


## The point a shooter aims at, and how close a round must pass
## (Firearm.pick reads both), so a hare is a small mark.
func aim_point() -> Vector3:
	return global_position + Vector3.UP * float(def.aim)


var hit_radius: float:
	get:
		return float(def.get("hit", 0.4))


func head_point() -> Vector3:
	if body:
		return body.head()
	if _skeleton and _head_bone >= 0:
		return _skeleton.global_transform * _skeleton.get_bone_global_pose(_head_bone).origin
	return global_position + Vector3.UP * float(def.aim) * 1.4 + facing * float(def.radius) * 2.0


func display_name() -> String:
	return str(def.name)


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
	if is_predator() and health > max_health * 0.3 and hit.source is Node3D:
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
		if state == State.PROWL and global_position.distance_to(at) < float(def.chase):
			threat = shooter
			state = State.CHASE
		return
	_bolt(at)


## Run from `from`, and the herd with it.
func _bolt(from: Vector3, spread := true) -> void:
	if state == State.DEAD:
		return
	threat_at = from
	_flee_t = FLEE_TIME
	if state != State.FLEE:
		state = State.FLEE
		_play("run", 1.0, 0.15)
	if spread and herd != "":
		for a: Node in get_tree().get_nodes_in_group(&"rojan_animal"):
			var o := a as RojanAnimal
			if o != self and o.herd == herd and o.state != State.FLEE and o.is_alive():
				o._bolt(from, false)


# --- senses -------------------------------------------------------------

## Who an animal is wary of: the player and the soldiers.
func _hunters() -> Array[Node3D]:
	var out: Array[Node3D] = []
	for p: Node in get_tree().get_nodes_in_group(&"player"):
		if p is Node3D and p.call(&"is_alive"):
			out.append(p as Node3D)
	if not is_predator():
		for s: Node in get_tree().get_nodes_in_group(&"rojan_soldier"):
			var o := s as RojanSoldier
			if o.is_alive() and o.can_process():
				out.append(o)
	return out


## How far away `who` is seen: less when it crouches, nothing past a
## ridge (the analytic terrain line).
func sees(who: Node3D) -> bool:
	var reach := float(def.sight)
	if who.get(&"crouching") == true:
		reach *= LOW_SIGHT
	var v: Variant = who.get(&"velocity")
	if v is Vector3 and Vector2((v as Vector3).x, (v as Vector3).z).length() < 0.5:
		reach *= 0.8   # a still figure is harder to pick out
	var d := global_position.distance_to(who.global_position)
	if d > reach:
		return false
	return RojanSoldier.clear_terrain(global_position + Vector3.UP * float(def.aim) * 1.3,
			who.global_position + Vector3.UP * 1.2)


func _look_around() -> void:
	var seen: Node3D = null
	var best := INF
	for h in _hunters():
		var d := global_position.distance_to(h.global_position)
		if d < best and sees(h):
			best = d
			seen = h
	var smelled := false
	if seen == null and not is_predator() and wind != Vector2.ZERO:
		var me := Vector2(global_position.x, global_position.z)
		for h in _hunters():
			if h is Player and Hunting.smells(me, Vector2(h.global_position.x, h.global_position.z), wind):
				seen = h
				smelled = true
	match state:
		State.GRAZE, State.ALERT:
			if seen == null:
				_noticed = maxf(0.0, _noticed - THINK)
				if state == State.ALERT and _noticed <= 0.0:
					state = State.GRAZE
				return
			# close up, or a hunter that keeps coming, sends it running
			# a scent alone takes longer to believe than a sight
			_noticed += THINK * (0.6 if smelled else (2.0 if best < float(def.sight) * 0.35 else 1.0))
			threat = seen
			if state == State.GRAZE:
				state = State.ALERT
				_play("look", 1.0, 0.2)
			if _noticed >= NOTICE:
				_bolt(seen.global_position)
		State.FLEE:
			if seen:
				threat_at = seen.global_position
				_flee_t = FLEE_TIME
		State.PROWL:
			if seen and best < float(def.chase):
				threat = seen
				state = State.CHASE
				attacked = true
		State.CHASE:
			if threat == null or not is_instance_valid(threat) or not threat.call(&"is_alive") \
					or global_position.distance_to(threat.global_position) > float(def.chase) * 1.6:
				threat = null
				state = State.PROWL


# --- body ---------------------------------------------------------------

func _physics_process(delta: float) -> void:
	if body:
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
	var want := Vector3.ZERO
	match state:
		State.GRAZE, State.PROWL:
			want = _wander(delta)
		State.ALERT:
			if threat and is_instance_valid(threat):
				_turn_to(threat.global_position - global_position, delta, 3.0)
		State.FLEE:
			_flee_t -= delta
			var away := global_position - threat_at
			away.y = 0.0
			if away.length() < 0.1:
				away = facing
			want = _keep_on_map(away.normalized()) * float(def.run)
			if _flee_t <= 0.0 and bleeding <= 0.0:
				state = State.GRAZE
				_noticed = 0.0
				_play("idle")
		State.CHASE:
			want = _chase(delta)
	_move(want, delta)


func _wander(delta: float) -> Vector3:
	_graze_t -= delta
	if _graze_t <= 0.0:
		_graze_t = rng.randf_range(4.0, 11.0)
		if rng.randf() < 0.45:
			var p := home + Vector3(rng.randf_range(-1, 1), 0, rng.randf_range(-1, 1)) * HOME_LEASH * 0.35
			_graze_to = p if Vector2(p.x, p.z).length() < MAP_EDGE else Vector3.INF
		else:
			_graze_to = Vector3.INF
			_play("eat" if rng.randf() < 0.6 else "idle", 1.0, 0.3)
	if _graze_to == Vector3.INF:
		return Vector3.ZERO
	var to := _graze_to - global_position
	to.y = 0.0
	if to.length() < 1.0:
		_graze_to = Vector3.INF
		_play("eat", 1.0, 0.3)
		return Vector3.ZERO
	return to.normalized() * float(def.walk)


func _chase(_delta: float) -> Vector3:
	if threat == null or not is_instance_valid(threat):
		state = State.PROWL
		return Vector3.ZERO
	var to := threat.global_position - global_position
	to.y = 0.0
	var reach := float(def.reach)
	if to.length() <= reach:
		_turn_to(to, 0.1, 20.0)
		if _bite <= 0.0:
			_bite = float(def.bite_every)
			_play("attack", 1.2, 0.1)
			var hit := Hit.make(float(def.damage) * Difficulty.value("damage"), Hit.Kind.LIGHT, self, to.normalized() * 3.0, 0.3)
			hit.point = threat.global_position + Vector3.UP
			threat.call(&"take_hit", hit)
			Sfx.play_at(&"hollow_windup", global_position, -6.0, rng.randf_range(0.9, 1.1))
		return Vector3.ZERO
	return to.normalized() * float(def.run)


func _keep_on_map(dir: Vector3) -> Vector3:
	var p := global_position + dir * 20.0
	if Vector2(p.x, p.z).length() > MAP_EDGE:
		return (-Vector3(global_position.x, 0, global_position.z)).normalized()
	return dir


func _move(want: Vector3, delta: float) -> void:
	_hv = _hv.move_toward(want, delta * (14.0 if want.length() > _hv.length() else 8.0))
	var p := global_position + _hv * delta
	if terrain:
		p.y = terrain.height(p.x, p.z)
	global_position = p
	velocity = _hv
	var sp := _hv.length()
	if sp > 0.2:
		_turn_to(_hv, delta, 5.0)
		if sp > float(def.walk) * 1.5:
			_play("run", sp / float(def.get("run_clip_speed", 1.0)), 0.15)
		elif _clips.has("walk"):
			_play("walk", 1.0, 0.2)
		else:
			_play("run", maxf(0.3, sp / float(def.get("run_clip_speed", 1.0))), 0.2)
	elif anim and anim.current_animation == _clips.get("run", "") and state != State.ALERT:
		_play("idle", 1.0, 0.3)
	if bleeding > 0.0 and (_last_blood == Vector3.INF or global_position.distance_to(_last_blood) > BLOOD_EVERY):
		_drop_blood()
	if model:
		model.rotation.y = atan2(facing.x, facing.z)


func _turn_to(dir: Vector3, delta: float, rate: float) -> void:
	var flat := Vector3(dir.x, 0.0, dir.z)
	if flat.length() < 0.01:
		return
	facing = facing.slerp(flat.normalized(), clampf(rate * delta, 0.0, 1.0)).normalized()
	if model:
		model.rotation.y = atan2(facing.x, facing.z)


## A dark mark on the ground where a wounded animal passed.
func _drop_blood() -> void:
	if blood_marks >= BLOOD_MAX or not is_inside_tree():
		return
	blood_marks += 1
	_last_blood = global_position
	var m := MeshInstance3D.new()
	var q := QuadMesh.new()
	var s := rng.randf_range(0.12, 0.22) * (1.0 if species != "hare" else 0.6)
	q.size = Vector2(s, s * rng.randf_range(0.6, 1.0))
	q.orientation = PlaneMesh.FACE_Y
	m.mesh = q
	m.material_override = _blood_material()
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.visibility_range_end = 90.0
	var p := global_position + Vector3(rng.randf_range(-0.2, 0.2), 0.03, rng.randf_range(-0.2, 0.2))
	if terrain:
		p.y = terrain.height(p.x, p.z) + 0.03
	m.rotation.y = rng.randf() * TAU
	m.add_to_group(&"rojan_blood")
	get_parent().add_child(m)
	m.global_position = p
	get_tree().create_timer(240.0, false).timeout.connect(m.queue_free)


static var _blood: StandardMaterial3D

static func _blood_material() -> StandardMaterial3D:
	if _blood == null:
		_blood = StandardMaterial3D.new()
		_blood.albedo_color = Color(0.32, 0.03, 0.03)
		_blood.roughness = 0.45
	return _blood


func _die() -> void:
	state = State.DEAD
	bleeding = 0.0
	threat = null
	_hv = Vector3.ZERO
	velocity = Vector3.ZERO
	collision_layer = 0
	remove_from_group(PlayerCombat.COMBATANT_GROUP)
	remove_from_group(&"rojan_ears")
	_play("death", 1.0, 0.1)
	if anim and _clips.has("death"):
		anim.get_animation(_clips["death"]).loop_mode = Animation.LOOP_NONE
	_drop_blood()
	carcass = Interactable.create("Take %s" % str(def.name).to_lower(), maxf(1.4, float(def.radius) * 3.0), 1.6)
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
	var out := []
	for sp: String in SPECIES:
		var m := "%s/%s.glb" % [HerdBody.DIR, SPECIES[sp].body] if SPECIES[sp].has("body") else str(SPECIES[sp].model)
		if not out.has(m):
			out.append(m)
	return out


func _build_model() -> void:
	if def.has("body"):
		body = HerdBody.new().setup(str(def.body), rng.randi())
		model = body
		add_child(body)
		_was = atan2(facing.x, facing.z)
		model.rotation.y = _was
		return
	var ps := RojanPreload.fetch(str(def.model)) as PackedScene
	if ps == null:
		push_error("RojanAnimal: no model for %s" % species)
		return
	model = ps.instantiate() as Node3D
	model.name = "Model"
	model.scale = Vector3.ONE * float(def.scale)
	add_child(model)
	model.rotation.y = atan2(facing.x, facing.z)
	var tex: Dictionary = def.tex
	var colors: Dictionary = def.get("colors", {})
	var tint: Color = def.get("tint", Color.WHITE)
	for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		if String(mi.name).begins_with("Plane"):
			mi.visible = false   # the exporter's ground plane
			continue
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		mi.visibility_range_end = 260.0 if species != "hare" else 120.0
		for i in mi.mesh.get_surface_count():
			var src := mi.get_active_material(i)
			var mn := src.resource_name if src else ""
			if not tex.has(mn) and not colors.has(mn) and tint == Color.WHITE:
				continue
			var m := (src.duplicate() if src is StandardMaterial3D else StandardMaterial3D.new()) as StandardMaterial3D
			if tex.has(mn):
				m.albedo_texture = load(str(tex[mn]))
				m.albedo_color = Color.WHITE
			if colors.has(mn):
				m.albedo_color = colors[mn]
			m.albedo_color *= tint
			m.roughness = 0.9
			if mn == "Fur":
				# the hare's fur cards: alpha-tested, both faces
				m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
				m.alpha_scissor_threshold = 0.45
				m.cull_mode = BaseMaterial3D.CULL_DISABLED
			mi.set_surface_override_material(i, m)
			_mats.append(m)
	var sks := model.find_children("*", "Skeleton3D", true, false)
	if not sks.is_empty():
		_skeleton = sks[0]
		_head_bone = _skeleton.find_bone(str(def.head))
	var aps := model.find_children("*", "AnimationPlayer", true, false)
	if aps.is_empty():
		return
	anim = aps[0]
	var names := anim.get_animation_list()
	var clips: Dictionary = def.clips
	for k: String in clips:
		var want := str(clips[k])
		for n: String in names:
			if n == want or n.ends_with("|" + want):
				_clips[k] = n
				break
	for k: String in ["idle", "eat", "look", "walk", "run"]:
		if _clips.has(k):
			anim.get_animation(_clips[k]).loop_mode = Animation.LOOP_LINEAR


func _play(key: String, speed := 1.0, blend := 0.2) -> void:
	if body:
		body.mood = {"eat": HerdBody.Mood.GRAZE, "look": HerdBody.Mood.LOOK, "death": HerdBody.Mood.DEAD}.get(key, HerdBody.Mood.STAND)
		return
	if anim == null or not _clips.has(key):
		return
	var clip: String = _clips[key]
	if anim.current_animation != clip:
		anim.play(clip, blend)
	anim.speed_scale = speed


func has_clip(key: String) -> bool:
	return _clips.has(key)
