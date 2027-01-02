class_name BarzanLife
extends Node3D
## What makes the village and its fields lived in: the ways trodden between
## doors and spring, the yards (EraYard), sheaves on the fields after harvest,
## what stands about the lodge.

const V := BarzanLand.VILLAGE
const L := BarzanLand.LODGE

var place: BarzanPlace
var wear := EraWear.new(Rect2(-420, -500, 860, 800))
var homes: EraYard
var ripe: EraYard


func _init(p: BarzanPlace) -> void:
	place = p
	name = "Life"


func build() -> void:
	for p: Vector3 in place.kept:
		wear.keep(Vector2(p.x, p.z), 0.9)
	for s: String in place.spots:
		wear.keep(Vector2(place.spots[s].x, place.spots[s].z), 2.0)
	_village()
	await LoadPacer.breathe()
	_fields()
	wear.give(place.land)


func put(state: Dictionary) -> void:
	DimdimCountry._show(homes, not state.get("burnt", false))
	DimdimCountry._show(ripe, state.get("ripe", false))


func _yard(called: String) -> EraYard:
	var y := EraYard.new(place.land, wear, called)
	add_child(y)
	return y


func _village() -> void:
	homes = _yard("Yards")
	var middle := V + Vector2(4, 13)
	for f: Array in place.homes.fronts:
		wear.building(f[0], f[1], f[2])
		wear.way(f[3], middle if (f[0] as Vector2).y > V.y - 14.0 else V + Vector2(2, -26), 1.1, 0.75)
	wear.building(V + BarzanHomes.HOME, Vector2(8, 7), 0.0)
	wear.building(L + Vector2(-3, -6.5), Vector2(12, 8), 0.0)
	wear.building(L + Vector2(8.6, -5), Vector2(6.4, 6.4), 0.0)
	wear.building(BarzanLand.MILL, Vector2(6, 5), 0.5)
	wear.way(middle, V + Vector2(-17, 14), 1.2, 0.9)
	wear.way(middle, V + Vector2(2, -26), 1.3, 0.85)
	wear.way(middle, L + Vector2(-0.5, 10.5), 1.4, 0.9)
	wear.way(L + Vector2(-0.5, 10.5), L + Vector2(-1, 0), 1.6, 0.9)
	wear.spot(middle, 7.0, 0, 0.7)
	wear.spot(L + Vector2(0, 2), 8.0, 0, 0.6)
	wear.spot(V + Vector2(29, 4), 4.0, 2, 0.9)
	for f: Array in place.homes.fronts:
		homes.house(f[0], f[1], f[2], f[3], f[4], 0.75)
	homes.strew(["washing", "sitting_rug", "tether", "timber_pile", "wool", "churn", "stone_heap_low", "hay", "grinding"], V, 13.0, 40.0, 17, 31)
	homes.strew(["firewood", "log_seat", "tether", "basket"], L + Vector2(0, 2), 5.0, 12.0, 6, 32)
	homes.done()


func _fields() -> void:
	ripe = _yard("Ripe")
	ripe.phone_reach = 44.0
	ripe.strew(["basket_of_apples", "basket", "basket_of_apples", "straw_bundle", "cart"], BarzanLand.ORCHARD, 6.0, 40.0, 12, 34)
	ripe.done()
	for w: Array in [[Vector2(28, 24), Vector2(28, 110)], [Vector2(262, 95), Vector2(340, 96)], [Vector2(-10, -388), Vector2(46, -388)]]:
		wear.way(w[0], w[1], 1.2, 0.6)
	wear.spot(BarzanLand.CAVE + Vector2(0, 4), 6.0, 1, 0.8)
