class_name RojanRides
extends Node3D
## The rides of the Rojan map (F47): the horse and the giant eagle that
## wait at the player's base. Keeps where each was left in the save, brings back one that was
## lost, and offers the touch button that whistles for it.

const CALL_NEAR := 14.0        ## closer than this you can walk to it
const LOST := 60.0             ## metres under the ground: put back

var rojan: Rojan
var horse: RojanHorse
var eagle: RojanEagle
var _t := 0.0


static func files() -> Array:
	return RojanHorse.files() + RojanEagle.files()


func setup(rj: Rojan) -> RojanRides:
	rojan = rj
	name = "Rides"
	RideMount.terrain = rj.terrain
	RideMount.surface_of = rj.ground_surface
	return self


## The horse stands ready by the base, near the car. In co-op these are this
## player's own; the others see one while it is ridden (RemoteRide).
func bring(at: Vector3) -> void:
	horse = RojanHorse.new()
	horse.name = "Horse"
	add_child(horse)
	_stand(horse, at + Vector3(-7.0, 0.0, 12.0), deg_to_rad(120.0))
	eagle = RojanEagle.new()
	eagle.name = "GiantEagle"
	add_child(eagle)
	_perch(at)


## The eagle waits on open, level ground a little outside the base.
func _perch(at: Vector3) -> void:
	for i in 24:
		var a := deg_to_rad(20.0 + 137.5 * i)
		var p := at + Vector3(cos(a), 0.0, sin(a)) * (19.0 + i * 1.5)
		p.y = rojan.terrain.height(p.x, p.z)
		if eagle.unfit(p) == "" and eagle.open_sky(p):
			_stand(eagle, p, a + PI)
			return
	_stand(eagle, at + Vector3(16.0, 0.0, 16.0), 0.0)


func _stand(m: RideMount, at: Vector3, yaw: float) -> void:
	m.global_position = Vector3(at.x, m.ground_at(at.x, at.z, at.y + 2.0), at.z)
	m.yaw = yaw
	m.reset_physics_interpolation()


func _exit_tree() -> void:
	RideMount.terrain = null
	RideMount.surface_of = Callable()


func _all() -> Array[RideMount]:
	var out: Array[RideMount] = []
	for m: RideMount in [horse, eagle]:
		if m:
			out.append(m)
	return out


func _physics_process(delta: float) -> void:
	_t -= delta
	if _t > 0.0 or horse == null:
		return
	_t = 0.5
	var p := rojan.player
	var calls := false
	for m in _all():
		var at := m.global_position
		if not at.is_finite() or at.y < rojan.terrain.height(at.x, at.z) - LOST:
			_stand(m, rojan.terrain.place_point(rojan.home()) + Vector3(-7.0, 0.0, 12.0), 0.0)
		var d := at.distance_to(p.global_position)
		calls = calls or (m.is_alive() and not m.coming and d > CALL_NEAR and d < (RojanEagle.CALL_FAR if m == eagle else RojanHorse.CALL_FAR))
	rojan.hud.show_call(calls and not p.saddle.on and p.vehicle == null and not p.dead and not p.seat.on)


# --- the save -----------------------------------------------------------------

func to_dict() -> Dictionary:
	var out := {}
	for m in _all():
		var p := m.global_position
		out[m.kind] = [p.x, p.y, p.z, m.yaw, m.health / m.max_health]
	return out


## Left in the air, the eagle is found on the ground below.
func from_dict(d: Dictionary) -> void:
	for m in _all():
		if d.has(m.kind):
			var h: Array = d[m.kind]
			_stand(m, Vector3(h[0], h[1], h[2]), h[3])
			m.health = maxf(0.2, h[4]) * m.max_health


## Checks the raw field of a save: clean, {} when it is not there, or null
## when it is wrong.
static func parse(v: Variant) -> Variant:
	if typeof(v) != TYPE_DICTIONARY:
		return null
	var out := {}
	for id: Variant in v:
		if typeof(id) != TYPE_STRING or id not in ["horse", "eagle"]:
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
