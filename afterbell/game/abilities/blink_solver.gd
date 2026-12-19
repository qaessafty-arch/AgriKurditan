class_name BlinkSolver
extends RefCounted
## Finds a safe Blink destination. Pure query code (no side effects) so it
## is unit-tested directly and can run unchanged on an authoritative server.
##
## Rules:
##  * travel is horizontal; anything solid between 0.45 m and head height
##    along the path stops the blink in front of it (no passing walls);
##  * the destination needs walkable ground (normal.y >= 0.7) between
##    MAX_RISE above and MAX_DROP below the travel line;
##  * the player capsule must fit at the destination;
##  * there must be line of sight from start to destination (chest height);
##  * the destination must be inside the playable bounds;
##  * the destination must not be under water deeper than MAX_WADE (the
##    seabed and cistern floors are solid ground, and on a phone blinking
##    off the beach put the player standing on the seabed, under the sea);
##  * otherwise try shorter distances (farthest valid wins) down to MIN_DIST.

const MAX_RISE := 0.6
const MAX_DROP := 7.0
const MIN_DIST := 1.2
const STEP := 0.4
const CAPSULE_RADIUS := 0.3
const CAPSULE_HEIGHT := 1.72
const CAST_HEIGHT := 0.45
const MAX_WADE := 0.9          # deeper water than this at the landing point refuses it

var space: PhysicsDirectSpaceState3D
var mask := 1
var ground_mask := 1   # what counts as ground: the world, never an enemy's head
var bounds := AABB(Vector3(-46, -20, -48), Vector3(92, 80, 100))
var exclude: Array[RID] = []
## WaterVolumes to keep out of (they are not monitorable, so a physics query
## cannot find them; Blink passes the "water_volume" group).
var waters: Array = []


func _init(p_space: PhysicsDirectSpaceState3D, p_mask := 1) -> void:
	space = p_space
	mask = p_mask


func _capsule() -> CapsuleShape3D:
	var c := CapsuleShape3D.new()
	c.radius = CAPSULE_RADIUS
	c.height = CAPSULE_HEIGHT - CAST_HEIGHT
	return c


## Returns {ok: bool, position: Vector3, distance: float, reason: String}.
func solve(from: Vector3, direction: Vector3, max_dist: float) -> Dictionary:
	var dir := Vector3(direction.x, 0, direction.z)
	if dir.length() < 0.01:
		return {"ok": false, "reason": "no_direction"}
	dir = dir.normalized()
	# 1) how far can the body travel before touching something?
	var shape := _capsule()
	var params := PhysicsShapeQueryParameters3D.new()
	params.shape = shape
	params.collision_mask = mask
	params.exclude = exclude
	var cast_y := CAST_HEIGHT + (CAPSULE_HEIGHT - CAST_HEIGHT) * 0.5
	params.transform = Transform3D(Basis(), from + Vector3.UP * cast_y)
	params.motion = dir * max_dist
	var frac := space.cast_motion(params)
	var free_dist := max_dist * frac[0]
	if frac[0] >= 1.0:
		free_dist = max_dist
	var reason := "blocked"
	# 2) walk back from the farthest free point to find valid ground
	var d := free_dist - 0.05
	while d >= MIN_DIST:
		var p := from + dir * d
		var r := _check_point(from, p)
		if r.ok:
			r["distance"] = d
			return r
		reason = r.reason
		d -= STEP
	return {"ok": false, "reason": reason}


func _check_point(from: Vector3, p: Vector3) -> Dictionary:
	if not bounds.has_point(p):
		return {"ok": false, "reason": "bounds"}
	var top := p + Vector3.UP * (MAX_RISE + 0.05)
	var q := PhysicsRayQueryParameters3D.create(top, p + Vector3.DOWN * MAX_DROP, ground_mask, exclude)
	var hit := space.intersect_ray(q)
	if hit.is_empty():
		return {"ok": false, "reason": "no_ground"}
	if (hit.normal as Vector3).y < 0.7:
		return {"ok": false, "reason": "steep"}
	var ground: Vector3 = hit.position
	if _water_depth(ground) > MAX_WADE:
		return {"ok": false, "reason": "water"}
	# capsule must fit standing on the ground
	var shape := CapsuleShape3D.new()
	shape.radius = CAPSULE_RADIUS
	shape.height = CAPSULE_HEIGHT
	var params := PhysicsShapeQueryParameters3D.new()
	params.shape = shape
	params.collision_mask = mask
	params.exclude = exclude
	params.transform = Transform3D(Basis(), ground + Vector3.UP * (CAPSULE_HEIGHT * 0.5 + 0.04))
	if not space.intersect_shape(params, 1).is_empty():
		return {"ok": false, "reason": "no_room"}
	# line of sight at chest height
	var los := PhysicsRayQueryParameters3D.create(from + Vector3.UP * 1.3, ground + Vector3.UP * 1.3, mask, exclude)
	if not space.intersect_ray(los).is_empty():
		return {"ok": false, "reason": "no_sight"}
	return {"ok": true, "position": ground, "reason": ""}


## How deep the water stands over a point (0 when it is in no water).
func _water_depth(at: Vector3) -> float:
	var best := 0.0
	for w in waters:
		if not is_instance_valid(w) or not w.is_inside_tree():
			continue
		var half: Vector3 = (w.get_meta("size", Vector3.ONE) as Vector3) * 0.5
		var local: Vector3 = (w as Node3D).global_transform.affine_inverse() * at
		if absf(local.x) <= half.x and absf(local.z) <= half.z and local.y <= half.y and local.y >= -half.y - 0.5:
			best = maxf(best, float(w.surface) - at.y)
	return best
