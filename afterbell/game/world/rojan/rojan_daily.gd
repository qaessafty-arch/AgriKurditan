class_name RojanDaily
extends RefCounted
## A village's ordinary day: a low table with two benches where tea is
## poured, a cloth with the harvest drying, water carried from the well to a
## door, someone on their knees in the garden; and one market, on the road
## out of the Old Village. This finds the room, builds the things
## (RojanWares) and hands RojanFolk the work (RojanRound).
##
## Nothing here draws from the settlements' own dice, so no house, wall or
## tree moved when it was added, and co-op players see the same places.

const SEAT := 0.45             ## a bench's height
const TABLE := Vector3(1.25, 0.42, 0.62)
const CLOTH := Vector2(2.3, 1.5)
const BENCH_OFF := 0.75        ## a bench's middle from the table's
const STALL := Vector2(2.6, 1.0)
const STALL_EVERY := 3.7
const AWNINGS := ["9a8a6a", "6e4a3a", "7a7660"]
## what lies on each stall's three trays
const STALLS := [["west_terrace", "mill_hamlet", "spring_hamlet"], ["pasture_hamlet", "south_hamlet", "lodge_hamlet"], ["north_hamlet", "riverside_hamlet", "long_valley_hamlet"]]

static var _kettle: Mesh
static var _bucket: Mesh

var jobs: Array[RojanRound] = []
var table := {}                ## the free places at the tea table (RojanTea)
var s: RojanSettlements
var v: RojanVillage
var id := ""
var taken: Array = []          ## [centre, radius] of what stands on the square
var _homes: Array[Node3D] = []
var _wares: RojanWares
var _solid: Array = []         ## [centre, size, turn] of what blocks the way


func _init(settlements: RojanSettlements, village: RojanVillage, place: String, first: int, doors: PackedVector2Array) -> void:
	s = settlements
	v = village
	id = place
	var old := id == "old_village"
	var well := v.at + (Vector2(4, -3) if old else Vector2(-2, 2))
	var fire := v.at + (Vector2(-6, 5) if old else Vector2(4, -4))
	var host := v.at + (Vector2(3.5, 4.5) if old else RojanHosts.AT)
	taken = [[well, 1.0], [fire, 0.8], [host, 0.9], [v.at + Vector2.from_angle(v.lanes[1] + 0.7) * v.square * 0.62, 0.5]]
	if old:
		taken.append([v.at + Vector2(-3.0, 9.0), 1.2])     # where the elder looks to
	if id in RojanTowns.IDS:
		taken.append_array(s.get_meta("stalls_" + id))
	if id == RojanTown.ID:
		# the covered market stands in the middle, with its own work in it
		well = s.get_meta("town_well")
		taken[0] = [well, 1.0]
		var along := Vector2.from_angle(v.lanes[0])
		for k in range(-3, 4):
			taken.append([v.at + along * k * RojanTown.BAY, RojanTown.HALL + 1.2])
	for i in range(first, s.buildings.size()):
		if s.buildings[i].has_meta("size"):
			_homes.append(s.buildings[i])
	_wares = RojanWares.new(hash([id, "daily"]))
	var table := _room(1.75, host)
	if table != Vector2.INF and id != RojanTown.ID:      # no fire burns on the town's square to brew over
		_tea(table, fire)
	var mat := _room(1.6, well)
	if mat != Vector2.INF:
		_harvest(mat)
	_water(well, doors)
	_garden()
	if old:
		_bystander(host)
	var node := _wares.node("Daily_%s" % id)
	s.add_child(node)
	_block(s, _solid)


## Open ground on the square, `r` round, as near `to` as there is; INF when
## the square is full.
func _room(r: float, to: Vector2) -> Vector2:
	var best := Vector2.INF
	var score := INF
	for k in 160:
		var p := v.at + Vector2.from_angle(k * 2.399963) * sqrt(k / 160.0) * (v.square - 1.4 - r * 0.6)
		if p.distance_to(to) >= score or s._slope(p) > 0.05:
			continue
		var ok := true
		for t: Array in taken:
			ok = ok and p.distance_to(t[0]) > r + float(t[1])
		for l in v.lanes:
			# whoever comes in by a lane is not met by furniture
			ok = ok and p.distance_to(Geometry2D.get_closest_point_to_segment(p, v.at + Vector2.from_angle(l) * v.square * 0.75, v.at + Vector2.from_angle(l) * 60.0)) > r + 0.4
		if ok:
			best = p
			score = p.distance_to(to)
	if best != Vector2.INF:
		taken.append([best, r])
	return best


func _y(p: Vector2) -> float:
	return s.terrain.height(p.x, p.y)


## The table, its two benches and glasses, two guests, and the round of
## whoever pours: from the kettle on the fire to one end of the table, the
## other end, and back.
func _tea(p: Vector2, fire: Vector2) -> void:
	var to_fire := (fire - p).normalized()
	var turn := -to_fire.angle()
	var side := to_fire.orthogonal()
	var y := _y(p)
	_bench_like(_wares, p, y, TABLE, turn)
	_solid.append([Vector3(p.x, y + TABLE.y * 0.5, p.y), TABLE, turn])
	for k: float in [-1.0, 1.0]:
		var b := p + side * BENCH_OFF * k
		_bench_like(_wares, b, y, Vector3(1.35, SEAT, 0.34), turn)
		_solid.append([Vector3(b.x, y + SEAT * 0.5, b.y), Vector3(1.35, SEAT, 0.34), turn])
	var on := Vector3(p.x, y + TABLE.y, p.y)
	var along := Vector3(to_fire.x, 0, to_fire.y)
	var across := Vector3(side.x, 0, side.y)
	for g: Vector2 in [Vector2(-0.36, -0.2), Vector2(0.36, 0.2)]:
		_wares.glass(on + along * g.x + across * g.y)
	_wares.bread(on + along * 0.02)
	_wares.turned(on + along * -0.5, [[0.03, 0.0], [0.055, 0.035], [0.05, 0.035], [0.0, 0.028]], Color("d8d2c4"))    # sugar
	_wares.kettle(Vector3(fire.x, _y(fire) + 0.16, fire.y), 1.35, RojanWares.SOOT)
	if _kettle == null:
		var w := RojanWares.new(1)
		w.kettle(Vector3.ZERO, 0.85)
		_kettle = w.small_mesh()
	var ends := [p + to_fire * 1.15, p - to_fire * 1.15]
	var brew := fire - to_fire * 1.2
	var back := p + to_fire * 1.15 + side * 1.35
	var past := p - to_fire * 1.15 + side * 1.35
	jobs.append(RojanRound.new("server", [
		RojanRound.stop(brew, _to(brew, fire), &"Idle", &"Interact", 7.0),
		RojanRound.stop(ends[0], _to(ends[0], p), &"Idle", &"PickUp_Table", 6.0),
		RojanRound.stop(back, _to(back, past), &"Idle", &"", 0.0),
		RojanRound.stop(past, _to(past, ends[1]), &"Idle", &"", 0.0),
		RojanRound.stop(ends[1], _to(ends[1], p), &"Idle", &"PickUp_Table", 6.0),
		RojanRound.stop(past, _to(past, back), &"Idle", &"", 0.0),
		RojanRound.stop(back, _to(back, brew), &"Idle", &"", 0.0)], _kettle, 0.24))
	for k: float in [-1.0, 1.0]:
		var seat := p + side * BENCH_OFF * k + to_fire * 0.3 * k
		jobs.append(RojanRound.new("guest", [RojanRound.stop(seat, _to(seat, seat - side * k), &"Sitting_Talking" if k < 0.0 else &"Sitting_Idle", &"", 6.0, 0.0)]))
	# the other end of each bench is free: the player's and the host's
	table = {"mid": p, "ends": [p + to_fire * 1.95, p - to_fire * 1.95], "keep": taken}
	for k: float in [1.0, -1.0]:
		var seat := p + side * BENCH_OFF * k - to_fire * 0.32 * k
		var out := seat + side * 0.75 * k
		var glass := p + side * 0.27 * k - to_fire * 0.2 * k
		var who := "" if k > 0.0 else "host_"
		table[who + "seat"] = s.terrain.ground(seat)
		table[who + "out"] = s.terrain.ground(out)
		table[who + "yaw"] = _to(seat, seat - side * k)
		table[who + "glass"] = Vector3(glass.x, y + TABLE.y, glass.y)


## A plank top on two trestles: a table or a bench.
static func _bench_like(w: RojanWares, p: Vector2, y: float, size: Vector3, turn: float) -> void:
	var b := Basis(Vector3.UP, turn)
	var c := Vector3(p.x, y, p.y)
	w.wood.box("wood", c + Vector3.UP * (size.y - 0.025), Vector3(size.x, 0.05, size.z), turn)
	for k: float in [-1.0, 1.0]:
		w.wood.box("wood", c + b * Vector3(k * size.x * 0.36, (size.y - 0.05) * 0.5 - 0.1, 0), Vector3(0.07, size.y + 0.15, size.z * 0.78), turn)


static func _to(from: Vector2, to: Vector2) -> float:
	return atan2(to.x - from.x, to.y - from.y)


## The hamlet's harvest on its cloth, and someone kneeling to turn it.
func _harvest(p: Vector2) -> void:
	var turn := -(v.at - p).angle() + PI * 0.5
	if RojanWares.GOODS.has(id):
		_wares.drying(id, p, CLOTH, turn, _at)
	else:
		_wares.drying("mill_hamlet", p, CLOTH, turn, _at)
	var out := Vector2(0, CLOTH.y * 0.5 + 0.32).rotated(-turn)
	var knees := p + out
	jobs.append(RojanRound.new("harvest", [RojanRound.stop(knees, _to(knees, p), &"Fixing_Kneeling")]))


func _at(q: Vector2) -> float:
	return _y(q)


## Water from the well to a house with a clear way to its door.
func _water(well: Vector2, doors: PackedVector2Array) -> void:
	var best := Vector2.INF
	for d in doors:
		var before := d + (v.at - d).normalized() * 1.5
		if before.distance_to(v.at) < v.square + 9.0 and _way(well, before) and (best == Vector2.INF or before.distance_to(well) > best.distance_to(well)):
			best = before
	if best == Vector2.INF:
		return
	if _bucket == null:
		var w := RojanWares.new(2)
		w.bucket(Vector3.ZERO)
		_bucket = w.small_mesh()
	var fill := well + (best - well).normalized() * 1.4
	jobs.append(RojanRound.new("water", [
		RojanRound.stop(fill, _to(fill, well), &"Idle", &"PickUp_Table", 7.0),
		RojanRound.stop(best, _to(best, best + (best - v.at)), &"Idle", &"Interact", 4.0)], _bucket, 0.44))


## A man who stands watching the square (RojanBystander), out of the way of
## those who work on it.
func _bystander(near: Vector2) -> void:
	var p := _room(0.7, near + (near - v.at).orthogonal())
	if p == Vector2.INF:
		return
	for job in jobs:
		for k in job.stops.size():
			var a: Vector2 = job.stops[k].at
			var b: Vector2 = job.stops[(k + 1) % job.stops.size()].at
			if Geometry2D.get_closest_point_to_segment(p, a, b).distance_to(p) < 0.6:
				return
	var man := RojanBystander.new()
	man.name = "Bystander"
	man.position = Vector3(p.x, _y(p), p.y)
	man.rotation.y = _to(p, v.at)
	s.add_child(man)


## Nothing stands between the well and `to`.
func _way(well: Vector2, to: Vector2) -> bool:
	var a := well + (to - well).normalized() * 1.4
	for t: Array in taken:
		if t[0] != well and Geometry2D.get_closest_point_to_segment(t[0], a, to).distance_to(t[0]) < float(t[1]) + 0.35:
			return false
	for hs in _homes:
		var size: Vector3 = hs.get_meta("size")
		var box := PackedVector2Array()
		for k: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			var c := hs.transform * Vector3(k.x * (size.x * 0.5 + 0.4), 0, k.y * (size.y * 0.5 + 0.4))
			box.append(Vector2(c.x, c.z))
		if not Geometry2D.intersect_polyline_with_polygon(PackedVector2Array([a, to]), box).is_empty():
			return false
	return true


## On their knees between two rows of the walled garden, and moving along.
func _garden() -> void:
	if v.plots.size() < 2:
		return
	var c: Vector2 = v.plots[1][0]          # the second plot is the garden
	var out := (c - v.at).normalized()
	var side := out.orthogonal()
	var stops: Array = []
	for k: float in [-3.0, 0.5, 3.5, 0.5]:
		var p := c - out * 1.3 + side * k
		stops.append(RojanRound.stop(p, _to(p, p + out), &"Fixing_Kneeling", &"", 14.0))
	jobs.append(RojanRound.new("garden", stops))


static func _block(parent: Node3D, solids: Array) -> void:
	var body := StaticBody3D.new()
	for spec: Array in solids:
		var shape := BoxShape3D.new()
		shape.size = spec[1]
		var own := body.create_shape_owner(body)
		body.shape_owner_add_shape(own, shape)
		body.shape_owner_set_transform(own, Transform3D(Basis(Vector3.UP, spec[2]), spec[0]))
	parent.add_child(body)


# --- the market -----------------------------------------------------------

## Three stalls by the road out of the Old Village. They hold what the eight
## hamlets grow; the sellers are the Old Village's own people, so no
## region's dress is worn out of its place.
static func market(s: RojanSettlements) -> void:
	var from: Vector2 = RojanTerrain.PLACES.old_village.at
	var road := (Vector2(-860, -160) - from).normalized()
	var side := road.orthogonal()
	var at := Vector2.INF
	for d in range(38, 130, 2):
		for k: float in [1.0, -1.0]:
			for off: float in [9.0, 11.0, 13.0]:
				var p := from + road * d + side * k * off
				if at == Vector2.INF and _market_fits(s, p, road):
					at = p
	if at == Vector2.INF:
		push_warning("Rojan: no room for the market")
		return
	var nearest := Geometry2D.get_closest_point_to_segment(at, from, from + road * 400.0)
	var front := (nearest - at).normalized()       # the stalls face the road
	var turn := atan2(front.x, front.y)
	var wares := RojanWares.new(hash("rojan_market"))
	var stand := RojanWares.new(hash("rojan_stalls"))
	var solids: Array = []
	var jobs: Array[RojanRound] = []
	var b := Basis(Vector3.UP, turn)
	var right := Vector2(b.x.x, b.x.z)
	var stops: Array = []
	for i in 3:
		var p := at + right * (i - 1) * STALL_EVERY
		var y := s.terrain.height(p.x, p.y)
		stall(s, stand, wares, solids, Vector3(p.x, y, p.y), turn, STALLS[i], Color(AWNINGS[i]))
		var behind := p - front * 0.95
		jobs.append(RojanRound.new("seller", [RojanRound.stop(behind, turn, &"Idle_Talking" if i == 1 else &"Idle", &"" if i == 1 else &"PickUp_Table")]))
		var buyer := p + front * 1.05 + right * 0.5
		stops.append(RojanRound.stop(buyer, turn + PI, &"Idle", &"PickUp_Table", 8.0))
	jobs.append(RojanRound.new("buyer", [RojanRound.stop(at + front * 1.1 - right * 0.7, turn + PI, &"Idle_Talking")]))
	jobs.append(RojanRound.new("buyer", stops))
	s.add_child(stand.node("Market_stalls"))
	_block(s, solids)
	s.clear.append([at, 6.5])
	var folk := RojanFolk.new().setup(s.terrain, at, int(Settings.quality_value(3, jobs.size(), jobs.size())), [], [])
	folk.name = "Market_folk"
	folk.jobs = jobs
	folk.goods = wares.node("Market_goods")
	s.add_child(folk.goods)
	s.add_child(folk)
	var talk := Interactable.create("Talk", 1.5)
	talk.name = "MarketTalk"
	folk.add_child(talk)
	var ask := front * 1.1
	talk.position = Vector3(ask.x, s.terrain.height(at.x + ask.x, at.y + ask.y), ask.y)


## One stall at c facing `turn`: a table with three trays under an awning.
static func stall(s: RojanSettlements, stand: RojanWares, wares: RojanWares, solids: Array, c: Vector3, turn: float, goods: Array, awning: Color) -> void:
	var b := Basis(Vector3.UP, turn)
	_bench_like(stand, Vector2(c.x, c.z), c.y, Vector3(STALL.x, 0.78, STALL.y), turn)
	solids.append([c + Vector3.UP * 0.39, Vector3(STALL.x, 0.78, STALL.y), turn])
	var tops: Array[Vector3] = []
	for k: Vector3 in [Vector3(-1.35, 2.35, 0.85), Vector3(1.35, 2.35, 0.85), Vector3(1.35, 1.95, -1.15), Vector3(-1.35, 1.95, -1.15)]:
		var top := c + b * k
		tops.append(top)
		var foot := s.terrain.height(top.x, top.z) - 0.2
		stand.wood.box("wood", Vector3(top.x, (foot + top.y) * 0.5, top.z), Vector3(0.07, top.y - foot, 0.07), turn)
	stand.awning(tops[0], tops[1], tops[2], tops[3], awning)
	for k in 3:
		wares.tray(goods[k], c + b * Vector3((k - 1) * 0.84, 0.78, 0.05), Vector2(0.78, 0.8), turn)


static func _market_fits(s: RojanSettlements, p: Vector2, along: Vector2) -> bool:
	var g := s.get_node_or_null("Green_old_village")
	if s.terrain.road_distance(p) < RojanTerrain.ROAD_HALF + 3.0 or s._slope(p) > 0.05:
		return false
	for k: Array in s.clear:
		if p.distance_to(k[0]) < 6.0 + float(k[1]):
			return false
	for m: float in [-5.5, 0.0, 5.5]:
		var q := p + along * m
		if s._slope(q) > 0.06 or RojanTrails.distance(q) < 3.5 or s.terrain.road_distance(q) < RojanTerrain.ROAD_HALF + 1.5 or RojanForest.weight(q) > 0.1:
			return false
		if absf(s.terrain.height(q.x, q.y) - s.terrain.height(p.x, p.y)) > 0.5:
			return false
	if g:
		for plot: Array in g.get_meta("plots"):
			if p.distance_to(plot[0]) < float(plot[1]) + 9.0:
				return false
		for kind: String in g.get_meta("trees"):
			for xf: Transform3D in g.get_meta("trees")[kind][0]:
				if p.distance_to(RojanTerrain.PLACES.old_village.at + Vector2(xf.origin.x, xf.origin.z)) < 7.0:
					return false
	return true
