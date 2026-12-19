class_name Firearm
extends RefCounted
## One firearm's rules and state: magazine, fire interval, reload, damage
## falloff with range, and recoil as a spread that grows with each shot and
## settles back. Pure: PlayerFirearm aims, casts and draws it.
##
## Phase 4 (IMPLEMENTATION_ROADMAP.md). Data stays separate from
## presentation, as the directive asks: these numbers, not the scene,
## decide what a shot does.

const KINDS := {
	"sidearm": {"name": "Sidearm", "damage": 24.0, "interval": 0.3, "magazine": 8, "reload": 1.6,
		"range": 45.0, "falloff": 18.0, "min_damage": 0.45, "spread": 0.8, "kick": 2.5,
		"max_kick": 9.0, "recover": 5.0, "stagger": 0.25, "knockback": 1.5},
}
## The longest reach of any firearm (the co-op host's range check).
const MAX_RANGE := 45.0
## The shortest interval of any firearm (the co-op host's rate check).
const MIN_INTERVAL := 0.3

var id := "sidearm"
var ammo := 0
var reloading := 0.0     # seconds left; 0 = not reloading
var cooldown := 0.0      # seconds until the next shot may leave
var kick := 0.0          # extra spread, degrees, from recent shots


func _init(p_id := "sidearm") -> void:
	id = p_id if KINDS.has(p_id) else "sidearm"
	ammo = magazine()


func def() -> Dictionary:
	return KINDS[id]


func magazine() -> int:
	return int(def().magazine)


func can_fire() -> bool:
	return ammo > 0 and reloading <= 0.0 and cooldown <= 0.0


func step(delta: float) -> void:
	cooldown = maxf(0.0, cooldown - delta)
	kick = maxf(0.0, kick - float(def().recover) * delta)
	if reloading > 0.0:
		reloading -= delta
		if reloading <= 0.0:
			reloading = 0.0
			ammo = magazine()


## Fires if it can: spends a round and returns the spread for this shot in
## degrees, or -1.0 when it cannot fire. An empty magazine starts a reload.
func trigger() -> float:
	if not can_fire():
		if ammo <= 0 and reloading <= 0.0:
			start_reload()
		return -1.0
	var spread := float(def().spread) + kick
	ammo -= 1
	cooldown = float(def().interval)
	kick = minf(float(def().max_kick), kick + float(def().kick))
	if ammo <= 0:
		start_reload()
	return spread


func start_reload() -> bool:
	if reloading > 0.0 or ammo >= magazine():
		return false
	reloading = float(def().reload)
	return true


## Damage at distance d: full to `falloff`, then down in a line to
## min_damage of it at `range`, none beyond.
func damage_at(d: float) -> float:
	var k := def()
	if d > float(k.range):
		return 0.0
	var full := float(k.damage)
	if d <= float(k.falloff):
		return full
	var t := (d - float(k.falloff)) / (float(k.range) - float(k.falloff))
	return lerpf(full, full * float(k.min_damage), t)


## `dir` turned by a random angle up to `spread_deg` inside a cone.
static func spread_dir(dir: Vector3, spread_deg: float, rng: RandomNumberGenerator) -> Vector3:
	var d := dir.normalized()
	if spread_deg <= 0.0:
		return d
	var side := d.cross(Vector3.UP)
	if side.length() < 0.01:
		side = d.cross(Vector3.RIGHT)
	side = side.normalized()
	var ang := deg_to_rad(spread_deg) * sqrt(rng.randf())
	var around := rng.randf() * TAU
	return d.rotated(side.rotated(d, around), ang).normalized()


## The first target the ray from `from` along `dir` passes within `radius`
## of, before `max_d`. targets: Array of Node3D; their aim point is
## global_position + aim_height. Returns {node, distance, point} or {}.
static func pick(from: Vector3, dir: Vector3, max_d: float, targets: Array, radius := 0.6, aim_height := 1.1) -> Dictionary:
	var best := {}
	var best_d := max_d
	for n: Variant in targets:
		if not is_instance_valid(n):
			continue
		var c := (n as Node3D).global_position + Vector3.UP * aim_height
		var along := (c - from).dot(dir)
		if along < 0.0 or along > best_d:
			continue
		var closest := from + dir * along
		if closest.distance_to(c) <= radius:
			best_d = along
			best = {"node": n, "distance": along, "point": closest}
	return best
