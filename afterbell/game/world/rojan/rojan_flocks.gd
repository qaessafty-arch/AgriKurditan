class_name RojanFlocks
extends Node3D
## Sheep and goats grazing beside the hamlets (docs/ROJAN.md). A flock keeps
## together: it drifts over its pasture, each animal feeding, looking up or
## lying down near its own place in it, and steps aside for whoever walks
## through. A shot nearby sends it off a little way, all together.
##
## They belong to the village: nobody can hunt them, no round looks for them
## and nothing they do is saved or sent. Placement is seeded, so in co-op the
## flocks are in the same pastures; how each animal moves is each machine's
## own.

## Which hamlets keep what: [sheep, goats].
const KEEP := {"pasture_hamlet": [6, 2], "west_terrace": [0, 7], "north_hamlet": [6, 2], "south_hamlet": [7, 0], "lodge_hamlet": [3, 4],
		"long_valley_hamlet": [8, 2], "far_hills_hamlet": [2, 6], "herders_rest": [9, 7],
		"shepherd_hamlet": [9, 3], "meadow_village": [7, 2], "scarp_village": [2, 7], "wheat_village": [6, 3], "ridge_hamlet": [0, 6], "lower_hills_hamlet": [5, 3], "bend_hamlet": [4, 2]}
const ACTIVE := 260.0             ## m from the player: past this a flock sleeps, hidden
const ROOM := 9.0                 ## how far from its middle a flock spreads
const DRIFT := 16.0               ## how far from its pasture the middle strays
const WALK := 0.55
const RUN := 4.6
const SHY := 2.6                  ## they step aside from someone this near, m
const HEAR := 140.0
const CALM := 6.0                 ## seconds they run from a shot

var terrain: RojanTerrain
var focus: Node3D
var flocks: Array[Dictionary] = []   ## {id, home, at, to, t, run, from, beasts}

var _rng := RandomNumberGenerator.new()
var _check := 0.0


func build(t: RojanTerrain, away_from: PackedVector2Array) -> void:
	terrain = t
	add_to_group(&"rojan_ears")
	for id: String in KEEP:
		await LoadPacer.breathe()
		_rng.seed = hash([id, "flock"])
		var home := pasture(id, away_from)
		if home == Vector2.INF:
			continue
		var f := {"id": id, "home": home, "at": home, "to": home, "t": 0.0, "run": 0.0, "from": home, "beasts": []}
		flocks.append(f)
		for which in 2:
			var n := int(KEEP[id][which])
			n = int(Settings.phone_value(ceili(n * 0.4), n))
			for i in n:
				_add(f, ["sheep", "goat"][which])
		_wake(f, false)


## Open, gentle, dry ground beside a hamlet, clear of its fields, the roads
## and the trees; Vector2.INF when there is none.
func pasture(id: String, away_from: PackedVector2Array) -> Vector2:
	var c: Vector2 = RojanTerrain.PLACES[id].at
	var r := float(RojanTerrain.PLACES[id].radius)
	for i in 160:
		var p := c + Vector2.from_angle(_rng.randf() * TAU) * (r + _rng.randf_range(24.0, 90.0))
		if _open(p, 14.0) and not Array(away_from).any(func(q: Vector2) -> bool: return q.distance_to(p) < 30.0):
			return p
	return Vector2.INF


func _open(p: Vector2, room: float) -> bool:
	if terrain.river_distance(p) < 20.0 + room or terrain.road_distance(p) < 6.0 + room or RojanForest.weight(p) > 0.05 or not terrain.inside(p, 60.0):
		return false
	var h := terrain.height(p.x, p.y)
	for i in 6:
		var q := p + Vector2.from_angle(TAU * i / 6.0) * room
		if absf(terrain.height(q.x, q.y) - h) > room * 0.3 or terrain.place_at(q) != "":
			return false
	return true


func _add(f: Dictionary, kind: String) -> void:
	var b := HerdBody.new().setup(kind, _rng.randi())
	add_child(b)
	if Settings.phone_value(true, false):   # the grass hides most of it, and it is half their cost
		b.mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	b.name = "%s_%s_%d" % [f.id, kind, (f.beasts as Array).size()]
	var slot := Vector2.from_angle(_rng.randf() * TAU) * sqrt(_rng.randf()) * ROOM
	var at: Vector2 = f.at + slot
	b.position = Vector3(at.x, terrain.height(at.x, at.y), at.y)
	b.rotation.y = _rng.randf() * TAU
	(f.beasts as Array).append({"body": b, "slot": slot, "v": 0.0, "t": _rng.randf_range(0.0, 8.0), "aside": 0.0, "to": at})


## A shot was fired (the call soldiers and villagers get).
func heard_shot(_shooter: Node3D, from: Vector3, reach: float) -> void:
	for f in flocks:
		var p := Vector2(from.x, from.z)
		if (f.at as Vector2).distance_to(p) < minf(reach, HEAR) and f.awake:
			f.run = CALM
			f.from = p
			f.to = _away(f)


## A place to run to: from the noise, but never far from the pasture.
func _away(f: Dictionary) -> Vector2:
	var dir: Vector2 = ((f.at as Vector2) - (f.from as Vector2)).normalized()
	for turn: float in [0.0, 0.6, -0.6, 1.2, -1.2]:
		var p: Vector2 = f.at + dir.rotated(turn) * 26.0
		if p.distance_to(f.home) < DRIFT + 30.0 and _open(p, 5.0):
			return p
	return f.home


func _wake(f: Dictionary, on: bool) -> void:
	f.awake = on
	for a: Dictionary in f.beasts:
		(a.body as Node3D).visible = on


func _physics_process(delta: float) -> void:
	_check -= delta
	if _check <= 0.0 and focus:
		_check = 0.5
		var p := Vector2(focus.global_position.x, focus.global_position.z)
		for f in flocks:
			var near: bool = (f.at as Vector2).distance_to(p) < ACTIVE
			if near != f.awake:
				_wake(f, near)
	for f in flocks:
		if f.awake:
			_drift(f, delta)
			for a: Dictionary in f.beasts:
				_beast(f, a, delta)


## The flock's middle moves on every half minute or so.
func _drift(f: Dictionary, delta: float) -> void:
	f.run = maxf(0.0, float(f.run) - delta)
	f.t = float(f.t) - delta
	if f.run <= 0.0 and f.t <= 0.0:
		f.t = _rng.randf_range(18.0, 45.0)
		var p: Vector2 = f.home + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(0.0, DRIFT)
		if _open(p, 6.0):
			f.to = p
	f.at = (f.at as Vector2).move_toward(f.to, delta * (RUN if f.run > 0.0 else 0.3))


func _beast(f: Dictionary, a: Dictionary, delta: float) -> void:
	var b: HerdBody = a.body
	var at := Vector2(b.position.x, b.position.z)
	var want := 0.0
	var dir := Vector2.ZERO
	a.t = float(a.t) - delta
	var push := _aside(at)
	if f.run > 0.0:
		dir = f.at + (a.slot as Vector2) * 0.7 - at
		want = clampf(dir.length() * 0.9, 0.0, RUN)
		b.mood = HerdBody.Mood.LOOK
		a.t = _rng.randf_range(1.0, 5.0)
		a.to = f.at + a.slot
	elif push != Vector2.ZERO:
		dir = push
		want = 1.5
		b.mood = HerdBody.Mood.LOOK
		a.to = at + push * 1.5
		a.t = _rng.randf_range(1.5, 4.0)
	elif a.t <= 0.0:
		_choose(f, a, at)
	else:
		dir = (a.to as Vector2) - at
		if dir.length() > 0.5 and b.mood != HerdBody.Mood.REST:
			want = WALK
	var way := atan2(dir.x, dir.y) if want > 0.0 else b.rotation.y
	var turn := clampf(wrapf(way - b.rotation.y, -PI, PI) * 3.0, -2.2, 2.2)
	b.rotation.y += turn * delta
	# no crabbing: slow while it faces another way
	want *= clampf(cos(wrapf(way - b.rotation.y, -PI, PI)) + 0.15, 0.0, 1.0)
	a.v = move_toward(float(a.v), want, delta * 3.0)
	at += Vector2(sin(b.rotation.y), cos(b.rotation.y)) * float(a.v) * delta
	b.position = Vector3(at.x, terrain.height(at.x, at.y), at.y)
	b.step(delta, a.v, turn if want > 0.0 else 0.0, terrain.height)


## What an animal does next: mostly it feeds, a step or two at a time.
func _choose(f: Dictionary, a: Dictionary, at: Vector2) -> void:
	var b: HerdBody = a.body
	a.t = _rng.randf_range(5.0, 14.0)
	var roll := _rng.randf()
	var stray: float = (f.at + (a.slot as Vector2)).distance_to(at)
	a.to = at
	if stray > 4.0:
		b.mood = HerdBody.Mood.STAND
		a.to = _free(f, a, f.at + a.slot, at)
		a.t = stray / WALK + 2.0
	elif roll < 0.62:
		b.mood = HerdBody.Mood.GRAZE
		if roll < 0.35:
			a.to = _free(f, a, at + Vector2.from_angle(b.rotation.y + _rng.randf_range(-0.8, 0.8)) * _rng.randf_range(0.8, 2.2), at)
	elif roll < 0.82:
		b.mood = HerdBody.Mood.LOOK
	else:
		b.mood = HerdBody.Mood.REST
		a.t = _rng.randf_range(15.0, 40.0)


## `to`, unless another animal stands or is going there.
func _free(f: Dictionary, a: Dictionary, to: Vector2, at: Vector2) -> Vector2:
	for o: Dictionary in f.beasts:
		if o != a and ((o.to as Vector2).distance_to(to) < 1.3 or Vector2(o.body.position.x, o.body.position.z).distance_to(to) < 1.3):
			return at
	return to


## Which way to step from a person or a ride close by; zero when nobody is.
func _aside(at: Vector2) -> Vector2:
	if focus == null:
		return Vector2.ZERO
	var d := at - Vector2(focus.global_position.x, focus.global_position.z)
	return d.normalized() if d.length() < SHY and d.length() > 0.01 else Vector2.ZERO


func count() -> int:
	return flocks.reduce(func(n: int, f: Dictionary) -> int: return n + (f.beasts as Array).size(), 0)
