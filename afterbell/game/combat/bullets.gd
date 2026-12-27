class_name Bullets
extends Node3D
## Rounds that fly (Rojan): each has a speed, falls as it goes and strikes
## what is in its way when it gets there, so a far or running target has to
## be led. Whoever fires says what a hit does; this only flies the rounds,
## finds what they meet and draws them. The first tick is flown at once, so
## at close quarters a shot still lands the moment it is fired.
##
## Speeds are in Firearm.KINDS ("speed"), a round's average over its reach:
## the slowing by the air is in that figure, not worked out here.

const FALL := 9.8
const TICK := 1.0 / 60.0
const TRAIL := 9.0             ## metres of tracer behind a round
const MAX_ROUNDS := 160        ## the oldest goes first past this


class Volley:
	extends RefCounted
	var shooter: Node3D
	## () -> Array of nodes that can be struck now.
	var targets: Callable
	## (blows: {node: [share of the damage, point, head, distance]}, way)
	var strike: Callable
	## (from, to): where a round's flight ended. May be left out.
	var ended := Callable()
	var radius := 0.6
	var height := 1.1
	var body := 0.0            ## above 0: people are hit on their own shape (BodyShape)
	var share := 1.0           ## one round's part of the damage (pellets)


class Round:
	extends RefCounted
	var volley: Volley
	var from := Vector3.ZERO
	var pos := Vector3.ZERO
	var vel := Vector3.ZERO
	var gone := 0.0
	var reach := 0.0
	var drawn := Vector3.ZERO  ## where the muzzle was seen, less where it is reckoned
	var tracer: MeshInstance3D
	var on: Node3D             ## the body it met last, if any


var rounds: Array[Round] = []


## The rounds of `parent`'s scene.
static func of(parent: Node) -> Bullets:
	var b := parent.get_node_or_null(^"Bullets") as Bullets
	if b == null:
		b = Bullets.new()
		b.name = "Bullets"
		parent.add_child(b)
	return b


static func speed_of(gun: String) -> float:
	return float((Firearm.KINDS.get(gun, {}) as Dictionary).get("speed", 400.0))


## How far a round at `speed` falls over `distance` metres.
static func drop(distance: float, speed: float) -> float:
	var t := distance / maxf(speed, 1.0)
	return 0.5 * FALL * t * t


## `dir` raised so that a round is back on it after `distance` metres.
static func lifted(dir: Vector3, distance: float, speed: float) -> Vector3:
	return (dir.normalized() * maxf(distance, 1.0) + Vector3.UP * drop(distance, speed)).normalized()


## Fires one round of `volley`; `seen` is the muzzle as drawn.
func fire(volley: Volley, from: Vector3, dir: Vector3, speed: float, reach: float, seen := Vector3.INF) -> void:
	var r := Round.new()
	r.volley = volley
	r.from = from
	r.pos = from
	r.vel = dir.normalized() * speed
	r.reach = reach
	r.drawn = seen - from if seen.is_finite() else Vector3.ZERO
	while rounds.size() >= MAX_ROUNDS:
		_drop(rounds.pop_front())
	rounds.append(r)


## Flies the rounds just fired for their first tick.
func loose(volley: Volley) -> void:
	_fly(rounds.filter(func(r: Round) -> bool: return r.volley == volley), TICK)


func _physics_process(delta: float) -> void:
	if not rounds.is_empty():
		_fly(rounds.duplicate(), delta)


func _fly(some: Array, delta: float) -> void:
	var struck := {}           # volley -> {node: blow}
	var ways := {}
	var targets := {}          # volley -> nodes, asked once a tick
	for r: Round in some:
		var v := r.volley
		if not is_instance_valid(v.shooter) or not v.strike.is_valid():
			_end(r)
			continue
		if not targets.has(v):
			targets[v] = v.targets.call() if v.targets.is_valid() else []
		var to := r.pos + r.vel * delta + Vector3.DOWN * (0.5 * FALL * delta * delta)
		var way := r.pos.direction_to(to)
		var span := minf(r.pos.distance_to(to), r.reach - r.gone)
		var stop := _met(r, way, span)
		var picked := Firearm.pick(r.pos, way, stop, targets[v], v.radius, v.height, v.body)
		if not picked.is_empty():
			var n := picked.node as Node3D
			var head: bool = n.has_method(&"head_point") \
					and Firearm.ray_distance(r.pos, way, n.call(&"head_point")) <= PlayerFirearm.HEAD_RADIUS
			if not struck.has(v):
				struck[v] = {}
				ways[v] = way
			var blows: Dictionary = struck[v]
			if blows.has(n):
				blows[n][0] += v.share
				blows[n][2] = blows[n][2] or head
			else:
				blows[n] = [v.share, picked.point, head, r.gone + float(picked.distance)]
			_land(r, picked.point)
			continue
		if stop < span - 0.001:
			if r.on is Offroader:
				(r.on as Offroader).hurt.shot(r.pos + way * stop)
			_land(r, r.pos + way * stop)
			continue
		r.gone += span
		r.pos += way * span
		r.vel += Vector3.DOWN * (FALL * delta)
		if r.gone >= r.reach - 0.01:
			if v.ended.is_valid():
				v.ended.call(r.from, r.pos)
			_end(r)
			continue
		_draw_round(r, way)
	for v: Volley in struck:
		v.strike.call(struck[v], ways[v])


## How far along the next `span` metres a round gets before wall or ground.
func _met(r: Round, way: Vector3, span: float) -> float:
	var q := PhysicsRayQueryParameters3D.create(r.pos, r.pos + way * span, 1)
	if r.volley.shooter is CollisionObject3D:
		q.exclude = [(r.volley.shooter as CollisionObject3D).get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	var stop := span
	r.on = null
	if not hit.is_empty():
		r.on = hit.collider
		stop = r.pos.distance_to(hit.position)
		if hit.collider is RigidBody3D:   # crates and the like are knocked
			var body := hit.collider as RigidBody3D
			body.apply_impulse(way * 6.0, (hit.position as Vector3) - body.global_position)
	# Rojan's ground is only solid near the player: its height is asked
	var t := RojanSoldier.terrain
	if t:
		for share: float in [0.5, 1.0]:
			var p := r.pos + way * stop * share
			if p.y < t.height(p.x, p.z):
				r.on = null
				var lo := stop * (share - 0.5)
				var hi := stop * share
				for i in 6:
					var m := (lo + hi) * 0.5
					var c := r.pos + way * m
					if c.y < t.height(c.x, c.z):
						hi = m
					else:
						lo = m
				return hi
	return stop


func _land(r: Round, at: Vector3) -> void:
	if GunFx._seen(self, at):
		GunImpact.land(get_parent(), r.pos, at)
	if r.volley.ended.is_valid():
		r.volley.ended.call(r.from, at)
	_end(r)


## The tracer: from the muzzle as it was seen, onto the round's own line
## within the first metres.
func _draw_round(r: Round, way: Vector3) -> void:
	if not GunFx._seen(self, r.pos):
		if r.tracer:
			r.tracer.visible = false
		return
	if r.tracer == null:
		r.tracer = GunFx.streak(self)
	r.tracer.visible = true
	var off := r.drawn * maxf(0.0, 1.0 - r.gone / 40.0)
	var long := clampf(r.gone * 0.8, 0.3, TRAIL)
	var up := Vector3.UP if absf(way.y) < 0.98 else Vector3.RIGHT
	r.tracer.global_transform = Transform3D(Basis.looking_at(way, up) * Basis.from_scale(Vector3(1, 1, long)), r.pos + off - way * long * 0.5)


func _end(r: Round) -> void:
	rounds.erase(r)
	_drop(r)


func _drop(r: Round) -> void:
	if r.tracer:
		r.tracer.queue_free()
		r.tracer = null
