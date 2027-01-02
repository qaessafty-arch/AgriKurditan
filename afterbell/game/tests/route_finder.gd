class_name RouteFinder
extends RefCounted
## Looks for a way on foot over whatever stands there, as somebody would who
## sees it: no slope a player slides on, no step up higher than a kerb, room
## for a body. For tests that then really walk it (HistoryWalkCase).

const CELL := 0.5
const STEEP := 0.70            ## normal.y: a little gentler than Player.floor_max_angle
const KERB := 0.40             ## Player.step_height in a chapter, less a little
const DROP := 0.9              ## as far down as anyone steps without thinking
const MOST := 400000

const WAYS: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(-1, -1)]

var space: PhysicsDirectSpaceState3D
var spare: Array[RID] = []     ## who is not in the way (the player)
var bounds: Variant = null
var lost := Callable()         ## (Vector3) -> whether nobody goes there: a river, a gorge
var nearest := Vector3.INF     ## how near it came, when there is no way
var _up := 1.0                 ## how level the ground of the last step was
var _ray := PhysicsRayQueryParameters3D.new()
var _body := PhysicsShapeQueryParameters3D.new()


func _init(p_space: PhysicsDirectSpaceState3D, p_spare: Array[RID], wide := 0.31) -> void:
	space = p_space
	spare = p_spare
	_ray.collision_mask = 1
	_ray.exclude = spare
	var c := CapsuleShape3D.new()
	c.radius = wide
	c.height = 1.45
	_body.shape = c
	_body.collision_mask = 1
	_body.exclude = spare


func _ground(x: float, y: float, z: float, up := 1.1, down := 1.5) -> Dictionary:
	_ray.from = Vector3(x, y + up, z)
	_ray.to = Vector3(x, y - down, z)
	var hit := space.intersect_ray(_ray)
	if not hit.is_empty() and absf((hit.normal as Vector3).y) < 0.05:
		# straight down along the face of a step: what is beside it counts
		_ray.from += Vector3(0.011, 0, 0.013)
		_ray.to += Vector3(0.011, 0, 0.013)
		hit = space.intersect_ray(_ray)
	return hit


func _room(p: Vector3) -> bool:
	_body.transform = Transform3D(Basis.IDENTITY, p + Vector3.UP * 1.16)
	return space.intersect_shape(_body, 1).is_empty()


## From `a` to within `near` of `b`: the points of the way, or none.
func find(a: Vector3, b: Vector3, near: float) -> PackedVector3Array:
	nearest = a
	var goal := Vector2(b.x, b.z)
	var start := _ground(a.x, a.y, a.z)
	var at: Array[Vector3] = [start.position if not start.is_empty() else a]
	var from := PackedInt32Array([-1])
	var cost := PackedFloat32Array([0.0])
	var done := PackedByteArray([0])
	var known := {Vector3i(0, 0, roundi(at[0].y)): 0}
	var cells: Array[Vector2i] = [Vector2i.ZERO]
	var heap: Array = [[0.0, 0]]
	var best := INF
	while not heap.is_empty() and at.size() < MOST:
		var i: int = _pop(heap)
		if done[i]:
			continue
		done[i] = 1
		var p := at[i]
		var left := Vector2(p.x, p.z).distance_to(goal)
		if left + absf(p.y - b.y) < best:
			best = left + absf(p.y - b.y)
			nearest = p
		if left < near and absf(p.y - b.y) < 2.0:
			var way := PackedVector3Array()
			while i >= 0:
				way.append(at[i])
				i = from[i]
			way.reverse()
			return way
		var open: Array = []
		for w in WAYS:
			var c := cells[i] + w
			var q := _step(p, at[0].x + c.x * CELL, at[0].z + c.y * CELL)
			if q != Vector3.INF:
				open.append([c, q, 1.0 + 9.0 * maxf(0.0, 0.88 - _up)])   # nobody takes a steep slope who sees a path
		# it is dearer along an edge or a wall, so a way keeps off them where it can
		var dear := 1.0 + (8 - open.size()) * 0.35
		for o: Array in open:
			var c: Vector2i = o[0]
			var q: Vector3 = o[1]
			var g := cost[i] + p.distance_to(q) * dear * float(o[2])
			var key := Vector3i(c.x, c.y, roundi(q.y))
			var k: int = known.get(key, -1)
			if k < 0:
				k = at.size()
				known[key] = k
				at.append(q)
				cells.append(c)
				from.append(i)
				cost.append(g)
				done.append(0)
			elif done[k] or g >= cost[k]:
				continue
			else:
				at[k] = q
				from[k] = i
				cost[k] = g
			_push(heap, [g + Vector2(q.x, q.z).distance_to(goal) * 1.25 + absf(q.y - b.y) * 0.5, k])
	return PackedVector3Array()


func _step(p: Vector3, x: float, z: float) -> Vector3:
	if bounds != null and not (bounds as Rect2).has_point(Vector2(x, z)):
		return Vector3.INF
	var hit := _ground(x, p.y, z)
	if hit.is_empty() or (hit.normal as Vector3).y < STEEP:
		return Vector3.INF
	var q: Vector3 = hit.position
	_up = hit.normal.y
	if lost.is_valid() and lost.call(q):
		return Vector3.INF
	var rise := q.y - p.y
	if rise < -DROP or rise > maxf(KERB, Vector2(x - p.x, z - p.z).length() * 1.05 + 0.03):
		return Vector3.INF
	if rise > KERB:
		# a slope has its middle half way up; a step has not
		var mid := _ground((p.x + x) * 0.5, p.y, (p.z + z) * 0.5)
		if mid.is_empty() or absf((mid.position as Vector3).y - (p.y + q.y) * 0.5) > 0.12:
			return Vector3.INF
	return q if _room(q) else Vector3.INF


static func _push(h: Array, e: Array) -> void:
	h.append(e)
	var i := h.size() - 1
	while i > 0:
		var up := (i - 1) / 2
		if h[up][0] <= h[i][0]:
			return
		var t: Array = h[up]
		h[up] = h[i]
		h[i] = t
		i = up


static func _pop(h: Array) -> int:
	var top: int = h[0][1]
	var last: Array = h.pop_back()
	if h.is_empty():
		return top
	h[0] = last
	var i := 0
	while true:
		var l := i * 2 + 1
		if l >= h.size():
			break
		if l + 1 < h.size() and h[l + 1][0] < h[l][0]:
			l += 1
		if h[i][0] <= h[l][0]:
			break
		var t: Array = h[l]
		h[l] = h[i]
		h[i] = t
		i = l
	return top
