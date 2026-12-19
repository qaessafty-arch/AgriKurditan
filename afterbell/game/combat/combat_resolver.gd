class_name CombatResolver
extends RefCounted
## Pure combat geometry and rules. No scene access, so it is unit-tested
## directly and can run unchanged on an authoritative server later.
##
## A candidate is a Dictionary {pos: Vector3, radius: float, id: Variant}.

## Targets inside a horizontal cone in front of origin, nearest first.
## reach is measured to the target's surface (pos distance - radius).
static func cone_targets(origin: Vector3, facing: Vector3, reach: float, arc_deg: float, candidates: Array) -> Array:
	var f := Vector3(facing.x, 0, facing.z)
	if f.length() < 0.001:
		return []
	f = f.normalized()
	var half := deg_to_rad(arc_deg) * 0.5
	var out: Array = []
	for c: Dictionary in candidates:
		var to: Vector3 = c.pos - origin
		var vy := absf(to.y)
		to.y = 0.0
		var r: float = c.get("radius", 0.35)
		var d := to.length()
		if d - r > reach or vy > 1.6:
			continue
		if d > r:   # overlapping targets always count
			var ang := f.angle_to(to / d)
			# widen the cone by the target's angular size
			if ang > half + asin(clampf(r / d, 0.0, 1.0)):
				continue
		out.append({"id": c.get("id"), "pos": c.pos, "dist": d})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.dist < b.dist)
	return out


## Targets within radius of center (area powers), nearest first.
static func radius_targets(center: Vector3, radius: float, candidates: Array) -> Array:
	var out: Array = []
	for c: Dictionary in candidates:
		var to: Vector3 = c.pos - center
		if absf(to.y) > 2.0:
			continue
		to.y = 0.0
		var d := to.length() - float(c.get("radius", 0.35))
		if d <= radius:
			out.append({"id": c.get("id"), "pos": c.pos, "dist": d})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.dist < b.dist)
	return out


## Best lock-on target: close to where the player is looking, then close in
## distance. Returns the candidate index, or -1.
static func pick_lock_target(origin: Vector3, view_dir: Vector3, max_dist: float, candidates: Array, max_angle_deg := 70.0) -> int:
	var v := Vector3(view_dir.x, 0, view_dir.z).normalized()
	var best := -1
	var best_score := INF
	for i in candidates.size():
		var c: Dictionary = candidates[i]
		if c.get("prop", false):
			continue   # loose crates and barrels are never a lock target
		var to: Vector3 = c.pos - origin
		to.y = 0.0
		var d := to.length()
		if d > max_dist or d < 0.01:
			continue
		var ang := rad_to_deg(v.angle_to(to / d))
		if ang > max_angle_deg:
			continue
		var score := ang / max_angle_deg * 1.5 + d / max_dist
		if score < best_score:
			best_score = score
			best = i
	return best


## Soft aim: the direction to snap an attack towards, or facing if nothing
## sensible is near. Keeps touch combat forgiving without full lock-on.
static func soft_aim(origin: Vector3, facing: Vector3, max_dist: float, arc_deg: float, candidates: Array) -> Vector3:
	var hits := cone_targets(origin, facing, max_dist, arc_deg,
		candidates.filter(func(c: Dictionary) -> bool: return not c.get("prop", false)))
	if hits.is_empty():
		return facing
	var to: Vector3 = (hits[0].pos as Vector3) - origin
	to.y = 0.0
	return to.normalized() if to.length() > 0.05 else facing


## Health after a hit. Returns {health, applied}; invulnerable hits apply 0.
static func apply_damage(health: float, amount: float, invulnerable: bool) -> Dictionary:
	if invulnerable or amount <= 0.0:
		return {"health": health, "applied": 0.0}
	var nh := maxf(0.0, health - amount)
	return {"health": nh, "applied": health - nh}


## A hit against a raised guard. to_attacker: from the defender to the
## attacker. since_guard: seconds since the guard went up. cost_mult scales
## the stamina cost (Warden Stance).
## Returns {result: "parry" | "block" | "break" | "open", damage, stamina}.
##  * open: the hit comes from outside the guard's front arc.
##  * parry: the guard went up within parry_window: no damage.
##  * block: chip damage; stamina pays for the rest (double for heavy hits).
##  * break: not enough stamina: the guard collapses and the hit lands.
static func guard_outcome(facing: Vector3, to_attacker: Vector3, since_guard: float, parry_window: float,
		stamina: float, amount: float, heavy: bool, cost_mult := 1.0, arc_deg := 150.0, chip := 0.2,
		stamina_per_damage := 0.9) -> Dictionary:
	var f := Vector3(facing.x, 0, facing.z)
	var t := Vector3(to_attacker.x, 0, to_attacker.z)
	if f.length() > 0.001 and t.length() > 0.05 and rad_to_deg(f.angle_to(t)) > arc_deg * 0.5:
		return {"result": "open", "damage": amount, "stamina": 0.0}
	if since_guard <= parry_window:
		return {"result": "parry", "damage": 0.0, "stamina": 0.0}
	var cost := amount * stamina_per_damage * (2.0 if heavy else 1.0) * cost_mult
	if cost > stamina:
		return {"result": "break", "damage": amount, "stamina": stamina}
	return {"result": "block", "damage": amount * chip, "stamina": cost}
