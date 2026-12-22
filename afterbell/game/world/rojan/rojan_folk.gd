class_name RojanFolk
extends Node3D
## The people of a village: they stand by their doors, talk by the well and
## walk the lanes. When shots fall near they run indoors, or get down where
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

var people: Array[Node3D] = []
var doors := PackedVector2Array()   ## where they can run inside
var terrain: RojanTerrain
var dress := "villager"      ## whose clothes they wear (RegionalDress)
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
func heard_shot(_shooter: Node3D, at: Vector3, reach: float) -> void:
	if not visible or Vector2(at.x - position.x, at.z - position.z).length() > minf(reach, FRIGHT):
		return
	var fresh := _alarm <= 0.0
	_alarm = QUIET
	if fresh:
		for p in people:
			_scare(p)


## Picks where `p` hides: the nearest door it can run straight to, else it
## gets down on the spot.
func _scare(p: Node3D) -> void:
	p.set_meta("home", Vector2(p.position.x + position.x, p.position.z + position.z))
	p.set_meta("home_yaw", p.rotation.y)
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
	var q := Vector2(p.position.x + position.x, p.position.z + position.z)
	if q.distance_to(to) < 0.6:
		p.visible = false      # in, and the door is shut
		return
	var d := (to - q).normalized()
	_place(p, q + d * minf(RUN * delta, q.distance_to(to)))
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
		if visible and people.size() < _count:
			_t = 0.05                # one a step, so arriving never hitches
			_add(people.size())
	if not visible:
		return
	if _alarm > 0.0:
		_alarm -= delta
		if _alarm <= 0.0:
			_calm()
	for p in people:
		if p.has_meta("shelter"):
			_hide(p, delta)
		elif p.has_meta("back"):
			_go_back(p, delta)
		else:
			_step(p, delta)


## Walks back to where the shot found them.
func _go_back(p: Node3D, delta: float) -> void:
	var to: Vector2 = p.get_meta("home")
	var q := Vector2(p.position.x + position.x, p.position.z + position.z)
	if q.distance_to(to) < 0.2:
		p.remove_meta("back")
		p.rotation.y = p.get_meta("home_yaw")
		return
	var d := (to - q).normalized()
	_place(p, q + d * minf(SPEED * delta, q.distance_to(to)))
	p.rotation.y = lerp_angle(p.rotation.y, atan2(d.x, d.y), minf(1.0, delta * 5.0))
	(p.get_meta("animator") as PlayerAnimator).update_locomotion(SPEED, true, 0.0)


## Cuts one of this place's looks a step while someone is still on the way
## here, so that nobody waits for clothes on arrival.
func _dress_next() -> void:
	var need := mini(_count, FieldClothes.LOOKS)
	CharacterModel.prewarm(dress, str(_cut), "", CharacterModel.HAIR_COLOR)
	_cut += 1
	_dressed = _cut >= need


func _add(i: int) -> void:
	var p := Node3D.new()
	p.name = "Villager_%d" % i
	var model := CharacterModel.new()
	model.outfit = dress
	model.outfit_variant = str(i % FieldClothes.LOOKS)
	p.add_child(model)
	add_child(p)
	var an := PlayerAnimator.new()
	p.add_child(an)
	an.setup(model)
	p.set_meta("animator", an)
	if i % 2 == 0 and not _walks.is_empty():
		var walk: PackedVector2Array = _walks[(i / 2) % _walks.size()]
		p.set_meta("walk", walk)
		p.set_meta("leg", 1 + i % (walk.size() - 1))
		p.set_meta("dir", 1)
		p.set_meta("rest", 0.0)
		_place(p, walk[i % (walk.size() - 1)])
	elif not _spots.is_empty():
		var spot: Array = _spots[(i / 2) % _spots.size()]
		_place(p, spot[0])
		p.rotation.y = spot[1]
		an.set_idle(spot[2])
	people.append(p)


func _place(p: Node3D, q: Vector2) -> void:
	p.position = Vector3(q.x - position.x, terrain.height(q.x, q.y), q.y - position.z)


func _step(p: Node3D, delta: float) -> void:
	var an: PlayerAnimator = p.get_meta("animator")
	var speed := 0.0
	if p.has_meta("walk"):
		var rest: float = p.get_meta("rest")
		if rest > 0.0:
			p.set_meta("rest", rest - delta)
		else:
			speed = SPEED
			var walk: PackedVector2Array = p.get_meta("walk")
			var leg: int = p.get_meta("leg")
			var q := Vector2(p.position.x + position.x, p.position.z + position.z)
			var to := walk[leg] - q
			if to.length() < 0.3:
				var dir: int = p.get_meta("dir")
				if leg + dir < 0 or leg + dir >= walk.size():
					dir = -dir
					p.set_meta("dir", dir)
					p.set_meta("rest", randf_range(4.0, 11.0))
				p.set_meta("leg", leg + dir)
			else:
				_place(p, q + to.normalized() * minf(SPEED * delta, to.length()))
				p.rotation.y = lerp_angle(p.rotation.y, atan2(to.x, to.y), minf(1.0, delta * 5.0))
	an.update_locomotion(speed, true, 0.0)
