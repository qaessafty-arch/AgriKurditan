class_name RojanRides
extends Node3D
## The rides of the Rojan map (F47): the horse and the giant eagle that
## wait at the player's base. Keeps where each was left in the save, brings back one that was
## lost, and offers the touch button that whistles for it.

const CALL_NEAR := 14.0        ## closer than this you can walk to it
## Horses of other coats, kept in villages: anyone may ride one, and it is
## where it was left as long as the game is.
const KEPT := {"horse_grey": "old_village", "horse_black": "pasture_hamlet", "horse_chestnut": "mill_hamlet"}
## Vehicles that wait in the player's own yard, in sight of where a game
## starts (metres from the middle of the base, nose to the gate): [place].
const PARKED := {"pickup": Vector2(8.5, 4.0), "truck": Vector2(8.0, 12.0), "wagon": Vector2(8.5, -3.5)}
const YARD := "peshmerga_base"
## Where they stood before, at the roadside by a village a kilometre off: a
## save that still has them there finds them in the yard.
const ONCE := {"pickup": "pasture_hamlet", "truck": "mill_hamlet"}
const LOST := 60.0             ## metres under the ground: put back

var rojan: Rojan
var horse: RojanHorse
var eagle: RojanEagle
var wild: WildEagle            ## how the eagle is won; it is nobody's at first
var kept: Array[RojanHorse] = []
var boats: Array[RowBoat] = []
var cars: Array[Offroader] = []
var mend: Interactable          ## at the bonnet of the nearest vehicle that needs it
var _mending: Offroader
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
	for id: String in KEPT:
		var h := RojanHorse.new()
		h.kind = id
		h.coat = RojanHorse.coat_of(id)
		h.name = id.to_pascal_case()
		add_child(h)
		var v := rojan.terrain.place_point(KEPT[id])
		_stand(h, _clear_by(v, float(RojanTerrain.PLACES[KEPT[id]].radius)), 0.6)
		kept.append(h)
	for id: String in PARKED:
		var c := Car.make(id) as Offroader
		c.solid = rojan.chunks.is_solid
		c.ground_height = rojan.chunks.ground_height
		add_child(c)
		var spot := yard(id)
		_park(c, spot.origin, spot.basis.get_euler().y)
		cars.append(c)
	var launch := Car.make("speedboat") as Speedboat
	launch.solid = rojan.chunks.is_solid
	add_child(launch)
	launch.moor(Speedboat.mooring().origin, Speedboat.mooring().basis.get_euler().y)
	cars.append(launch)
	for j: Dictionary in RojanShore.jetties():
		if not j.has("boat"):
			continue
		var b := RowBoat.new()
		b.kind = j.boat
		b.name = str(j.boat).to_pascal_case()
		add_child(b)
		var by := RojanShore.mooring(j)
		_stand(b, Vector3(by.x, rojan.terrain.lake2_level, by.y), atan2(j.dir.x, j.dir.y))
		boats.append(b)
	eagle = RojanEagle.new()
	eagle.name = "GiantEagle"
	add_child(eagle)
	wild = WildEagle.new().setup(rojan, eagle)
	add_child(wild)
	if wild.trust.tame:
		_perch(at)


## Level, open ground just outside a village.
func _clear_by(v: Vector3, r: float) -> Vector3:
	for i in 24:
		var a := deg_to_rad(65.0 + 137.5 * i)
		var p := v + Vector3(cos(a), 0.0, sin(a)) * (r + 4.0 + i)
		p.y = rojan.terrain.height(p.x, p.z)
		var level := maxf(absf(rojan.terrain.height(p.x + 2.0, p.z) - p.y), absf(rojan.terrain.height(p.x, p.z + 2.0) - p.y))
		var q := Vector2(p.x, p.z)
		if level < 0.35 and rojan.terrain.road_distance(q) > 6.0 and rojan.terrain.river_distance(q) > RojanRiver.WIDTH:
			return p
	return v + Vector3(r + 6.0, 0.0, 0.0)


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


## A vehicle's own place at the base; at a base without a yard for it, by
## the road there, one behind the other.
func yard(id: String) -> Transform3D:
	if rojan.home() != YARD:
		var by := roadside(rojan.home())
		var back := by.basis.z * 9.0 * PARKED.keys().find(id)
		return Transform3D(by.basis, rojan.terrain.ground(Vector2(by.origin.x + back.x, by.origin.z + back.z)))
	var c := rojan.terrain.place_point(YARD)
	var at: Vector2 = PARKED[id]
	return Transform3D(Basis.looking_at(Vector3.RIGHT), rojan.terrain.ground(Vector2(c.x, c.z) + at))


## On the edge of the nearest road, along it.
func roadside(id: String) -> Transform3D:
	var t := rojan.terrain
	var v: Vector2 = RojanTerrain.PLACES[id].at
	for i in 2400:
		var p := v + Vector2.from_angle(2.399963 * i) * (float(RojanTerrain.PLACES[id].radius) + 0.25 * i)
		var d := t.road_distance(p)
		if d < 2.0 or d > 2.8 or t.place_at(p) != "" or t.river_distance(p) < 30.0:
			continue
		var out := Vector2(t.road_distance(p + Vector2(0.5, 0)) - d, t.road_distance(p + Vector2(0, 0.5)) - d).normalized()
		var along := Vector3(-out.y, 0.0, out.x)
		if absf(t.height(p.x + along.x * 2.5, p.y + along.z * 2.5) - t.height(p.x - along.x * 2.5, p.y - along.z * 2.5)) < 0.5:
			return Transform3D(Basis.looking_at(along), t.ground(p))
	return Transform3D(Basis.IDENTITY, _clear_by(t.place_point(id), float(RojanTerrain.PLACES[id].radius)))


func _park(c: Offroader, at: Vector3, yaw: float) -> void:
	if c is Speedboat:
		(c as Speedboat).moor(at, yaw)
		return
	c.linear_velocity = Vector3.ZERO
	c.angular_velocity = Vector3.ZERO
	c.global_transform = Transform3D(Basis(Vector3.UP, yaw), Vector3(at.x, maxf(at.y, rojan.terrain.height(at.x, at.z)) + 0.75, at.z))
	c.reset_physics_interpolation()


## Sets one of them down at `at` (the owner's panel). False when it is being
## ridden or there is no such ride.
func fetch(id: String, at: Vector3, yaw: float) -> bool:
	for c in cars:
		if c.name.to_snake_case() == id or c.kind == id:
			if rojan.player.vehicle == c:
				return false
			_park(c, at, yaw)
			return true
	var m: RideMount = eagle if id == "eagle" else null
	for h in kept:
		if h.kind == id:
			m = h
	if m == null or rojan.player.saddle.mount == m:
		return false
	if m == eagle:
		wild.befriend()
	_stand(m, at, yaw)
	return true


func _exit_tree() -> void:
	RideMount.terrain = null
	RideMount.surface_of = Callable()


func _all() -> Array[RideMount]:
	var out: Array[RideMount] = []
	for m: RideMount in [horse, eagle]:
		if m:
			out.append(m)
	for h in kept:
		out.append(h)
	for b in boats:
		out.append(b)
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
			if m == eagle and eagle.wild:
				wild.settle()
				continue
			_stand(m, rojan.terrain.place_point(rojan.home()) + Vector3(-7.0, 0.0, 12.0), 0.0)
		var d := at.distance_to(p.global_position)
		calls = calls or (not KEPT.has(m.kind) and not m is RowBoat and not (m == eagle and eagle.wild) and m.is_alive() and not m.coming and d > CALL_NEAR and d < (RojanEagle.CALL_FAR if m == eagle else RojanHorse.CALL_FAR))
	_offer_mending()
	rojan.hud.show_call(calls and not p.saddle.on and p.vehicle == null and not p.dead and not p.seat.on)


# --- mending a vehicle ----------------------------------------------------------

## At the bonnet of one that has suffered, on foot, tools can be got out.
func _offer_mending() -> void:
	if mend == null:
		mend = Interactable.create("Mend", 1.1)
		mend.name = "Mend"
		mend.interact_priority = 1
		mend.interacted.connect(func(_p: Player) -> void: _mend())
		add_child(mend)
	_mending = null
	var p := rojan.player
	if p.vehicle == null and not p.saddle.on and not p.seat.on:
		var least := 7.0
		for c in cars + ([rojan.car] if rojan.car is Offroader and rojan.car not in cars else []):
			if is_instance_valid(c) and c.is_inside_tree() and c.driver == null and c.hurt.needs_mending():
				var d: float = c.global_position.distance_to(p.global_position)
				if d < least:
					least = d
					_mending = c
	mend.enabled = _mending != null
	if _mending:
		mend.global_position = _mending.mending_spot(p.global_position)
		mend.prompt = "Change the tyre" if _mending.hurt.flat.has(true) else "Mend (%d%%)" % roundi(_mending.hurt.share() * 100.0)


func _mend() -> void:
	var c := _mending
	if c == null or rojan.land != null and rojan.land.busy():
		return
	var to := c.global_position - rojan.player.global_position
	rojan.player.facing = Vector3(to.x, 0.0, to.z).normalized()
	if rojan.land and not await rojan.land.chores.work("wooden_hammer_01", "impact_metal", 3.0):
		return
	if is_instance_valid(c) and c.driver == null:
		rojan.hud.toast(c.hurt.mend(), 2.4)
		_offer_mending()


# --- the save -----------------------------------------------------------------

func to_dict() -> Dictionary:
	var out := {}
	for m in _all():
		var p := m.global_position
		out[m.kind] = [p.x, p.y, p.z, m.yaw, m.health / m.max_health]
	for c in cars:
		var q := c.global_position
		out[c.kind] = [q.x, q.y, q.z, c.global_basis.get_euler().y, c.health / Offroader.HULL]
	return out


## Left in the air, the eagle is found on the ground below.
func from_dict(d: Dictionary) -> void:
	for m in _all():
		if d.has(m.kind) and not (m == eagle and eagle.wild):
			var h: Array = d[m.kind]
			_stand(m, Vector3(h[0], h[1], h[2]), h[3])
			m.health = maxf(0.2, h[4]) * m.max_health
	for c in cars:
		if d.has(c.kind):
			var h: Array = d[c.kind]
			c.health = maxf(0.2, h[4]) * Offroader.HULL
			if c is Speedboat:
				_park(c, Vector3(h[0], 0.0, h[2]), h[3])
				continue
			var once := roadside(ONCE[c.kind]).origin if ONCE.has(c.kind) else Vector3.INF
			if Vector2(h[0], h[2]).distance_to(Vector2(once.x, once.z)) < 4.0:
				continue       # never driven: it is in the yard now
			_park(c, Vector3(h[0], rojan.terrain.height(h[0], h[2]), h[2]), h[3])


## Checks the raw field of a save: clean, {} when it is not there, or null
## when it is wrong.
static func parse(v: Variant) -> Variant:
	if typeof(v) != TYPE_DICTIONARY:
		return null
	var out := {}
	for id: Variant in v:
		if typeof(id) != TYPE_STRING or (id not in ["horse", "eagle", "boat", "boat_west", "speedboat"] and not KEPT.has(id) and not PARKED.has(id)):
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
