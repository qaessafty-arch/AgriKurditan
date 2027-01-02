class_name WildMind
extends RefCounted
## What an animal does when nothing frightens it: feed, drink, rest, keep
## watch or walk, by the hour and by its own needs (hunger, thirst, tiredness,
## each 0..1 and growing). RojanAnimal carries it out.

const THIRSTY := 0.75
const HUNGRY := 0.8
const WATER_WITHIN := 380.0

var hunger := 0.3
var thirst := 0.2
var tired := 0.2
var water := Vector2.INF            ## where it drinks
var bed := Vector2.INF              ## where it lies by day or night
var _looked := false


func begin(rng: RandomNumberGenerator, home: Vector2) -> void:
	hunger = rng.randf_range(0.1, 0.7)
	thirst = rng.randf_range(0.0, 0.6)
	tired = rng.randf_range(0.0, 0.5)
	bed = home + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(15.0, 60.0)


func step(delta: float, pace: float) -> void:
	hunger = minf(1.0, hunger + delta / 420.0)
	thirst = minf(1.0, thirst + delta / 520.0)
	tired = clampf(tired + delta * (pace * 0.0016 if pace > 0.3 else 0.0008), 0.0, 1.0)


## What next: {"do": feed|drink|rest|watch|walk|bed, "at": where (or INF), "for": seconds}.
func choose(rng: RandomNumberGenerator, species: String, hour: float, at: Vector2, home: Vector2, roam: float, terrain: RojanTerrain) -> Dictionary:
	var up := WildKinds.awake(species, hour)
	if thirst > THIRSTY:
		if not _looked:
			_looked = true
			water = find_water(at, terrain)
		if water != Vector2.INF:
			return {"do": "drink", "at": water, "for": rng.randf_range(8.0, 15.0)}
		thirst = 0.0               # none near: it drinks the dew
	if not up or tired > 0.9:
		if at.distance_to(bed) > 60.0:          # too far to walk back to: it lies up near here
			bed = at + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(4.0, 15.0)
		if at.distance_to(bed) > 6.0 and rng.randf() < 0.7:
			return {"do": "bed", "at": bed, "for": 60.0}
		return {"do": "rest", "at": Vector2.INF, "for": rng.randf_range(25.0, 60.0)}
	var roll := rng.randf()
	if roll < 0.40:
		return {"do": "walk", "at": home + Vector2(rng.randf_range(-1, 1), rng.randf_range(-1, 1)) * roam, "for": 60.0}
	if roll < 0.40 + 0.15 + hunger * 0.35:
		return {"do": "feed", "at": Vector2.INF, "for": rng.randf_range(5.0, 14.0)}
	if roll > 0.93:
		return {"do": "rest", "at": Vector2.INF, "for": rng.randf_range(12.0, 30.0)}
	return {"do": "watch", "at": Vector2.INF, "for": rng.randf_range(3.0, 7.0)}


## The nearest water's edge: down the river's distance, or the lake's shore.
static func find_water(at: Vector2, terrain: RojanTerrain) -> Vector2:
	if terrain == null:
		return Vector2.INF
	var off := RojanLake.off(at)
	if off < WATER_WITHIN and off > 0.0:
		return at + (RojanLake.AT - at).normalized() * (off + 0.6)
	var p := at
	var d := terrain.river_distance(p)
	if d > WATER_WITHIN:
		return Vector2.INF
	for i in 24:
		if d < 2.5:
			return p
		var g := Vector2(terrain.river_distance(p + Vector2(1.0, 0.0)) - d, terrain.river_distance(p + Vector2(0.0, 1.0)) - d)
		if g.length() < 0.05:
			return Vector2.INF
		p -= g.normalized() * maxf(0.8, d - 1.5)
		d = terrain.river_distance(p)
	return p if d < 6.0 else Vector2.INF
