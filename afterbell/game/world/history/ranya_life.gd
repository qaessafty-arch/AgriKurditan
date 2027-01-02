class_name RanyaLife
extends Node3D
## Where people walk in Ranya and in the city, and what lies about their doors
## (EraWear, EraYard).

var place: RanyaPlace
var wear := EraWear.new(Rect2(-480, -470, 960, 960))
var homes: EraYard


func _init(p: RanyaPlace) -> void:
	place = p
	name = "Life"


func build() -> void:
	for p: Vector3 in place.kept:
		wear.keep(Vector2(p.x, p.z), 0.9)
	for s: String in place.spots:
		wear.keep(Vector2(place.spots[s].x, place.spots[s].z), 2.0)
	homes = EraYard.new(place.land, wear, "Yards")
	homes.phone_reach = 30.0
	add_child(homes)
	for f: Array in place.town.fronts + place.red.fronts:
		wear.building(f[0], f[1], f[2])
	for b: Array in [[RanyaTown.HOME, Vector2(8.4, 7.0), PI], [RanyaTown.SHOP, Vector2(6.0, 6.4), PI], [RanyaTown.TEA, Vector2(11.6, 8.0), PI], [RanyaTown.MOSQUE + Vector2(0, -3), Vector2(17, 11), 0.0], [RanyaTown.STATION + Vector2(0, -4), Vector2(16, 9), 0.0], [RedHouse.R + Vector2(0, 3), Vector2(60, 20), 0.0]]:
		wear.building(b[0], b[1], b[2])
	wear.way(Vector2(-292, 92), Vector2(-112, 92), 4.4, 0.95)
	wear.way(Vector2(262, 62), Vector2(392, 62), 4.4, 0.95)
	wear.way(Vector2(-212, 90), Vector2(-212, 77), 2.4, 0.9)
	wear.way(Vector2(-276, 90), Vector2(-276, 72), 2.4, 0.9)
	wear.way(Vector2(-169.5, 94), Vector2(-168, 117), 1.4, 0.9)
	wear.way(Vector2(330, 60), Vector2(330, 18), 3.0, 0.9)
	wear.spot(RedHouse.R + Vector2(0, 28), 16.0, 0, 0.7)
	wear.spot(RanyaTown.MOSQUE + Vector2(0, 9), 9.0, 0, 0.8)
	for f: Array in place.town.fronts:
		if absf((f[0] as Vector2).y - RanyaLand.STREET_Z) > 20.0:
			wear.way(f[3], (f[3] as Vector2).lerp(Vector2(f[3].x, RanyaLand.STREET_Z), 0.3), 1.0, 0.6)
			homes.house(f[0], f[1], f[2], f[3], f[4], 0.4)
	await LoadPacer.breathe()
	homes.strew(["washing", "timber_pile", "grain_sack", "basket", "stone_heap_low", "firewood"], RanyaTown.HOME, 8.0, 26.0, 9, 91)
	homes.done()
	wear.spot(RanyaLand.HIGH, 24.0, 0, 0.7)
	wear.give(place.land)


func put(_state: Dictionary) -> void:
	pass
