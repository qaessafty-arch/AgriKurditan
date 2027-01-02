class_name WildHunter
extends RefCounted
## How a wolf or a fox takes its prey, and how a bear or a boar stands up to
## someone who comes too near (RojanAnimal lives by it).


static func mind_the_chase(a: RojanAnimal) -> void:
	var far := a.global_position.distance_to(a.threat.global_position) if is_instance_valid(a.threat) else INF
	var give_up := 90.0 if a.threat == a.prey else float(a.def.chase) * 1.6
	if far > give_up or not a.threat.call(&"is_alive") or (a.threat == a.prey and a._puff <= 0.02):
		a.threat = null
		a.prey = null
		a.mind.hunger = minf(a.mind.hunger, 0.7)     # and it lies up before it tries again
		a.state = a.calm()


## A hungry hunter of animals looks for one it can reach.
static func look_for_prey(a: RojanAnimal) -> void:
	if a.wildlife == null:
		return
	if a.state == RojanAnimal.State.STALK:
		if a.prey == null or not is_instance_valid(a.prey) or not a.prey.is_alive() or a.global_position.distance_to(a.prey.global_position) > RojanAnimal.PREY_WITHIN * 1.3:
			a.prey = null
			a.state = a.calm()
		elif a.global_position.distance_to(a.prey.global_position) < RojanAnimal.STALK_TO or a.prey.state == RojanAnimal.State.FLEE:
			a.threat = a.prey
			a.state = RojanAnimal.State.CHASE
			a.did.emit(a, "hunt")
		return
	if a.mind.hunger < RojanAnimal.HUNT_AT or not WildKinds.awake(a.species, WildAir.hour) or not a.wildlife.may_hunt():
		return
	var best := RojanAnimal.PREY_WITHIN
	for o in a.wildlife.near(a.global_position, RojanAnimal.PREY_WITHIN):
		var d := a.global_position.distance_to(o.global_position)
		if d < best and o.is_alive() and o.species in a.def.hunts:
			best = d
			a.prey = o
	if a.prey:
		a.state = RojanAnimal.State.STALK
		a._graze_to = Vector3.INF


static func chase(a: RojanAnimal) -> Vector3:
	if a.threat == null or not is_instance_valid(a.threat):
		a.state = a.calm()
		return Vector3.ZERO
	var to := a.threat.global_position - a.global_position
	to.y = 0.0
	if to.length() <= float(a.def.get("reach", 1.2)):
		a._turn_to(to, 0.1, 20.0)
		if a._bite <= 0.0:
			a._bite = float(a.def.get("bite_every", 1.0))
			a.body.strike = 1.0
			if a.threat == a.prey:
				bring_down(a)
				return Vector3.ZERO
			var hit := Hit.make(float(a.def.damage) * Difficulty.value("damage"), Hit.Kind.LIGHT, a, to.normalized() * 3.0, 0.3)
			hit.point = a.threat.global_position + Vector3.UP
			a.threat.call(&"take_hit", hit)
			Sfx.play_at(&"growl", a.global_position, -6.0, a.rng.randf_range(0.9, 1.1))
		return Vector3.ZERO
	return to.normalized() * a._fast()


## Its prey is down: it feeds, and its pack with it.
static func bring_down(a: RojanAnimal) -> void:
	a.prey._killer = a
	a.prey._die()
	a.wildlife.killed(a.prey)
	for o: RojanAnimal in [a] + a.wildlife.near(a.global_position, 60.0):
		if o == a or (a.herd != "" and o.herd == a.herd and o.is_alive()):
			o.threat = null
			o.prey = null
			o.state = RojanAnimal.State.EAT
			o._meal = RojanAnimal.MEAL
			o._play("eat")


static func stand_guard(a: RojanAnimal, seen: Node3D, d: float) -> void:
	if seen == null or d > WildSenses.guards(a) * 1.25:
		a._warn = maxf(0.0, a._warn - RojanAnimal.THINK * 2.0)
		if a._warn <= 0.0:
			a._leave(a.threat.global_position if is_instance_valid(a.threat) else a.global_position - a.facing)
		return
	a.threat = seen
	if a._warn == 0.0:
		Sfx.play_at(&"growl", a.global_position, -2.0, 0.72 if a.species == "bear" else 1.15)
	a._warn += RojanAnimal.THINK * (2.0 if d < WildSenses.guards(a) * 0.5 else 1.0)
	if a._warn >= RojanAnimal.WARNING:
		a._warn = 0.0
		a.attacked = true
		a.state = RojanAnimal.State.CHASE
