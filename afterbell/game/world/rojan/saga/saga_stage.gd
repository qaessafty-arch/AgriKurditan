class_name SagaStage
extends Node
## Who and what stands on the map for the story (RojanSaga): its people, the
## things it asks about, watchers and the crowd at the fire, each on free
## ground as near as can be to where the story wants them.

signal talked(who: String)
signal used(id: String)

const CROWD := 14

var rojan: Rojan
var people := {}               ## who -> SagaPerson
var things := {}               ## "kind@place,x,z" -> Node3D
var use := {}                  ## what can be used now: id -> Interactable
var watchers: Array[SagaPerson] = []
var crowd: Array[SagaPerson] = []
var spots := {}                ## a place asked for -> the free ground found there


func setup(p_rojan: Rojan) -> SagaStage:
	rojan = p_rojan
	name = "Stage"
	return self


## Free, dry, open ground at `p` or the nearest there is.
func clear_ground(p: Vector2) -> Vector2:
	if spots.has(p):
		return spots[p]
	var space := rojan.get_world_3d().direct_space_state
	var ball := SphereShape3D.new()
	ball.radius = 0.55
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = ball
	q.collision_mask = 1
	for i in 90:
		var at := p + Vector2.from_angle(i * 2.39996) * sqrt(float(i)) * 1.25
		if rojan.terrain.river_distance(at) < 6.0 or RojanLake.off(at) < 1.0 or rojan.terrain.normal(at.x, at.y).y < 0.8 or _taken(at):
			continue
		var g := rojan.terrain.ground(at)
		q.transform = Transform3D(Basis.IDENTITY, g + Vector3.UP * 1.25)
		if not space.intersect_shape(q, 1).is_empty():
			continue
		var over := PhysicsRayQueryParameters3D.create(g + Vector3.UP * 14.0, g + Vector3.UP * 1.9, 1)
		if space.intersect_ray(over).is_empty():
			spots[p] = at
			return at
	return p


## Somebody or something of the story was already given this ground.
func _taken(at: Vector2) -> bool:
	return spots.values().any(func(s: Vector2) -> bool: return s.distance_to(at) < 1.1)


## Who stands about now: the tale's people, or between tales whoever has a
## story of their own that may be told (they go by its id).
static func wanted(state: Dictionary) -> Dictionary:
	if state.tale != "":
		return SagaRules.cast(state.tale, state.beat)
	var out := {}
	for t: Dictionary in SagaRules.sides():
		if not state.done.has(t.id) and SagaRules.is_open(t.id, state):
			out[t.id] = t.at
	return out


func people_for(state: Dictionary) -> void:
	var want := wanted(state)
	for who: String in people.keys():
		if not want.has(who):
			people[who].queue_free()
			people.erase(who)
	for who: String in want:
		var at := clear_ground(SagaRules.spot(want[who]))
		if people.has(who):
			var there: SagaPerson = people[who]
			if there.follows == null and Vector2(there.position.x, there.position.z).distance_to(at) > 3.0:
				there.stand(rojan.terrain.ground(at), there.model.rotation.y)
			continue
		var looks := SagaRules.looks(state.tale, who) if state.tale != "" else SagaRules.looks(who, "giver")
		var p := SagaPerson.new().dress(who, rojan.terrain.ground(at), _toward(want[who][0], at), looks)
		if who == "child":
			p.scale = Vector3.ONE * 0.68
		rojan.add_child(p)
		p.talked.connect(func(id: String) -> void: talked.emit(id))
		people[who] = p


static func _toward(place: String, at: Vector2) -> float:
	var c := SagaRules.centre(place)
	return atan2(c.x - at.x, c.y - at.y)


## The people round the Newroz fire.
func gather_crowd(at: Array) -> void:
	var c := SagaRules.spot(at)
	var n := int(Settings.phone_value(CROWD * 0.6, CROWD))
	for i in n:
		var g := rojan.terrain.ground(clear_ground(c + Vector2.from_angle(TAU * i / n + 0.2) * (7.5 + (i % 3) * 1.6)))
		var p := SagaPerson.new().dress("guest", g, atan2(c.x - g.x, c.y - g.z), ["villager", str(i % 4), ""])
		p.silent = true
		rojan.add_child(p)
		crowd.append(p)


## A guard who walks between the two places of `ends`.
func watch(ends: Array) -> void:
	var a := rojan.terrain.ground(clear_ground(SagaRules.spot(ends[0])))
	var b := rojan.terrain.ground(clear_ground(SagaRules.spot(ends[1])))
	var g := SagaPerson.new().dress("guard", a, 0.0, ["villager", "2", "adult"])
	rojan.add_child(g)
	g.keep_round(a, b)
	watchers.append(g)


## The thing `kind` at `at`, made the first time it is asked for.
func thing(kind: String, at: Array) -> Node3D:
	var key := "%s@%s" % [kind, at]
	if not things.has(key):
		var n := SagaThings.make(kind)
		var p := clear_ground(SagaRules.spot(at))
		n.position = rojan.terrain.ground(p)
		n.rotation.y = _toward(at[0], p)
		rojan.add_child(n)
		things[key] = n
	return things[key]


func usable(id: String, kind: String, at: Array, prompt: String) -> void:
	var it := Interactable.create(prompt, 1.7)
	it.interact_priority = 2
	it.interacted.connect(func(_p: Node) -> void: used.emit(id))
	thing(kind, at).add_child(it)
	use[id] = it


func put_by(id: String) -> void:
	if use.has(id):
		use[id].queue_free()
		use.erase(id)


## Nothing to use and nobody on watch: before the next step.
func quiet() -> void:
	for id: String in use.keys():
		put_by(id)
	for w in watchers:
		w.queue_free()
	watchers.clear()


## The tale is over: all of it goes.
func clear() -> void:
	quiet()
	for n: Node in things.values() + people.values() + crowd:
		n.queue_free()
	things.clear()
	people.clear()
	crowd.clear()
	spots.clear()


## Whether this watcher sees the player now.
func sees(w: SagaPerson) -> bool:
	var p := rojan.player.global_position
	if not SagaPerson.would_see(w.global_position, w.model.rotation.y, p, rojan.player.crouching):
		return false
	var q := PhysicsRayQueryParameters3D.create(w.global_position + Vector3.UP * 1.6, p + Vector3.UP * (0.7 if rojan.player.crouching else 1.4), 1)
	q.exclude = [rojan.player.get_rid()]
	return rojan.get_world_3d().direct_space_state.intersect_ray(q).is_empty()


## Where a beat or one of its marks is: where it was set down, or who it is.
func where(d: Dictionary) -> Vector2:
	if d.has("at") and d.get("do", "") != "talk":
		var at := SagaRules.spot(d.at)
		return spots.get(at, at)
	if people.has(d.get("who", "")):
		var p: Vector3 = people[d.who].position
		return Vector2(p.x, p.z)
	return Vector2.INF
