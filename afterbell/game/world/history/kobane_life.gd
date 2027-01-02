class_name KobaneLife
extends Node3D
## Where people walk in Kobanê and what lies about its doors (EraWear, EraYard).

var place: KobanePlace
var wear := EraWear.new(Rect2(-480, -480, 960, 960))
var homes: EraYard


func _init(p: KobanePlace) -> void:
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
	for f: Array in place.town.fronts:
		wear.building(f[0], f[1], f[2])
	for b: Array in [[KobaneTown.BAKERY, Vector2(11, 9), PI], [KobaneTown.HOME, Vector2(9, 7.4), PI], [KobaneTown.BIG, Vector2(22, 9), 0.0], [KobaneTown.SCHOOL, Vector2(22, 9.6), PI]]:
		wear.building(b[0], b[1], b[2])
	wear.way(Vector2(-118, KobaneLand.BREAD_Z), Vector2(150, KobaneLand.BREAD_Z), 4.6, 0.95)
	wear.way(Vector2(-118, KobaneLand.EAST_Z), Vector2(150, KobaneLand.EAST_Z), 4.6, 0.95)
	wear.way(Vector2(KobaneLand.MAIN_X, -256), Vector2(KobaneLand.MAIN_X, 84), 4.8, 0.95)
	for x: float in [-40.0, 81.0]:
		wear.way(Vector2(x, -234), Vector2(x, 48), 3.6, 0.9)
	for f: Array in place.town.fronts:
		# only in the west, where houses stand to the end
		if not f[5] and int(f[4]) % 3 == 1:
			homes.house(f[0], f[1], f[2], f[3], f[4], 0.35)
	await LoadPacer.breathe()
	homes.strew(["washing", "timber_pile", "grain_sack", "basket", "stone_heap_low", "firewood"], KobaneTown.HOME, 8.0, 18.0, 7, 91)
	homes.done()
	wear.spot(KobaneLand.GATE + Vector2(0, 10), 26.0, 0, 0.7)
	wear.give(place.land)
