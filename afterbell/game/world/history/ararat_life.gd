class_name AraratLife
extends Node3D
## What makes the pasture and the camp lived in: the ways trodden between tents
## and pool, what stands about before the tents (EraYard).

const P := AraratLand.PASTURE
const C := AraratLand.CAMP

var place: AraratPlace
var wear := EraWear.new(Rect2(-420, -440, 860, 880))
var homes: EraYard


func _init(p: AraratPlace) -> void:
	place = p
	name = "Life"


func build() -> void:
	for p: Vector3 in place.kept:
		wear.keep(Vector2(p.x, p.z), 0.9)
	for s: String in place.spots:
		wear.keep(Vector2(place.spots[s].x, place.spots[s].z), 2.0)
	homes = EraYard.new(place.land, wear, "Yards")
	add_child(homes)
	var middle := P + Vector2(2, 6)
	for f: Array in place.tents.fronts:
		wear.building(f[0], f[1], f[2])
		wear.way(f[3], middle, 1.0, 0.7)
	wear.way(middle, P + Vector2(34, 18), 1.2, 0.8)
	wear.way(middle, AraratLand.POOL + Vector2(-9, 3), 1.1, 0.8)
	wear.spot(middle, 6.0, 0, 0.6)
	wear.spot(P + Vector2(34, 26), 9.0, 1, 0.9)
	wear.spot(AraratLand.POOL, 11.0, 1, 0.5)
	wear.spot(C + Vector2(0, 2), 9.0, 0, 0.6)
	wear.way(C + Vector2(0, 7), AraratLand.CAVE + Vector2(0, 5), 1.1, 0.7)
	wear.spot(AraratLand.SPRING, 6.0, 1, 0.6)
	homes.strew(["bundle", "sitting_rug", "tether", "wool", "churn", "stone_heap_low", "dung_fuel", "basket", "water_skin", "saddle_bag", "quilts"], P, 9.0, 32.0, 16, 30)
	homes.done()
	wear.give(place.land)


func put(state: Dictionary) -> void:
	DimdimCountry._show(homes, state.get("tents", true) and not state.get("arriving", false))
