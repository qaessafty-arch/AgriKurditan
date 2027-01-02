class_name WildSenses
extends RefCounted
## What a wild animal sees, hears and minds (RojanAnimal asks; WildAir says what
## the hour and the weather do to it).


## Who an animal is wary of: the player and the soldiers.
static func hunters(a: RojanAnimal) -> Array[Node3D]:
	var out: Array[Node3D] = []
	for p: Node in a.get_tree().get_nodes_in_group(&"player"):
		if p is Node3D and p.call(&"is_alive"):
			out.append(p as Node3D)
	if a.wildlife and not a.is_predator() and not a.is_proud():
		for o in a.wildlife.near(a.global_position, 70.0):
			if o.is_alive() and a.species in o.def.get("hunts", []) and o.state in [RojanAnimal.State.STALK, RojanAnimal.State.CHASE, RojanAnimal.State.PROWL]:
				out.append(o)
	if not a.is_predator():
		for s: Node in a.get_tree().get_nodes_in_group(&"rojan_soldier"):
			var o := s as RojanSoldier
			if o.is_alive() and o.can_process():
				out.append(o)
	return out


## How far away `who` is seen: less when it crouches, nothing past a
## ridge (the analytic terrain line).
static func sees(a: RojanAnimal, who: Node3D) -> bool:
	var reach := float(a.def.sight) * WildAir.sight(a.species) * (0.6 if a.state == RojanAnimal.State.REST else 1.0)
	if who.get(&"crouching") == true:
		reach *= RojanAnimal.LOW_SIGHT * (0.7 if who.get(&"prone") == true and a.terrain and a.terrain.turf_share(Vector2(who.global_position.x, who.global_position.z)) > 0.7 else 1.0)   # and grass hides one that lies in it
	if WildAir.cloak and who is Player:
		reach *= 0.82
	var v: Variant = who.get(&"velocity")
	if v is Vector3 and Vector2((v as Vector3).x, (v as Vector3).z).length() < 0.5:
		reach *= 0.8   # a still figure is harder to pick out
	var d := a.global_position.distance_to(who.global_position)
	if d > reach:
		return false
	return RojanSoldier.clear_terrain(a.global_position + Vector3.UP * float(a.def.aim) * 1.3,
			who.global_position + Vector3.UP * 1.2)


## Where a noise comes from, or INF: WildAir.made is how far the hunter's own
## steps, horse or engine carry just now.
static func heard(a: RojanAnimal) -> Vector3:
	if WildAir.made <= 0.0 or a.wildlife == null or not is_instance_valid(a.wildlife.focus):
		return Vector3.INF
	var at := a.wildlife.focus.global_position
	return at if a.global_position.distance_to(at) < WildAir.made * float(a.def.hears) * (0.7 if a.state == RojanAnimal.State.REST else 1.0) else Vector3.INF


## How near someone may come: nearer than this it stands up for itself, and
## sooner with young beside it.
static func guards(a: RojanAnimal) -> float:
	return float(a.def.guard) * (1.5 if has_young(a) else 1.0)


static func has_young(a: RojanAnimal) -> bool:
	if a.wildlife == null or a.herd == "":
		return false
	for o in a.wildlife.near(a.global_position, 25.0):
		if o.young and o.herd == a.herd and o.is_alive():
			return true
	return false
