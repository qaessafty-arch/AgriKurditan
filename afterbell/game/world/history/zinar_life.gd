class_name ZinarLife
extends Node3D
## What makes the village and the city lived in: the ways trodden between
## doors and spring, the yards (EraYard), what stands along the street.

const V := ZinarLand.VILLAGE

var place: ZinarPlace
var wear := EraWear.new(Rect2(-480, -480, 860, 760))
var homes: EraYard
var town: EraYard


func _init(p: ZinarPlace) -> void:
	place = p
	name = "Life"


func build() -> void:
	for p: Vector3 in place.kept:
		wear.keep(Vector2(p.x, p.z), 0.9)
	for s: String in place.spots:
		wear.keep(Vector2(place.spots[s].x, place.spots[s].z), 2.0)
	_village()
	await LoadPacer.breathe()
	_city()
	wear.give(place.land)


func put(state: Dictionary) -> void:
	DimdimCountry._show(homes, not state.get("burnt", false))


func _yard(called: String) -> EraYard:
	var y := EraYard.new(place.land, wear, called)
	add_child(y)
	return y


func _village() -> void:
	homes = _yard("Yards")
	var middle := V + Vector2(6, 12)
	for f: Array in place.homes.fronts:
		wear.building(f[0], f[1], f[2])
		wear.way(f[3], middle if (f[0] as Vector2).y > V.y - 14.0 else V + Vector2(-2, -26), 1.1, 0.75)
	wear.building(V + ZinarHomes.HOME, Vector2(8, 7), 0.0)
	wear.building(ZinarLand.SCHOOL, Vector2(10, 8), 0.0)
	wear.building(ZinarLand.MEDRESE + Vector2(-5.6, -4.0), Vector2(8, 7), 0.0)
	wear.building(ZinarLand.MEDRESE + Vector2(3.0, -4.0), Vector2(8, 6), 0.0)
	wear.way(middle, V + Vector2(-15, 17), 1.2, 0.9)
	wear.way(middle, V + Vector2(-2, -26), 1.3, 0.85)
	wear.way(middle, ZinarLand.SCHOOL + Vector2(0, 6), 1.4, 0.9)
	wear.way(V + Vector2(-20, -8), ZinarLand.MEDRESE + Vector2(0.5, 9), 1.3, 0.85)
	wear.spot(middle, 7.0, 0, 0.7)
	wear.spot(ZinarLand.SCHOOL + Vector2(0, 7), 5.0, 0, 0.7)
	wear.spot(ZinarLand.MEDRESE + Vector2(-1, 3), 5.0, 0, 0.6)
	for f: Array in place.homes.fronts:
		homes.house(f[0], f[1], f[2], f[3], f[4], 0.75)
	homes.strew(["washing", "sitting_rug", "tether", "timber_pile", "wool", "churn", "stone_heap_low", "hay", "grinding"], V, 13.0, 40.0, 15, 41)
	homes.strew(["firewood", "chopping_block", "stone_heap_low"], ZinarLand.SCHOOL + Vector2(0, 3), 7.0, 12.0, 5, 42)
	homes.done()


func _city() -> void:
	town = _yard("Town")
	for f: Array in place.city.fronts:
		wear.building(f[0], f[1], f[2])
	wear.way(ZinarLand.SOUTH_GATE + Vector2(0, 20), ZinarLand.NORTH_GATE - Vector2(0, 20), 3.6, 0.95)
	wear.way(Vector2(-330, 8), Vector2(-312, 8), 1.6, 0.95)
	wear.spot(ZinarCity.COURT + Vector2(0, 2), 9.0, 0, 0.95)
	wear.spot(ZinarLand.GARDENS, 9.0, 0, 0.6)
	town.phone_reach = 44.0
	town.strew(["basket", "grain_sack", "log_seat", "basket_of_apples", "big_jar", "firewood"], Vector2(-330, 20), 4.0, 30.0, 12, 43)
	town.done()
