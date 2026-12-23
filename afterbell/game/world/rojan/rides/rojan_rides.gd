class_name RojanRides
extends Node3D
## The rides of the Rojan map (F47): the horse that waits at the player's
## base. Keeps where each was left in the save, brings back one that was
## lost, and offers the touch button that whistles for it.

const CALL_NEAR := 14.0        ## closer than this you can walk to it
const LOST := 60.0             ## metres under the ground: put back

var rojan: Rojan
var horse: RojanHorse
var _t := 0.0


static func files() -> Array:
	return RojanHorse.files()


func setup(rj: Rojan) -> RojanRides:
	rojan = rj
	name = "Rides"
	RideMount.terrain = rj.terrain
	RideMount.surface_of = rj.ground_surface
	return self


## The horse stands ready by the base, near the car.
func bring(at: Vector3) -> void:
	if Net.active():
		return
	horse = RojanHorse.new()
	horse.name = "Horse"
	add_child(horse)
	_stand(horse, at + Vector3(-7.0, 0.0, 12.0), deg_to_rad(120.0))


func _stand(m: RideMount, at: Vector3, yaw: float) -> void:
	m.global_position = Vector3(at.x, m.ground_at(at.x, at.z, at.y + 2.0), at.z)
	m.yaw = yaw
	m.reset_physics_interpolation()


func _exit_tree() -> void:
	RideMount.terrain = null
	RideMount.surface_of = Callable()


func _physics_process(delta: float) -> void:
	_t -= delta
	if _t > 0.0 or horse == null:
		return
	_t = 0.5
	var land := rojan.terrain.height(horse.global_position.x, horse.global_position.z)
	if horse.global_position.y < land - LOST or not horse.global_position.is_finite():
		_stand(horse, rojan.terrain.place_point(rojan.home()) + Vector3(-7.0, 0.0, 12.0), 0.0)
	var p := rojan.player
	var d := horse.global_position.distance_to(p.global_position)
	rojan.hud.show_call(not p.saddle.on and p.vehicle == null and not p.dead and not p.seat.on and not horse.coming
			and horse.is_alive() and d > CALL_NEAR and d < RojanHorse.CALL_FAR)


# --- the save -----------------------------------------------------------------

func to_dict() -> Dictionary:
	if horse == null:
		return {}
	var p := horse.global_position
	return {"horse": [p.x, p.y, p.z, horse.yaw, horse.health / horse.max_health]}


func from_dict(d: Dictionary) -> void:
	if horse == null or not d.has("horse"):
		return
	var h: Array = d.horse
	_stand(horse, Vector3(h[0], h[1], h[2]), h[3])
	horse.health = maxf(0.2, h[4]) * horse.max_health


## Checks the raw field of a save: clean, {} when it is not there, or null
## when it is wrong.
static func parse(v: Variant) -> Variant:
	if typeof(v) != TYPE_DICTIONARY:
		return null
	var out := {}
	for id: Variant in v:
		if typeof(id) != TYPE_STRING or id != "horse":
			return null
		var a: Variant = v[id]
		if typeof(a) != TYPE_ARRAY or (a as Array).size() != 5:
			return null
		var clean: Array[float] = []
		for i in 5:
			var lo: float = [-RojanTerrain.HALF, -1000.0, -RojanTerrain.HALF, -4.0, 0.0][i]
			var hi: float = [RojanTerrain.HALF, 5000.0, RojanTerrain.HALF, 4.0, 1.0][i]
			var n: Variant = a[i]
			if typeof(n) not in [TYPE_INT, TYPE_FLOAT] or not is_finite(float(n)) or float(n) < lo or float(n) > hi:
				return null
			clean.append(float(n))
		out[id] = clean
	return out
