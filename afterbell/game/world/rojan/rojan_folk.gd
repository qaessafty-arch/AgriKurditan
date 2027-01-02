class_name RojanFolk
extends Node3D
## The people of a village: they pour and drink tea, carry water, see to the
## harvest and the garden (RojanRound, laid out by RojanDaily), stand by their
## doors and walk the lanes. When shots fall near they run indoors, or get down where
## they are, and come out once it has been quiet. No team, no body to hit,
## the soldiers do not see them, and each player's machine moves its own (nothing is sent
## in co-op). They work only near the player and go in after dark.

const NEAR := 140.0
const DRESS_FROM := 320.0     ## their clothes are cut from this far off
const SPEED := 1.25
const HOURS := Vector2(5.5, 20.5)
const FRIGHT := 190.0         ## metres from the village at which a shot frightens
const QUIET := 22.0           ## seconds without a shot before they come out
const RUN := 4.4

const STEP_MOST := 6            ## frames between two steps of someone out of sight, at most
var people: Array[Node3D] = []
var _models: Array[CharacterModel] = []
var _owed := PackedFloat32Array()   ## seconds each has yet to live through
var _turn := 0
var doors := PackedVector2Array()   ## where they can run inside
var terrain: RojanTerrain
var dress := "villager"      ## whose clothes they wear (RegionalDress)
var jobs: Array[RojanRound] = []    ## work, given out before the doors and lanes
var table := {}              ## the tea table's two free places (RojanDaily._tea)
var goods: Node3D            ## put away when they go in (a market's wares)
var roofed := false          ## they stand under a roof: on a phone they cast no shadow of their own
var _walks: Array = []
var _spots: Array = []       ## [Vector2, facing, clip]
var _count := 0
var _side := ""
var _t := 0.0
var _cut := 0                ## looks of `dress` already on their way
var _dressed := false
var _alarm := 0.0            ## seconds until it is calm again


## Remembers who lives here; nobody is made until someone comes near.
func setup(t: RojanTerrain, centre: Vector2, count: int, walks: Array, spots: Array, p_doors := PackedVector2Array()) -> RojanFolk:
	terrain = t
	position = Vector3(centre.x, 0.0, centre.y)
	_count = count
	_walks = walks
	_spots = spots
	doors = p_doors
	return self


func _ready() -> void:
	add_to_group(&"rojan_ears")


## A shot was fired (the same call the soldiers get).
func heard_shot(_shooter: Node3D, from: Vector3, reach: float) -> void:
	if not visible or Vector2(from.x - position.x, from.z - position.z).length() > minf(reach, FRIGHT):
		return
	var fresh := _alarm <= 0.0
	_alarm = QUIET
	if fresh:
		for p in people:
			_scare(p)


## Picks where `p` hides: the nearest door it can run straight to, else it
## gets down on the spot.
func _scare(p: Node3D) -> void:
	if not p.has_meta("back"):       # still on the way back: home is where it was
		p.set_meta("home", at(p))
		p.set_meta("home_yaw", p.rotation.y)
		p.set_meta("home_lift", p.position.y - terrain.height(at(p).x, at(p).y))
	(p.get_meta("animator") as PlayerAnimator).ease_idle(&"Idle")
	place(p, at(p))              # up off the bench
	var from := p.global_position + Vector3.UP * 0.9
	var best := Vector2.INF
	for d in doors:
		var here := Vector2(from.x, from.z)
		if best != Vector2.INF and d.distance_to(here) >= best.distance_to(here):
			continue
		var to := Vector3(d.x, terrain.height(d.x, d.y) + 0.9, d.y)
		var stop := from.move_toward(to, maxf(0.0, from.distance_to(to) - 0.8))
		if get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, stop, 1)).is_empty():
			best = d
	p.set_meta("shelter", best)
	if best == Vector2.INF:
		(p.get_meta("animator") as PlayerAnimator).set_mode("crouch")


## Running for the door, inside, or down on the ground.
func _hide(p: Node3D, delta: float) -> void:
	var an: PlayerAnimator = p.get_meta("animator")
	var to: Vector2 = p.get_meta("shelter")
	if to == Vector2.INF or not p.visible:
		an.update_locomotion(0.0, true, 0.0)
		return
	var q := at(p)
	if q.distance_to(to) < 0.6:
		p.visible = false      # in, and the door is shut
		return
	var d := (to - q).normalized()
	place(p, q + d * minf(RUN * delta, q.distance_to(to)))
	p.rotation.y = lerp_angle(p.rotation.y, atan2(d.x, d.y), minf(1.0, delta * 9.0))
	an.update_locomotion(RUN, true, 0.0)


## Quiet again: out of the door and back to what they were doing.
func _calm() -> void:
	for p in people:
		if not p.has_meta("shelter"):
			continue
		p.visible = true
		(p.get_meta("animator") as PlayerAnimator).set_mode("ground")
		p.remove_meta("shelter")
		p.set_meta("back", true)


func sheltering() -> int:
	return people.filter(func(p: Node3D) -> bool: return p.has_meta("shelter")).size()


func _process(delta: float) -> void:
	_t -= delta
	if _t <= 0.0:
		_t = 0.5
		var cam := get_viewport().get_camera_3d()
		var here := cam != null and Vector2(cam.global_position.x - position.x, cam.global_position.z - position.z).length() < NEAR
		var hour := float(Campaign.world.hour)
		if not _dressed and dress != "villager" and cam != null and Vector2(cam.global_position.x - position.x, cam.global_position.z - position.z).length() < DRESS_FROM:
			_dress_next()
		visible = here and hour > HOURS.x and hour < HOURS.y
		if goods:
			goods.visible = hour > HOURS.x and hour < HOURS.y
		if visible and people.size() < _count:
			_t = 0.05                # one a step, so arriving never hitches
			_add(people.size())
	if not visible:
		return
	if _alarm > 0.0:
		_alarm -= delta
		if _alarm <= 0.0:
			_calm()
	_owed.resize(people.size())
	_turn += 1
	for i in people.size():
		var p := people[i]
		# whoever is far off or out of sight takes several steps' time at once
		_owed[i] += delta
		if (_turn + i) % mini(_models[i].every(), STEP_MOST) != 0 and _alarm <= 0.0:
			continue
		var dt := _owed[i]
		_owed[i] = 0.0
		if p.has_meta("shelter"):
			_hide(p, dt)
			_carry(p)
		elif p.has_meta("back"):
			_go_back(p, dt)
			_carry(p)
		else:
			_step(p, dt)


## Walks back to where the shot found them.
func _go_back(p: Node3D, delta: float) -> void:
	var to: Vector2 = p.get_meta("home")
	var q := at(p)
	if q.distance_to(to) < 0.2:
		p.remove_meta("back")
		p.rotation.y = p.get_meta("home_yaw")
		place(p, to, p.get_meta("home_lift"))
		if p.has_meta("round"):
			(p.get_meta("round") as RojanRound).resume(p)
		return
	var d := (to - q).normalized()
	place(p, q + d * minf(SPEED * delta, q.distance_to(to)))
	p.rotation.y = lerp_angle(p.rotation.y, atan2(d.x, d.y), minf(1.0, delta * 5.0))
	(p.get_meta("animator") as PlayerAnimator).update_locomotion(SPEED, true, 0.0)


## Cuts one of this place's looks a step while someone is still on the way
## here, so that nobody waits for clothes on arrival.
func _dress_next() -> void:
	var need := mini(_count, FieldClothes.MANY)
	CharacterModel.prewarm(dress, str(_cut))
	_cut += 1
	_dressed = _cut >= need


func _add(i: int) -> void:
	var p := Node3D.new()
	p.name = "Villager_%d" % i
	var model := CharacterModel.new()
	model.outfit = dress
	model.crowd = true
	model.outfit_variant = str(i % FieldClothes.MANY)
	model.scale = Vector3.ONE * lerpf(0.955, 1.035, fposmod(i * 0.618 + 0.4, 1.0))      # nobody is as tall as the next
	p.add_child(model)
	add_child(p)
	var an := PlayerAnimator.new()
	p.add_child(an)
	an.setup(model)
	p.set_meta("animator", an)
	# the first walks the lanes, then the work is given out, then the rest
	var job := i - (0 if _walks.is_empty() else 1)
	if job >= 0 and job < jobs.size():
		p.set_meta("round", jobs[job])
		jobs[job].start(self, p, model)
	elif i % 2 == 0 and not _walks.is_empty():
		var walk: PackedVector2Array = _walks[(i / 2) % _walks.size()]
		p.set_meta("walk", walk)
		p.set_meta("leg", 1 + i % (walk.size() - 1))
		p.set_meta("dir", 1)
		p.set_meta("rest", 0.0)
		if i >= 16:
			# a crowd: nobody treads the very same line, all keep in the lane
			p.set_meta("beside", Vector2.from_angle(i * 2.399963) * 0.85)
		place(p, walk[i % (walk.size() - 1)] + (p.get_meta("beside", Vector2.ZERO) as Vector2))
	elif not _spots.is_empty():
		var spot: Array = _spots[(i / 2) % _spots.size()]
		var stay := RojanRound.new("", [RojanRound.stop(spot[0], spot[1], spot[2])])
		p.set_meta("round", stay)
		stay.start(self, p, model)
	if roofed and Settings.phone_value(true, false):
		for mi: MeshInstance3D in p.find_children("*", "MeshInstance3D", true, false):
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	people.append(p)
	_models.append(model)


## Puts `p` at q (x, z), `lift` above the ground there.
func place(p: Node3D, q: Vector2, lift := 0.0) -> void:
	p.position = Vector3(q.x - position.x, terrain.height(q.x, q.y) + lift, q.y - position.z)


func at(p: Node3D) -> Vector2:
	return Vector2(p.position.x + position.x, p.position.z + position.z)


func _carry(p: Node3D) -> void:
	if p.has_meta("round"):
		(p.get_meta("round") as RojanRound).carry(p)


## Shots fell here lately.
func frightened() -> bool:
	return _alarm > 0.0


## Whoever has the kettle stands at the table.
func pouring() -> bool:
	return jobs.any(func(r: RojanRound) -> bool: return r.role == "server" and not r.walking and r.i in [1, 4])


## A guest has sat down: whoever has the kettle comes to pour.
func serve() -> void:
	for r in jobs:
		if r.role == "server":
			r.call_to(1)


func _step(p: Node3D, delta: float) -> void:
	var an: PlayerAnimator = p.get_meta("animator")
	var speed := 0.0
	if p.has_meta("round"):
		speed = (p.get_meta("round") as RojanRound).step(self, p, delta)
	elif p.has_meta("walk"):
		var rest: float = p.get_meta("rest")
		if rest > 0.0:
			p.set_meta("rest", rest - delta)
		else:
			speed = SPEED
			var walk: PackedVector2Array = p.get_meta("walk")
			var leg: int = p.get_meta("leg")
			var q := at(p)
			var to := walk[leg] + (p.get_meta("beside", Vector2.ZERO) as Vector2) - q
			if to.length() < 0.3:
				var dir: int = p.get_meta("dir")
				if leg + dir < 0 or leg + dir >= walk.size():
					dir = -dir
					p.set_meta("dir", dir)
					p.set_meta("rest", randf_range(4.0, 11.0))
				p.set_meta("leg", leg + dir)
			else:
				place(p, q + to.normalized() * minf(SPEED * delta, to.length()))
				p.rotation.y = lerp_angle(p.rotation.y, atan2(to.x, to.y), minf(1.0, delta * 5.0))
	an.update_locomotion(speed, true, 0.0)
