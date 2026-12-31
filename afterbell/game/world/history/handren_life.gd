class_name HandrenLife
extends Node3D
## What makes the village and the street lived in, and what fighters leave
## about them: the ways trodden between doors and spring, the yards (EraYard).

const V := HandrenLand.VILLAGE
const T := HandrenLand.TOWN

var place: HandrenPlace
var wear := EraWear.new(Rect2(-480, -220, 700, 700))
var homes: EraYard
var camp: EraYard


func _init(p: HandrenPlace) -> void:
	place = p
	name = "Life"


func build() -> void:
	for p: Vector3 in place.kept:
		wear.keep(Vector2(p.x, p.z), 0.9)
	for s: String in place.spots:
		wear.keep(Vector2(place.spots[s].x, place.spots[s].z), 2.0)
	_village()
	_front()
	await LoadPacer.breathe()
	_camp()
	wear.give(place.land)


func put(state: Dictionary) -> void:
	DimdimCountry._show(camp, state.get("army", false))


func _yard(called: String) -> EraYard:
	var y := EraYard.new(place.land, wear, called)
	add_child(y)
	return y


func _village() -> void:
	homes = _yard("Yards")
	var middle := V + Vector2(3, -3)
	for f: Array in place.homes.fronts:
		wear.building(f[0], f[1], f[2])
		if f[5] == "village":
			wear.way(f[3], middle, 1.1, 0.75)
		else:
			wear.way(f[3], Vector2(T.x, f[3].y), 1.0, 0.6)
	wear.building(V + HandrenHomes.HOME, Vector2(8, 7), PI)
	wear.building(T + HandrenHomes.TEA + Vector2(0.6, 0), Vector2(9.4, 11.5), 0.0)
	wear.way(middle, V + Vector2(-7, -5.6), 1.2, 0.9)
	wear.way(middle, V + Vector2(31, 3.6), 1.4, 0.9)
	wear.spot(middle, 8.0, 0, 0.7)
	wear.way(T + Vector2(0, 38), T + Vector2(0, -44), 3.0, 0.9)
	wear.spot(V + Vector2(20, -2), 4.0, 2, 0.9)
	for f: Array in place.homes.fronts:
		homes.house(f[0], f[1], f[2], f[3], f[4], 0.75 if f[5] == "village" else 0.4)
	homes.strew(["washing", "sitting_rug", "tether", "timber_pile", "wool", "churn", "stone_heap_low", "hay"], V, 13.0, 32.0, 15, 66)
	homes.strew(["grain_sack", "basket", "timber_pile", "cart", "straw_bundle", "stone_heap_low"], T, 6.0, 40.0, 14, 67)
	homes.done()


func _front() -> void:
	wear.way(Vector2(-34, 173), Vector2(92, 173.5), 1.3, 0.8)
	wear.way(Vector2(27, 172), Vector2(27, 190), 1.0, 0.6)
	wear.spot(HandrenLand.CAVE + Vector2(0, -4), 6.0, 1, 0.8)
	var front := _yard("Front")
	front.phone_reach = 34.0
	front.strew(["stone_heap_low", "basket", "bundle", "stone_heap_low", "saddle_bag"], Vector2(28, 178), 4.0, 30.0, 9, 68)
	front.strew(["timber_pile", "saddle_bag", "stone_heap_low", "bundle"], HandrenLand.CAVE + Vector2(0, -7), 3.0, 9.0, 6, 69)
	front.done()


func _camp() -> void:
	camp = _yard("CampGear")
	camp.strew(["log_seat", "baggage", "grain_sack", "cooking", "timber_pile", "airing", "washing"], HandrenLand.CAMP, 6.0, 48.0, 26, 70)
	camp.strew(["log_seat", "grain_sack", "stone_heap_low"], HandrenLand.OUTPOST, 3.0, 10.0, 5, 71)
	camp.done()
