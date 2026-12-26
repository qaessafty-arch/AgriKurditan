class_name RaceRules
extends RefCounted
## The horse race round Pasture Hamlet (F72), without a scene: where its gates
## stand, who is ahead, what a finish is worth. The course is worked out from
## the land itself, the same every time.

const ABOUT := Vector2(-900.0, 800.0)   ## between the hamlet and the player's land
const GATES := 12
const NEAR := 118.0                     ## the ring the gates are looked for in, m from ABOUT
const FAR := 215.0
const WIDE := 9.0                       ## between a gate's two poles
const LAPS := 1
const RIVALS := 3
const GRACE := 45.0                     ## seconds after the first home before the rest are called in
const OUT := 90.0                       ## this far off the course the race is given up

## What a place at the finish earns, in goods (HomesteadRules.GOODS).
const PRIZES := [{"wood": 20, "stone": 20, "wheat": 6}, {"wood": 10, "wheat": 4}, {"wheat": 3}, {}]


## The gates in order, [{at, way}], `way` the direction they are ridden.
## Each stands where the ground between it and the last is gentlest.
static func course(t: RojanTerrain) -> Array[Dictionary]:
	var spots: Array[Vector2] = []
	var from := 0.0
	for i in GATES:
		var dir := Vector2.from_angle(TAU * i / GATES)
		var best := ABOUT + dir * lerpf(NEAR, FAR, 0.5)
		var least := INF
		for k in 13:
			var r := lerpf(NEAR, FAR, k / 12.0)
			var p := ABOUT + dir * r
			var cost := _rough(t, p)
			if i > 0:
				cost += _between(t, spots[i - 1], p) + absf(r - from) * 0.02
			if i == GATES - 1:
				cost += _between(t, p, spots[0])
			if cost < least:
				least = cost
				best = p
		spots.append(best)
		from = best.distance_to(ABOUT)
	var out: Array[Dictionary] = []
	for i in GATES:
		var way := (spots[(i + 1) % GATES] - spots[posmod(i - 1, GATES)]).normalized()
		out.append({"at": spots[i], "way": way})
	return out


static func _rough(t: RojanTerrain, p: Vector2) -> float:
	if t.river_distance(p) < 26.0 or t.place_at(p) != "" or p.distance_to(HomesteadRules.AT) < HomesteadRules.RADIUS + 8.0:
		return 1000.0
	return (1.0 - t.normal(p.x, p.y, 4.0).y) * 60.0 + RojanForest.weight(p) * 40.0


## How hard the straight way from a to b is: its steepest rise, water, houses.
static func _between(t: RojanTerrain, a: Vector2, b: Vector2) -> float:
	var n := 8
	var worst := 0.0
	var bad := 0.0
	var h := t.height(a.x, a.y)
	for i in range(1, n + 1):
		var p := a.lerp(b, float(i) / n)
		var to := t.height(p.x, p.y)
		worst = maxf(worst, absf(to - h) / (a.distance_to(b) / n))
		h = to
		if t.river_distance(p) < 14.0 or t.place_at(p) != "" or p.distance_to(HomesteadRules.AT) < HomesteadRules.RADIUS + 4.0:
			bad += 60.0
	return worst * 30.0 + maxf(0.0, worst - 0.35) * 200.0 + bad


## Whether going from `a` to `b` passed through a gate, the right way.
static func passed(gate: Dictionary, a: Vector2, b: Vector2) -> bool:
	var way: Vector2 = gate.way
	var before := (a - (gate.at as Vector2)).dot(way)
	var after := (b - (gate.at as Vector2)).dot(way)
	if before > 0.0 or after <= 0.0:
		return false
	var k := before / (before - after)
	return absf((a.lerp(b, k) - (gate.at as Vector2)).dot(way.orthogonal())) <= WIDE * 0.5 + 1.0


## How far round somebody is, in gates: the last one passed and the share of
## the way to the next.
static func along(gates: Array, next: int, laps_done: int, at: Vector2) -> float:
	var to: Vector2 = gates[next].at
	var last: Vector2 = gates[posmod(next - 1, gates.size())].at
	var share := 1.0 - clampf(at.distance_to(to) / maxf(1.0, last.distance_to(to)), 0.0, 1.0)
	return laps_done * gates.size() + posmod(next - 1, gates.size()) + share


## 1 for the first; `all` holds everyone's along(), `mine` one of them.
static func standing(all: Array, mine: float) -> int:
	return 1 + all.filter(func(x: float) -> bool: return x > mine + 0.0001).size()


static func prize(place: int) -> Dictionary:
	return PRIZES[clampi(place - 1, 0, PRIZES.size() - 1)]


## What pace a rival asks of its horse: they spend its strength at their own
## times, ease for a turn, and one left far behind presses on.
static func spur(nerve: float, stamina: float, turn: float, behind: float) -> bool:
	return stamina > lerpf(55.0, 12.0, nerve) - clampf(behind, 0.0, 1.0) * 15.0 and absf(turn) < 0.5


static func clock(seconds: float) -> String:
	return "%d:%04.1f" % [int(seconds / 60.0), fmod(seconds, 60.0)]


static func parse(v: Variant) -> Variant:
	if typeof(v) != TYPE_DICTIONARY:
		return null
	if (v as Dictionary).is_empty():
		return {"best": 0.0, "won": 0}
	for part: Array in [["best", 3600.0], ["won", 100000.0]]:
		var n: Variant = v.get(part[0])
		if typeof(n) not in [TYPE_INT, TYPE_FLOAT] or not is_finite(float(n)) or float(n) < 0.0 or float(n) > float(part[1]):
			return null
	return {"best": float(v.best), "won": int(v.won)}
