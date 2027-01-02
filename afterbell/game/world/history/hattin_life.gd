class_name HattinLife
extends Node3D
## The village behind the hill, and what feet, hooves, kitchens and fire have
## done to the plateau: the ways (EraWear), the yards (EraYard), the burnt
## ground below the horns.
##
## A village at the spring of Hattin is named by every writer of the day. How
## its houses stood is made up: black field stone, flat roofs, threshing
## floors, as the region built until a century ago.

const W := HattinLand.WELL
## [east, south of the spring, wide, deep, high, turn]
const HOUSES := [[-22, 9, 7.6, 6.4, 3.0, 62], [-30, 22, 8.4, 6.0, 5.4, 78], [-21, 32, 7.0, 6.2, 3.0, 110], [-10, 40, 8.2, 6.4, 3.1, 160], [3, 43, 7.2, 6.0, 5.2, 182], [15, 38, 7.8, 6.6, 3.0, 205],
	[25, 28, 7.0, 6.0, 3.1, 238], [30, 15, 8.6, 6.4, 5.5, 262], [24, 2, 7.0, 6.0, 3.0, 285], [-38, 8, 6.8, 5.8, 3.0, 70], [-36, 38, 7.4, 6.0, 3.0, 120], [20, 50, 7.2, 6.2, 3.0, 200], [40, 34, 7.6, 6.2, 3.1, 240], [41, -2, 7.0, 5.8, 3.0, 280]]
## Ground that has burnt: where the brush fire went up the west side.
const BURNT := Rect2(66, -112, 88, 138)

var land: HattinLand
var wear: EraWear
var village: Node3D
var yards: EraYard
var cooking: EraYard
var fronts: Array = []


func _init(l: HattinLand, w: EraWear) -> void:
	land = l
	wear = w
	name = "Life"


func build(spots: Dictionary, kept: Array) -> void:
	for p: Vector3 in kept:
		wear.keep(Vector2(p.x, p.z), 0.9)
	for s: String in spots:
		wear.keep(Vector2(spots[s].x, spots[s].z), 2.0)
	_village()
	await LoadPacer.breathe()
	_camp()
	_plateau()
	wear.give(land)


func at(p: Vector2, up := 0.0) -> Vector3:
	return Vector3(p.x, land.height(p.x, p.y) + up, p.y)


func put(state: Dictionary) -> void:
	DimdimCountry._show(cooking, state.get("muster", false))


func _village() -> void:
	village = Node3D.new()
	village.name = "Village"
	add_child(village)
	var m := EraMason.new(village, "Houses")
	m.seen = Settings.phone_value(260.0, 760.0)
	yards = EraYard.new(land, wear, "Yards")
	add_child(yards)
	for i in HOUSES.size():
		var h: Array = HOUSES[i]
		var p := W + Vector2(h[0], h[1])
		var yaw := deg_to_rad(h[5])
		var door := EraHut.build(m, at(p), Vector3(h[2], h[4], h[3]), yaw, "stone", 870 + i)
		wear.building(p, Vector2(h[2], h[3]), yaw)
		wear.way(Vector2(door.x, door.z), W + Vector2(0, 14), 1.1, 0.8)
		yards.house(p, Vector2(h[2], h[3]), yaw, Vector2(door.x, door.z), 870 + i, 0.6)
	m.done()
	wear.spot(W + Vector2(0, 14), 8.0, 0, 0.7)
	wear.spot(W + Vector2(0, 3), 5.0, 3, 0.9)
	yards.strew(["washing", "sitting_rug", "tether", "hay", "grinding", "straw_bundle", "log_seat", "basket"], W + Vector2(0, 20), 9.0, 30.0, 14, 41)
	yards.done()


## The muster has stood for weeks: what sixty tents throw before their doors.
func _camp() -> void:
	var c := HattinLand.CAMP
	for w: Array in [[c + Vector2(-60, 4), c + Vector2(60, 8), 2.2], [c + Vector2(0, -50), c + Vector2(4, 60), 1.8], [c, c + Vector2(40, -30), 1.5], [c, c + Vector2(28, 6), 1.5], [c, c + Vector2(-46, 26), 1.4], [c, c + Vector2(50, 34), 1.4]]:
		wear.way(w[0], w[1], w[2], 0.85)
	for s: Array in [[c, 9.0], [c + Vector2(0, -27), 7.0], [c + Vector2(34, 8), 9.0], [c + Vector2(40, -30), 6.0], [c + Vector2(-46, 26), 6.0]]:
		wear.spot(s[0], s[1], 0, 0.7)
	wear.spot(c + Vector2(-12, -13), 6.0, 2, 0.9)
	wear.spot(c + Vector2(10, -4), 4.0, 2, 0.9)
	cooking = EraYard.new(land, wear, "Camp")
	cooking.phone_reach = 44.0
	add_child(cooking)
	for ring: Array in [[Vector2(-46, 26), 5], [Vector2(40, -30), 7], [Vector2(50, 34), 5], [Vector2(-8, 58), 5]]:
		cooking.strew(["cooking", "baggage", "stacked_arms", "sitting_rug", "firewood", "copper_pot", "bundle"], c + (ring[0] as Vector2), 2.0, 6.5, ring[1], 50 + int(ring[1]) + int((ring[0] as Vector2).x))
	cooking.strew(["baggage", "hay", "tether", "bundle", "log_seat", "arrow_sheaves"], c, 20.0, 50.0, 16, 77)
	cooking.done()


func _plateau() -> void:
	for w: Array in [[HattinLand.NIGHT, HattinLand.WATER, 1.6], [HattinLand.NIGHT + Vector2(-26, 2), HattinLand.NIGHT + Vector2(26, 2), 1.5]]:
		wear.way(w[0], w[1], w[2], 0.85)
	for s: Array in [[HattinLand.WATER, 9.0], [HattinLand.LINE, 16.0], [HattinLand.HOLLOW, 14.0], [HattinLand.SPRING, 7.0]]:
		wear.spot(s[0], s[1], 0, 0.6)
	wear.spot(HattinLand.SPRING + Vector2(0, 1.6), 4.0, 3, 0.9)
	# ash where the brush stood: patches that have run into one another
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	for i in 46:
		var p := BURNT.position + Vector2(rng.randf() * BURNT.size.x, rng.randf() * BURNT.size.y)
		for k in 6:
			var r := rng.randf_range(2.2, 5.4)
			if not land.near_way(p, r * 0.5):
				wear.spot(p, r, 1, 1.0)
				wear.spot(p, r * 0.7, 3, 0.7)
			p += Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(2.5, 6.0)
