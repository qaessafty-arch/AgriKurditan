class_name RojanTowns
extends RefCounted
## The towns of the settled land (F115), and the people on the roads. Valley
## Town stands along the Long Valley's road; Hill Town, of tall stone houses,
## where the southern road leaves the Far Hills. Each has a wide square with a
## well, a fire and a ring of open stalls that sell what the villages round it
## grow, and rings of houses with lanes between them (RojanVillage), in shapes
## they share (RojanHousePool). Market Town, with its covered hall, is
## RojanTown's. All are invented: no real town is copied.

const IDS := ["valley_town", "hills_town"]
static var _pale: StandardMaterial3D
const SQUARE := 21.0
const HOUSES := 74
const STALLS := 9
const TOWER := Vector2(2.6, 15.0)     ## the watch-tower's radius and height
const FARMS := {"valley_town": PI, "hills_town": 1.4}
const GOODS := {
	"valley_town": ["wheat_village", "gate_hamlet", "poplar_hamlet", "shepherd_hamlet", "threshing_hamlet", "scarp_village", "pass_hamlet", "long_valley_hamlet", "north_hamlet"],
	"hills_town": ["orchard_village", "meadow_village", "lower_hills_hamlet", "reed_hamlet", "ford_hamlet", "walnut_hamlet", "ridge_hamlet", "bend_hamlet", "far_hills_hamlet"],
}
const CLOTHS := ["7a6a4e", "6e4a3a", "5d6150", "4b5560", "8a7a5c"]
const OFF_ROAD := 5.4          ## travellers keep this far from the road's middle
const TRAVEL_EVERY := 380.0    ## metres of road from one group to the next
const STRIDE := 10.0
const TRAVEL := 120.0          ## and how far each goes before turning back


static func build(s: RojanSettlements, id: String) -> void:
	var c: Vector2 = RojanTerrain.PLACES[id].at
	s._rng.seed = hash(id)
	var first := s.buildings.size()
	s._well(c + Vector2(-2, 2))
	s.prop("stone_fire_pit", c + Vector2(4, -4), 0.0, false, 0.0, "structures")
	s.clear.append([c, SQUARE - 1.0])
	var v := RojanVillage.new(s, c, SQUARE)
	v.style = RojanRegions.style(id).duplicate()
	v.style.rug_key = RojanSurfaces.rug(RojanRegions.root(id), v.style.rug)
	v.like = id          # taller than the villages it is like
	v.share_from = 0
	v.field_side = FARMS[id]
	await v.houses(HOUSES, Vector2(5.6, 8.8), Vector2(5.0, 7.0), Vector2(3.0, 3.6), 0.45)
	if Settings.phone_value(true, false):
		for h: Node3D in s.buildings.slice(first):
			(h.get_node("Mesh") as MeshInstance3D).lod_bias = 0.2
	await LoadPacer.breathe()
	v.surround(6, id)
	await LoadPacer.breathe()
	s._lay_paths(id, c, SQUARE - 3.0, first)
	await LoadPacer.breathe()
	_bazaar(s, id, v)
	await LoadPacer.breathe()
	s._people(id, v, first, int(Settings.phone_value(12, 52)), _met(s, id, v))


## The stalls round the square, their backs to the houses, clear of the lanes.
static func _bazaar(s: RojanSettlements, id: String, v: RojanVillage) -> void:
	var c := v.at
	var wares := RojanWares.new(hash([id, "wares"]))
	var stand := RojanWares.new(hash([id, "stalls"]))
	var solids: Array = []
	var sellers: Array[RojanRound] = []
	var buys: Array = []
	var tower := _tower(s, id, v)
	var taken: Array = []
	var places: Array = []         # [middle, which way it faces]
	for i in 26:
		var out := Vector2.from_angle(v.lanes[0] + i * TAU / 26.0)
		places.append([c + out * (SQUARE - 4.6), -out])
	# and two rows back to back in the middle, on the side with the most room
	var mid := Vector2.from_angle(v.lanes[1] + 0.8)
	for k in 3:
		for side: float in [1.0, -1.0]:
			places.append([c + mid * (7.4 + side * 2.2) + mid.orthogonal() * (k - 1) * RojanDaily.STALL_EVERY, mid * side])
	var ring := 0
	for i in places.size():
		var p: Vector2 = places[i][0]
		if i < 26 and ring >= STALLS:
			continue
		if v.off_lane(p) < (5.2 if i < 26 else 3.6) or s.terrain.road_distance(p) < 7.5 or s._slope(p) > 0.08 \
				or p.distance_to(tower) < TOWER.x + 2.4 or taken.any(func(t: Array) -> bool: return p.distance_to(t[0]) < (4.4 if i < 26 else 3.0)) \
				or [c + Vector2(-2, 2), c + Vector2(4, -4)].any(func(q: Vector2) -> bool: return p.distance_to(q) < 3.4):
			continue
		ring += int(i < 26)
		var front: Vector2 = places[i][1]
		var turn := atan2(front.x, front.y)
		var n := taken.size()
		var goods: Array = GOODS[id]
		RojanDaily.stall(s, stand, wares, solids, s.terrain.ground(p), turn,
			[goods[n % goods.size()], goods[(n + 4) % goods.size()], goods[(n + 7) % goods.size()]], Color(CLOTHS[n % CLOTHS.size()]))
		sellers.append(RojanRound.new("seller", [RojanRound.stop(p - front * 0.95, turn, &"Idle_Talking" if n % 2 == 0 else &"Idle", &"" if n % 2 == 0 else &"PickUp_Table", 9.0)]))
		buys.append(RojanRound.stop(p + front * 1.1, turn + PI, &"Idle", &"PickUp_Table", 7.0))
		for k in 3:            # sacks and baskets of more beside the seller
			var q := s.terrain.ground(p - front * 1.5 + front.orthogonal() * (k * 0.62 - 1.5))
			wares.turned(q, [[0.20, 0.0], [0.27, 0.10], [0.25, 0.38], [0.21, 0.50], [0.25, 0.56], [0.19, 0.50], [0.0, 0.47]], Color("6b5b42") * (0.8 + 0.12 * k), 10)
			wares._mound(q + Vector3.UP * 0.45, 0.19, 0.10, [Color("8c7a58"), Color("6e4a34"), Color("7f684a")][(n + k) % 3])
		taken.append([p, 2.4])
	var held := taken + [[tower, TOWER.x + 0.6]]
	s.set_meta("stalls_" + id, held)
	if taken.is_empty():
		push_warning("Rojan: no room for %s's market" % id)
		return
	s.add_child(stand.node("Stalls_" + id))
	RojanDaily._block(s, solids)
	# a buyer to every other seller, so a phone's fewer people are some of each
	var jobs: Array[RojanRound] = []
	for i in sellers.size():
		if i % 2 == 0:
			# on to another stall, if nothing stands on the way there
			var stops: Array = [buys[i]]
			var others := range(1, buys.size()).map(func(k: int) -> Dictionary: return buys[(i + k) % buys.size()])
			for to: Dictionary in others:
				var a: Vector2 = buys[i].at
				var b: Vector2 = to.at
				if a.distance_to(b) > 12.0 or not _open(a, b, c, tower, taken):
					continue
				stops.append(to)
				for k in 5:           # and nothing is set down there later (RojanDaily)
					held.append([a.lerp(b, k / 4.0), 0.4])      # (Array is shared with the meta)
				break
			jobs.append(RojanRound.new("buyer", stops))
		jobs.append(sellers[i])
	var folk := RojanFolk.new().setup(s.terrain, c, int(Settings.quality_value(5, Settings.phone_value(6, jobs.size()), jobs.size())), [], [])
	folk.name = "Market_folk_" + id
	folk.dress = RojanRegions.dress(id)
	folk.jobs = jobs
	folk.goods = wares.node("Goods_" + id)
	s.add_child(folk.goods)
	s.add_child(folk)
	var talk := Interactable.create("Talk", 1.5)
	talk.name = "TownTalk_" + id
	folk.add_child(talk)
	var ask: Vector2 = (taken[0][0] as Vector2).move_toward(c, 1.3)
	talk.position = Vector3(ask.x - c.x, s.terrain.height(ask.x, ask.y), ask.y - c.y)


## Whether nothing stands on the way from a to b: no stall, well, fire or tower.
static func _open(a: Vector2, b: Vector2, c: Vector2, tower: Vector2, stalls: Array) -> bool:
	var things: Array = [[c + Vector2(-2, 2), 1.7], [c + Vector2(4, -4), 1.6], [tower, TOWER.x + 0.7]]
	for t: Array in stalls:
		# a buyer stands 1.1 m before the stall's middle; its table is 1.3 m to either side
		things.append([t[0], 1.0])
	for t: Array in things:
		if Geometry2D.get_closest_point_to_segment(t[0], a, b).distance_to(t[0]) < float(t[1]):
			return false
	return true


## Where people stand and talk on the open square, two or three together.
static func _met(s: RojanSettlements, id: String, v: RojanVillage) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([id, "met"])
	var out: Array = []
	var held: Array = (s.get_meta("stalls_" + id) as Array).duplicate()
	held.append_array([[v.at + Vector2(-2, 2), 1.2], [v.at + Vector2(4, -4), 1.2]])
	for i in 200:
		if held.size() > (s.get_meta("stalls_" + id) as Array).size() + 9:
			break
		var p := v.at + Vector2.from_angle(rng.randf() * TAU) * SQUARE * 0.92 * sqrt(rng.randf())
		if s.terrain.road_distance(p) < RojanTerrain.ROAD_HALF + 1.0 or held.any(func(h: Array) -> bool: return p.distance_to(h[0]) < float(h[1]) + 1.3):
			continue
		var n := 2 + int(rng.randf() < 0.4)
		var turn := rng.randf() * TAU
		for k in n:
			var off := Vector2.from_angle(turn + TAU * k / n) * (0.5 + 0.1 * n)
			out.append([p + off, atan2(-off.x, -off.y), &"Idle_Talking" if k == 0 else &"Idle"])
		held.append([p, 1.2])
	return out


## An old round watch-tower at the square's edge, higher than any roof, to
## find the town by. Of the citadel's rubble stone, with a timber gallery.
static func _tower(s: RojanSettlements, id: String, v: RojanVillage) -> Vector2:
	var p := v.at
	for k in 24:
		p = v.at + Vector2.from_angle(v.lanes[2] + 0.75 + k * 0.26) * (SQUARE - TOWER.x - 1.0)
		if v.off_lane(p) > TOWER.x + 2.8 and s.terrain.road_distance(p) > TOWER.x + 5.0:
			break
	var b := RojanCitadel._Kit.new()
	b.cylinder("stone", Vector3(0, (TOWER.y - 1.5) * 0.5, 0), TOWER.x, TOWER.y + 1.5, true)
	b.cylinder("stone", Vector3(0, 0.3, 0), TOWER.x + 0.25, 1.0, false)
	b.cylinder("wood", Vector3(0, TOWER.y - 2.4, 0), TOWER.x + 0.75, 0.16, false)
	b.cylinder("stone", Vector3(0, TOWER.y + 0.05, 0), TOWER.x + 0.16, 0.24, false)
	for i in 12:
		var a := TAU * i / 12.0
		var out := Vector3(cos(a), 0, sin(a))
		var turned := Basis(Vector3.UP, -a)
		b.box("stone", Transform3D(turned, out * (TOWER.x - 0.2) + Vector3.UP * (TOWER.y + 0.6)), Vector3(0.45, 1.0, 0.72), false)
		b.box("wood", Transform3D(turned, out * (TOWER.x + 0.66) + Vector3.UP * (TOWER.y - 1.85)), Vector3(0.09, 1.1, 0.09), false)
		b.box("wood", Transform3D(turned, out * (TOWER.x + 0.35) + Vector3.UP * (TOWER.y - 2.62)), Vector3(0.75, 0.16, 0.12), false)
		b.box("wood", Transform3D(turned, out * (TOWER.x + 0.66) + Vector3.UP * (TOWER.y - 1.32)), Vector3(0.07, 0.07, 1.72), false)
		if i % 3 == 0:
			for high: float in [0.32, 0.56, 0.93]:
				b.box("wood", Transform3D(turned, out * (TOWER.x + 0.02) + Vector3.UP * TOWER.y * high), Vector3(0.2, 1.05, 0.4), false)
	var door := Basis(Vector3.UP, -(v.at - p).angle())
	b.box("wood", Transform3D(door, door * Vector3(TOWER.x + 0.12, 1.05, 0)), Vector3(0.2, 2.1, 1.1), false)
	b.box("stone", Transform3D(door, door * Vector3(TOWER.x + 0.12, 2.25, 0)), Vector3(0.4, 0.3, 1.6), false)
	var node := b.finish("Tower_" + id)
	# in the light stone of the houses round it, not the citadel's grey (their
	# own surface is laid on flat walls: round a tower it smears)
	if _pale == null:
		_pale = RojanSurfaces.material("stone").duplicate()
		_pale.albedo_color = Color(1.75, 1.78, 1.8)
	var mesh := (node.get_node("Mesh") as MeshInstance3D).mesh as ArrayMesh
	for i in mesh.get_surface_count():
		if mesh.surface_get_material(i) == RojanSurfaces.material("stone"):
			mesh.surface_set_material(i, _pale)
	node.position = s.terrain.ground(p)
	s.add_child(node)
	s.clear.append([p, TOWER.x + 1.2])
	return p


## People on the way from one place to the next, two or three together, along
## the roads that no militia sits on. They are villagers like the others
## (RojanFolk): made when the player comes near, indoors by night.
static func travellers(s: RojanSettlements) -> void:
	var segs := s.terrain._road_segments
	var i := 0
	while i < segs.size():
		# one road, end to end
		var road := PackedVector2Array([segs[i][0]])
		while true:
			road.append(segs[i][1])
			i += 1
			if i >= segs.size() or (segs[i][0] as Vector2).distance_to(road[-1]) > 0.1:
				break
		var verge := _verge(road)
		var steps := int(TRAVEL / STRIDE)
		var k := 4
		while k + steps < verge.size():
			var walk := verge.slice(k, k + steps + 1)
			if not Array(walk).all(func(p: Vector2) -> bool: return _calm(s, p)):
				k += 4             # not here: a little further on
				continue
			var mid := walk[steps / 2]
			var folk := RojanFolk.new().setup(s.terrain, mid, int(Settings.quality_value(1, Settings.phone_value(1, 3), 3)), [walk], [])
			folk.name = "Travellers_%d_%d" % [roundi(mid.x), roundi(mid.y)]
			folk.dress = RojanRegions.dress(_nearest(mid))
			s.add_child(folk)
			k += int(TRAVEL_EVERY / STRIDE)


## The road's right-hand verge, a point every STRIDE metres.
static func _verge(road: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	var left := 0.0
	for i in road.size() - 1:
		var a := road[i]
		var b := road[i + 1]
		var along := (b - a).normalized()
		var d := left
		while d < a.distance_to(b):
			out.append(a + along * d + along.orthogonal() * OFF_ROAD)
			d += STRIDE
		left = d - a.distance_to(b)
	return out


static func _calm(s: RojanSettlements, p: Vector2) -> bool:
	if s.terrain.road_distance(p) < RojanTerrain.ROAD_HALF or s.terrain.river_distance(p) < 16.0 or s.terrain.place_at(p) != "" \
			or s._slope(p) > 0.3 or not s.is_free(p, 0.6) or RojanForest.weight(p) > 0.3:
		return false
	for id: String in RojanTerrain.PLACES:
		var pl: Dictionary = RojanTerrain.PLACES[id]
		if pl.side == "militia" and p.distance_to(pl.at) < float(pl.radius) + 260.0:
			return false
	for id: String in RojanForces.BEATS:
		if p.distance_to(RojanForces.BEATS[id].at) < float(RojanForces.BEATS[id].radius) + 160.0:
			return false
	return true


static func _nearest(p: Vector2) -> String:
	var best := "old_village"
	for id: String in RojanRegions.PLACES:
		if p.distance_to(RojanTerrain.PLACES[id].at) < p.distance_to(RojanTerrain.PLACES[best].at):
			best = id
	return best
