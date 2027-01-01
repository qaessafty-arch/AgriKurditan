class_name Firearm
extends RefCounted
## One firearm's rules and state: magazine, fire interval, reload, damage
## falloff with range, and recoil as a spread that grows with each shot and
## settles back. Pure: PlayerFirearm aims, casts and draws it.
##
## Phase 4 (IMPLEMENTATION_ROADMAP.md). Data stays separate from
## presentation, as the directive asks: these numbers, not the scene,
## decide what a shot does.

## `speed` (m/s, averaged over the reach) counts on the map, where rounds fly
## (Bullets).
const KINDS := {
	"sidearm": {"name": "Sidearm", "damage": 24.0, "speed": 300.0, "interval": 0.3, "magazine": 8, "reload": 1.6,
		"range": 45.0, "falloff": 18.0, "min_damage": 0.45, "spread": 0.8, "kick": 2.5,
		"max_kick": 9.0, "recover": 5.0, "stagger": 0.25, "knockback": 1.5},
	# Rojan (docs/ROJAN.md, Stage 2): a bolt-action rifle with a 4x scope.
	# Scoped, the spread is `scoped_spread`; a head shot does `head` times
	# the damage. Model: Poly Haven's bolt_action_rifle_7_62 (CC0).
	"rifle": {"name": "Rifle", "damage": 62.0, "speed": 560.0, "interval": 1.25, "magazine": 5, "reload": 3.2,
		"range": 450.0, "falloff": 140.0, "min_damage": 0.75, "spread": 2.2, "kick": 4.0,
		"max_kick": 8.0, "recover": 6.0, "stagger": 0.5, "knockback": 3.0,
		"scope": 4.0, "scoped_spread": 0.04, "head": 2.5, "heard": 260.0},
	# a history chapter's bolt rifle of the 1960s: open sights, and not sold in Rojan
	"old_rifle": {"name": "Old rifle", "story": true, "damage": 64.0, "speed": 560.0, "interval": 1.3, "magazine": 5, "reload": 3.4,
		"range": 380.0, "falloff": 130.0, "min_damage": 0.75, "spread": 0.9, "kick": 2.6,
		"max_kick": 6.0, "recover": 5.0, "stagger": 0.5, "knockback": 3.0, "head": 2.5, "heard": 260.0},
	# only in soldiers' hands
	"drum_gun": {"story": true, "name": "Light machine gun", "damage": 27.0, "speed": 540.0, "interval": 0.11, "magazine": 47, "reload": 4.6,
		"range": 320.0, "falloff": 90.0, "min_damage": 0.6, "spread": 1.5, "kick": 0.75,
		"max_kick": 6.0, "recover": 7.0, "stagger": 0.2, "knockback": 1.2, "head": 2.0, "heard": 260.0},
	# Rojan's other guns (owner, 2026-12-22). Each is best at something:
	# the automatic close in, the carbine at middle distance, the shotgun
	# across a room, the pistols quick to raise and to reload.
	"automatic": {"name": "Automatic rifle", "damage": 27.0, "speed": 520.0, "interval": 0.11, "magazine": 30, "reload": 2.6,
		"range": 260.0, "falloff": 70.0, "min_damage": 0.55, "spread": 1.5, "kick": 0.75,
		"max_kick": 6.0, "recover": 7.0, "stagger": 0.2, "knockback": 1.2, "head": 2.0, "heard": 230.0},
	"carbine": {"name": "Carbine", "damage": 40.0, "speed": 500.0, "interval": 0.34, "magazine": 10, "reload": 2.4,
		"range": 340.0, "falloff": 110.0, "min_damage": 0.65, "spread": 1.2, "kick": 1.9,
		"max_kick": 6.0, "recover": 6.5, "stagger": 0.3, "knockback": 1.8, "head": 2.2, "heard": 240.0},
	# `damage` is all its pellets together
	"shotgun": {"name": "Double-barrel shotgun", "damage": 108.0, "speed": 330.0, "interval": 0.45, "magazine": 2, "reload": 2.7,
		"range": 60.0, "falloff": 14.0, "min_damage": 0.2, "spread": 0.6, "kick": 3.0,
		"max_kick": 6.0, "recover": 5.0, "stagger": 0.7, "knockback": 4.5, "pellets": 9, "pattern": 2.6, "heard": 220.0},
	"revolver": {"name": "Revolver", "damage": 44.0, "speed": 280.0, "interval": 0.5, "magazine": 6, "reload": 2.9,
		"range": 70.0, "falloff": 24.0, "min_damage": 0.5, "spread": 0.9, "kick": 3.6,
		"max_kick": 9.0, "recover": 5.5, "stagger": 0.4, "knockback": 2.2, "head": 2.0, "heard": 180.0},
	"compact": {"name": "Compact pistol", "damage": 21.0, "speed": 290.0, "interval": 0.2, "magazine": 8, "reload": 1.3,
		"range": 45.0, "falloff": 16.0, "min_damage": 0.45, "spread": 1.1, "kick": 1.8,
		"max_kick": 8.0, "recover": 6.5, "stagger": 0.2, "knockback": 1.0, "head": 2.0, "heard": 140.0},
}
## The longest reach of any firearm (the co-op host's range check).
const MAX_RANGE := 450.0
## The shortest interval of any firearm (the co-op host's rate check).
const MIN_INTERVAL := 0.11


## How a gun fires, in a word, read from its own numbers: every one of them
## goes on firing while the trigger is held, each at its own pace.
static func action_word(p_id: String) -> String:
	var k: Dictionary = KINDS.get(p_id, KINDS.sidearm)
	if int(k.magazine) == 2:
		return "Two barrels"
	return "Automatic" if float(k.interval) < 0.15 else "Bolt action" if float(k.interval) > 1.0 else "Single shots"


var id := "sidearm"
var ammo := 0
var reloading := 0.0     # seconds left; 0 = not reloading
var cooldown := 0.0      # seconds until the next shot may leave
## Where a reload's rounds come from (Backpack: rounds_for, draw_rounds);
## null for a gun that never runs out.
var pouch: RefCounted
var kick := 0.0          # extra spread, degrees, from recent shots


func _init(p_id := "sidearm") -> void:
	id = p_id if KINDS.has(p_id) else "sidearm"
	ammo = magazine()


func def() -> Dictionary:
	return KINDS[id]


## The scope's zoom (1 = none).
func scope_zoom() -> float:
	return float(def().get("scope", 1.0))


## How many pellets leave at once (1 for a bullet).
func pellets() -> int:
	return int(def().get("pellets", 1))


func magazine() -> int:
	return int(def().magazine)


## How far through a reload it is, 0..1; 0 when it is not reloading.
func reload_share() -> float:
	return clampf(1.0 - reloading / float(def().reload), 0.01, 1.0) if reloading > 0.0 else 0.0


## A friend's shot was seen: one round fewer in the magazine as it is counted
## on this machine. A shot during a reload means they had finished it.
func shot_seen() -> void:
	if reloading > 0.0 or ammo <= 0:
		reloading = 0.0
		ammo = magazine()
	ammo -= 1
	if ammo <= 0:
		start_reload()


func can_fire() -> bool:
	return ammo > 0 and reloading <= 0.0 and cooldown <= 0.0


func step(delta: float) -> void:
	cooldown = maxf(0.0, cooldown - delta)
	kick = maxf(0.0, kick - float(def().recover) * delta)
	if reloading > 0.0:
		reloading -= delta
		if reloading <= 0.0:
			reloading = 0.0
			ammo += pouch.draw_rounds(id, magazine() - ammo) if pouch else magazine() - ammo


## Fires if it can: spends a round and returns the spread for this shot in
## degrees, or -1.0 when it cannot fire. An empty magazine starts a reload.
func trigger(scoped := false) -> float:
	if not can_fire():
		if ammo <= 0 and reloading <= 0.0:
			start_reload()
		return -1.0
	var base := float(def().get("scoped_spread", def().spread)) if scoped else float(def().spread)
	var spread := base + (kick * 0.25 if scoped else kick)
	ammo -= 1
	cooldown = float(def().interval)
	kick = minf(float(def().max_kick), kick + float(def().kick))
	if ammo <= 0:
		start_reload()
	return spread


## Rounds left besides those in it; -1 for no end of them.
func reserve() -> int:
	return pouch.rounds_for(id) if pouch else -1


func start_reload() -> bool:
	if reloading > 0.0 or ammo >= magazine() or reserve() == 0:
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


## How far the point `at` lies from the ray from `from` along `dir` (the
## distance from the ray's start if `at` is behind it).
static func ray_distance(from: Vector3, dir: Vector3, at: Vector3) -> float:
	var along := maxf(0.0, (at - from).dot(dir.normalized()))
	return (from + dir.normalized() * along).distance_to(at)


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
## of, before `max_d`. targets: Array of Node3D; their aim point is their
## aim_point() if they have one, else global_position + aim_height, and a
## target's own hit_radius replaces `radius`. Returns {node, distance,
## point} or {}.
static func pick(from: Vector3, dir: Vector3, max_d: float, targets: Array, radius := 0.6, aim_height := 1.1, body := 0.0) -> Dictionary:
	var best := {}
	var best_d := max_d
	for n: Variant in targets:
		if not is_instance_valid(n):
			continue
		# a person is hit where they are: feet to head, no wider (`body`)
		var l: Array[Vector3] = []
		if body > 0.0:
			l = BodyShape.line(n)
		if not l.is_empty():
			var d := BodyShape.along(from, dir, best_d, l, body)
			if d >= 0.0:
				best_d = d
				best = {"node": n, "distance": d, "point": from + dir * d}
			continue
		# a target may name its own centre and size (a hare is small)
		var c: Vector3 = n.call(&"aim_point") if n.has_method(&"aim_point") \
				else (n as Node3D).global_position + Vector3.UP * (0.3 if n.get(&"prone") == true else aim_height)
		var r: Variant = n.get(&"hit_radius")
		var along := (c - from).dot(dir)
		if along < 0.0 or along > best_d:
			continue
		var closest := from + dir * along
		if closest.distance_to(c) <= (float(r) if r != null else radius):
			best_d = along
			best = {"node": n, "distance": along, "point": closest}
	return best
