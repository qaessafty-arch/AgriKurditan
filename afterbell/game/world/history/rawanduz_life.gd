class_name RawanduzLife
extends Node3D
## What makes Rawanduz lived in: the ways trodden between its doors, the yards
## along its streets, the gear of the camp and of the fort.

const C := RawanduzLand.CAMP

var place: RawanduzPlace
var wear := EraWear.new(Rect2(-420, -400, 620, 860))
var town: EraYard
var camp: EraYard
var empty: EraYard                 ## left behind when the town has been taken


func _init(p: RawanduzPlace) -> void:
	place = p
	name = "Life"


func build() -> void:
	_keep_clear()
	_town()
	await LoadPacer.breathe()
	_camp()
	wear.give(place.land)


func put(state: Dictionary) -> void:
	DimdimCountry._show(camp, state.get("army", false))
	DimdimCountry._show(empty, state.get("taken", false))


## Nothing may stand where the story or anybody in it does.
func _keep_clear() -> void:
	place.spots = place.town.spots.merged(place.country.spots)
	for s: String in place.spots:
		wear.keep(Vector2(place.spots[s].x, place.spots[s].z), 2.0)
	for p: Vector3 in HistoryBook.chapter("rawanduz").standing_places(place):
		wear.keep(Vector2(p.x, p.z), 0.9)


func _yard(called: String) -> EraYard:
	var y := EraYard.new(place.land, wear, called)
	add_child(y)
	return y


func _town() -> void:
	for s: Array in RawanduzTown.STREETS:
		for i in s.size() - 1:
			wear.way(s[i], s[i + 1], 2.6, 1.0)
	for f: Array in place.town.fronts:
		wear.building(f[0], f[1], f[2])
		var from: Vector2 = f[3] + Vector2(sin(f[2]), cos(f[2])) * 0.6
		wear.way(from, place.town._street(from)[1], 1.0, 0.7)
	for b: Array in [[RawanduzTown.MOSQUE, Vector2(14, 12)], [RawanduzTown.HOME, Vector2(8, 8)]]:
		wear.building(b[0], b[1], 0.0)
	for s: Array in [[RawanduzTown.FOUNDRY, 11.0, 0, 0.9], [RawanduzTown.FOUNDRY + Vector2(4, -9), 4.0, 1, 1.0], [RawanduzTown.SERAI, 8.0, 2, 1.0], [RawanduzTown.SERAI, 8.0, 1, 0.8], [RawanduzTown.COURT + Vector2(4, 0), 9.0, 0, 0.8]]:
		wear.spot(s[0], s[1], s[2], s[3])
	town = _yard("TownYards")
	town.phone_reach = 32.0      # the next street hides the rest
	for f: Array in place.town.fronts:
		town.house(f[0], f[1], f[2], f[3], f[4], 0.55)
	town.strew(["tether", "trough", "baggage", "straw_bundle", "saddle_bag"], RawanduzTown.SERAI, 2.0, 8.0, 8, 51)
	town.strew(["washing", "sitting_rug", "cart", "tether", "timber_pile", "wool", "churn", "stone_heap_low"], Vector2(46, 84), 4.0, 30.0, 14, 52)
	town.strew(["timber_pile", "stone_heap_low", "washing", "chopping_block", "cart", "airing"], Vector2(26, -86), 4.0, 26.0, 11, 53)
	town.done()
	empty = _yard("LeftBehind")
	empty.strew(["bundle", "basket", "stone_heap_low", "quilts", "saddle_bag", "basket"], Vector2(4, 4), 2.0, 26.0, 16, 54)
	empty.done()


func _camp() -> void:
	wear.keep(RawanduzCountry.PAVILION, 6.0)
	for row in 5:
		for i in 8:
			wear.keep(C + Vector2(-36 - row * 1.5 + i * 9.0, -40 + row * 18.0), 3.0)
	for row in 4:
		wear.way(C + Vector2(-42, -31 + row * 18.0), C + Vector2(34, -31 + row * 18.0), 2.4, 0.9)
	wear.way(C + Vector2(20, -40), C + Vector2(20, 36), 2.4, 0.8)
	wear.way(C + Vector2(34, 5), RawanduzLand.BATTERY + Vector2(-9, 0), 2.6, 0.9)
	wear.spot(RawanduzLand.BATTERY, 10.0, 1, 0.8)
	camp = _yard("CampGear")
	camp.strew(["stacked_arms", "cooking", "stacked_arms", "log_seat", "baggage", "drums", "stacked_arms", "grain_sack", "cooking", "powder_keg"], C + Vector2(6, 6), 5.0, 30.0, 44, 61)
	camp.strew(["stacked_arms", "tether", "hay", "cart", "trough", "airing"], C + Vector2(-10, -12), 6.0, 40.0, 26, 62)
	camp.strew(["timber_pile", "stone_heap_low", "baggage", "log_seat"], RawanduzLand.BATTERY + Vector2(-9, 0), 3.0, 11.0, 7, 63)
	camp.done()
