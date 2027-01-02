class_name WildLife
extends RefCounted
## How an animal spends its time when nothing troubles it: it does what
## WildMind says, and its herd with it. And which way it can run.


## Nothing troubles it: it does what WildMind says for as long as it says.
static func live(a: RojanAnimal, delta: float) -> Vector3:
	a._graze_t -= delta
	if a.young and is_instance_valid(a.mother) and a.mother.is_alive() and a._graze_to == Vector3.INF \
			and a.global_position.distance_to(a.mother.global_position) > 6.0:
		a._go(a.mother.global_position + Vector3(a.rng.randf_range(-2, 2), 0, a.rng.randf_range(-2, 2)), "walk")
	elif a._graze_t <= 0.0:
		decide(a)
	if a._graze_to == Vector3.INF:
		return Vector3.ZERO
	var to := a._graze_to - a.global_position
	to.y = 0.0
	if to.length() < 1.0:
		a._graze_to = Vector3.INF
		if a.activity == "bed":
			start(a, "rest", a.rng.randf_range(30.0, 70.0))
		elif a.activity == "drink":
			start(a, "drink", a.rng.randf_range(8.0, 15.0))
		else:
			start(a, "feed", a.rng.randf_range(4.0, 10.0))
		return Vector3.ZERO
	return to.normalized() * float(a.def.walk) * (1.6 if a.young else 1.0)


static func decide(a: RojanAnimal) -> void:
	var here := Vector2(a.global_position.x, a.global_position.z)
	var next := a.mind.choose(a.rng, a.species, WildAir.hour, here, Vector2(a.home.x, a.home.z), RojanAnimal.HOME_LEASH * 0.35, a.terrain)
	var at: Vector2 = next.at
	if at == Vector2.INF:
		start(a, str(next.do), float(next.for))
		return
	a._go(Vector3(at.x, 0.0, at.y), str(next.do))
	if a.herd != "" and a.wildlife and not a.young:
		for o in a.wildlife.near(a.global_position, 40.0):       # the herd moves together
			if o != a and o.herd == a.herd and o.state == a.calm() and o._graze_to == Vector3.INF:
				o._go(Vector3(at.x + a.rng.randf_range(-7, 7), 0.0, at.y + a.rng.randf_range(-7, 7)), "walk")


static func start(a: RojanAnimal, what: String, secs: float) -> void:
	a.activity = what
	a._graze_t = secs
	a.state = a.calm()
	match what:
		"feed":
			a.mind.hunger = maxf(0.0, a.mind.hunger - 0.25) if not a.is_predator() else a.mind.hunger
			a._play("eat")
		"drink":
			a.mind.thirst = 0.0
			a.state = RojanAnimal.State.DRINK
			a._play("eat")
		"rest":
			a.mind.tired = maxf(0.0, a.mind.tired - secs / 90.0)
			a.state = RojanAnimal.State.REST
			a._play("rest")
		_:
			a._play("look" if what == "watch" and a.rng.randf() < 0.5 else "idle")
	a.did.emit(a, what)


static func keep_on_map(a: RojanAnimal, dir: Vector3) -> Vector3:
	var p := a.global_position + dir * 20.0
	if Vector2(p.x, p.z).length() > RojanAnimal.MAP_EDGE:
		return (-Vector3(a.global_position.x, 0, a.global_position.z)).normalized()
	if a.terrain == null:
		return dir
	for turn: float in [0.0, 0.9, -0.9, 1.8, -1.8]:      # round the lake and, but for the climbers, round a cliff
		var d := dir.rotated(Vector3.UP, turn)
		var q := a.global_position + d * 9.0
		if RojanLake.off(Vector2(q.x, q.z)) < 1.0:
			continue
		if a.def.get("climbs", false) or absf(a.terrain.height(q.x, q.z) - a.global_position.y) < 9.0:
			return d
	return dir
