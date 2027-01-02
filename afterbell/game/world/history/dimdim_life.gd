class_name DimdimLife
extends Node3D
## What makes Dimdim lived in: the ways trodden between its doors, wells and
## gates (EraWear), the yards of the castle and the village, the shelters of
## those who fled up the hill, and the gear of the army's camp (EraYard).

const V := DimdimLand.VILLAGE
const C := DimdimLand.CAMP

## Where those who fled up have pitched: under the walls and round the pool.
const SHELTERS := [[Vector2(20, -11), 10], [Vector2(12, -5), 80], [Vector2(40, -12), -20], [Vector2(44, 0), 100], [Vector2(42, 10), 70], [Vector2(18, 13), 170], [Vector2(36, 24), 190], [Vector2(74, -14), 0], [Vector2(98, -20), 10], [Vector2(98, 9), 90], [Vector2(124, 12), 200], [Vector2(134, 6), 190], [Vector2(136, -14), -60], [Vector2(-84, 8), 100], [Vector2(-108, 6), 80], [Vector2(-88, -8), 10]]

var place: DimdimPlace
var wear := EraWear.new(Rect2(-196, -60, 620, 480))
var castle: EraYard
var village: EraYard
var refuge: EraYard                ## in the castle, while the war lasts
var camp: EraYard


func _init(p: DimdimPlace) -> void:
	place = p
	name = "Life"


func build() -> void:
	_keep_clear()
	_castle()
	await LoadPacer.breathe()
	_village()
	await LoadPacer.breathe()
	_camp()
	wear.give(place.land)


func put(state: Dictionary) -> void:
	DimdimCountry._show(refuge, state.get("crowd", false))
	DimdimCountry._show(camp, state.get("army", false))
	DimdimCountry._show(village, not state.get("ruined", false))


## Nothing may stand where the story or anybody in it does.
func _keep_clear() -> void:
	var spots := place.fort.spots.merged(place.country.spots)
	place.spots = spots
	for s: String in spots:
		wear.keep(Vector2(spots[s].x, spots[s].z), 2.0)
	var chapter := HistoryBook.chapter("dimdim")
	for p: Vector3 in chapter.standing_places(place):
		wear.keep(Vector2(p.x, p.z), 0.9)


func _yard(called: String) -> EraYard:
	var y := EraYard.new(place.land, wear, called)
	add_child(y)
	return y


## A path from each front's door to the nearest of the great ways.
func _paths(fronts: Array, ways: Array) -> void:
	for w: Array in ways:
		wear.way(w[0], w[1], float(w[2]) * 1.3, 1.0)
	for f: Array in fronts:
		var from: Vector2 = f[3] + Vector2(sin(f[2]), cos(f[2])) * 1.6
		var best := Vector2.INF
		for w: Array in ways:
			var q := Geometry2D.get_closest_point_to_segment(from, w[0], w[1])
			if from.distance_to(q) < from.distance_to(best):
				best = q
		wear.way(from, best, 1.1, 0.75)


## [middle, size, turn, door, number] of each house, and the ground told of it.
func _fronts(huts: Array, doors: Array, houses: Array, built: Array, middle: Vector2, number: int) -> Array:
	var out: Array = []
	for i in huts.size():
		var h: Array = huts[i]
		out.append([middle + Vector2(h[0], h[1]), Vector2(h[2], h[3]), deg_to_rad(float(h[5])), Vector2(doors[i].x, doors[i].z), number + i])
	for i in houses.size():
		var h: Array = houses[i]
		var d: Vector3 = (built[i] as Node3D).transform * ((built[i] as Node3D).get_meta("door") as Vector3)
		out.append([middle + Vector2(h[0], h[1]), Vector2(h[2], h[3]), deg_to_rad(float(h[4])), Vector2(d.x, d.z), number + 60 + i])
	for f: Array in out:
		wear.building(f[0], f[1], f[2])
	return out


func _castle() -> void:
	for b: Array in [[DimdimFort.MOSQUE, Vector2(12.8, 9.8)], [DimdimFort.LORDS_HOUSE, Vector2(9.0, 16.4)], [DimdimFort.STABLE + Vector2(0, 2), Vector2(13.6, 5.8)], [DimdimFort.BUZLUK, Vector2(11, 11)], [DimdimFort.BUZLUK + Vector2(0, 12.8), Vector2(6, 5)], [DimdimFort.POOL, Vector2(17.4, 11.4)], [DimdimFort.STORES, Vector2(9, 6)]]:
		wear.building(b[0], b[1], 0.0)
	var fronts := _fronts(DimdimFort.HUTS, place.fort.doors, DimdimFort.HOUSES, place.fort.houses, Vector2.ZERO, 0)
	var south := Vector2(52, 26)
	var east := Vector2(140, 0)
	var inner := Vector2(8, 2)
	var pool := Vector2(28, 13)
	var mosque := Vector2(86, -13)
	var stores := Vector2(112, 15)
	var lord := Vector2(118, -8)
	_paths(fronts, [[south, pool, 2.2], [south, mosque, 2.2], [mosque, lord, 1.8], [pool, inner, 2.4], [pool, mosque, 2.0], [lord, east, 2.0], [mosque, stores, 1.6], [stores, east, 1.8], [south, stores, 1.6],
		[Vector2(-4, 1), Vector2(-72, 2), 2.4], [Vector2(-72, 2), Vector2(-120, -1), 2.2], [Vector2(-90, 0), Vector2(-100, -5), 1.4], [Vector2(-76, 2), Vector2(-74, 11), 1.8]])
	wear.spot(DimdimFort.POOL + Vector2(10.0, 0), 4.2, 3, 1.0)
	wear.spot(DimdimFort.POOL + Vector2(0, 6.4), 2.6, 3, 0.8)
	for s: Array in [[DimdimFort.STABLE, 9.0, 2, 1.0], [DimdimFort.STABLE, 8.0, 1, 0.8], [DimdimFort.STORES + Vector2(0, -5), 6.0, 2, 0.8]]:
		wear.spot(s[0], s[1], s[2], s[3])
	castle = _yard("CastleYards")
	for f: Array in fronts:
		castle.house(f[0], f[1], f[2], f[3], f[4], 0.72)
	castle.strew(["cart", "timber_pile", "stone_heap_low", "trough", "tether", "washing", "airing"], Vector2(70, 0), 6.0, 34.0, 16, 11)
	castle.strew(["sitting_rug", "chopping_block", "churn", "tether", "washing", "wool", "cooking"], Vector2(104, -2), 4.0, 24.0, 10, 12)
	castle.strew(["tether", "stone_heap_low", "cart", "trough", "timber_pile", "airing"], Vector2(-88, 4), 6.0, 24.0, 9, 13)
	castle.strew(["trough", "tether", "straw_bundle", "tether"], DimdimFort.STABLE + Vector2(0, -4), 2.0, 8.0, 7, 14)
	castle.done()
	# in the war there are twice as many here: shelters, and all that was carried up
	refuge = _yard("Refuge")
	for t: Array in SHELTERS:
		refuge.put("black_tent", t[0], deg_to_rad(t[1]), 1.0)
	refuge.strew(["black_tent", "baggage", "cooking", "black_tent", "quilts", "airing", "bundle", "hung_skins", "black_tent", "sitting_rug", "baggage", "cradle"], Vector2(46, 10), 10.0, 32.0, 24, 21)
	refuge.strew(["black_tent", "cooking", "baggage", "stone_heap_low", "stacked_arms", "bundle", "hung_skins", "timber_pile"], Vector2(122, 8), 5.0, 26.0, 18, 22)
	refuge.strew(["black_tent", "tether", "baggage", "cooking", "bundle"], Vector2(-90, 6), 6.0, 24.0, 9, 23)
	refuge.done()


func _village() -> void:
	var built: Array = []
	for i in DimdimCountry.HOUSES.size():
		built.append(place.country.village.get_node("VillageHouse%d" % i))
	var fronts := _fronts(DimdimCountry.HUTS, place.country.doors, DimdimCountry.HOUSES, built, V, 200)
	var spring := V + Vector2(4, -1)
	var square := V + Vector2(2, 6)
	_paths(fronts, [[spring, square, 2.2], [square, V + Vector2(-46, 22), 1.8], [square, V + Vector2(40, 30), 2.6], [spring, V + Vector2(-12, -8), 1.8], [spring, V + Vector2(36, -26), 2.0], [square, V + Vector2(-30, -2), 1.4], [V + Vector2(-12, -8), V + Vector2(-20, -8), 1.3]])
	wear.spot(spring, 4.0, 3, 1.0)
	wear.line(spring, spring + Vector2(9.0, 3.0), 1.5, 3, 0.8)          # the overflow
	for s: Array in [[V + Vector2(44, -30), 9.0, 1, 1.0], [V + Vector2(-52, 24), 12.0, 2, 1.0], [V + Vector2(-10, -10), 3.5, 1, 1.0]]:
		wear.spot(s[0], s[1], s[2], s[3])
	village = _yard("VillageYards")
	for f: Array in fronts:
		village.house(f[0], f[1], f[2], f[3], f[4], 0.85)
	village.strew(["cart", "log_seat", "timber_pile", "trough", "tether", "airing", "plough", "stone_heap_low", "wool", "washing", "chopping_block", "log_seat"], V + Vector2(2, 4), 7.0, 24.0, 15, 31)
	village.strew(["forks", "basket", "grain_sack", "straw_bundle", "cart", "basket", "grain_sack"], V + Vector2(-52, 24), 7.8, 13.0, 9, 32)
	village.done()


func _camp() -> void:
	var tent := DimdimCountry.PAVILION
	wear.keep(tent, 6.0)
	wear.keep(DimdimCountry.PIT, 8.0)
	for row in 4:
		for i in 8:
			wear.keep(C + Vector2(-34 + i * 8.6 + (row % 2) * 2.4, 26 + row * 9.5), 2.4)
	for w: Array in [[C + Vector2(-50, 0), tent + Vector2(-8, 4), 3.0], [tent + Vector2(-8, 4), C + Vector2(46, 14), 2.6], [C + Vector2(0, 4), C + Vector2(0, 62), 2.2], [C + Vector2(-34, 21), C + Vector2(34, 21), 2.0], [C + Vector2(-34, 40), C + Vector2(34, 40), 1.6], [C + Vector2(-34, -28), C + Vector2(32, -28), 1.8], [C + Vector2(0, 0), C + Vector2(-4, -30), 1.8]]:
		wear.way(w[0], w[1], w[2], 0.9)
	camp = _yard("CampGear")
	for q: Array in [["sitting_rug", -8.0, 3.0], ["drums", -7.5, -3.5], ["stacked_arms", -5.0, 8.5], ["stacked_arms", 1.0, 8.5]]:
		camp.put(q[0], tent + Vector2(q[1], q[2]), 0.6)
	camp.strew(["cooking", "stacked_arms", "baggage", "log_seat", "hung_skins", "sitting_rug", "tether", "cart", "powder_keg", "cooking", "big_jar", "baggage", "grain_sack", "hay"], C + Vector2(2, 6), 3.0, 26.0, 56, 41)
	camp.strew(["cooking", "baggage", "stacked_arms", "tether", "airing", "grain_sack"], C + Vector2(0, 42), 4.0, 38.0, 34, 42)
	camp.strew(["tether", "hay", "trough", "tether", "cart"], C + Vector2(34, -14), 3.0, 16.0, 16, 43)
	camp.strew(["timber_pile", "firewood", "stone_heap_low", "baggage"], DimdimCountry.PIT, 9.0, 17.0, 8, 44)
	camp.done()
