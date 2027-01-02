class_name ZinarLand
extends EraValley
## The Tigris under Diyarbekir, and a village in the hills above it, for the
## chapter "The Sheikh Said Uprising" (docs/HISTORY.md).
##
## From what is written: the city stands on the edge of a plain of black
## basalt, seventy metres and more over the river; gardens go down from the
## Mardin gate to the water in terraces, with mills at the top, mulberries in
## the middle and poplars at the bottom; a bridge of ten arches stands to the
## south. Piran, where it began, lies a day's ride to the north. Zinar, the
## village here, is made up, and is brought within minutes of the city.
## x runs east, z runs south, down to the river.

const VILLAGE := Vector2(250, -112)
const SCHOOL := Vector2(278, -84)
const MEDRESE := Vector2(214, -134)
const GAP := Vector2(232, -196)
const HIGH := Vector2(216, -430)
const CUT := Vector2(74, -12)
## The city: the middle of it, and half its width and depth.
const CITY := Vector2(-330, -13)
const HALF := Vector2(140, 83)
const CITY_Y := 78.0
const SOUTH_GATE := Vector2(-330, 70)
const NORTH_GATE := Vector2(-330, -96)
const GARDENS := Vector2(-318, 168)
const BRIDGE := Vector2(-222, 257)
const BRIDGE_HALF := 41.0


func lay() -> void:
	seed_of = 1925
	valley = PackedVector3Array([Vector3(-1400, 46, 330), Vector3(-900, 44, 312), Vector3(-512, 42.4, 284), Vector3(-320, 41.6, 262), Vector3(-120, 41, 254), Vector3(100, 40.4, 266), Vector3(300, 39.6, 242), Vector3(512, 39, 230), Vector3(900, 37, 262), Vector3(1400, 35, 250)])
	river = Vector2(27, 2.4)
	stream = 2.6
	sway = 8.0
	ribs = 3.0
	# from the water: three terraces of gardens, the plain, the hills, the snow
	sides = [
		[Vector2(0, 0), Vector2(30, 1.0), Vector2(60, 3.6), Vector2(88, 8.5), Vector2(122, 18), Vector2(156, 31), Vector2(178, 35), Vector2(250, 37), Vector2(322, 40), Vector2(372, 54), Vector2(430, 80), Vector2(500, 126), Vector2(560, 168), Vector2(620, 206), Vector2(664, 222), Vector2(700, 232), Vector2(900, 330)],
		[Vector2(0, 0), Vector2(30, 1.0), Vector2(62, 3.4), Vector2(140, 9), Vector2(260, 27), Vector2(420, 66), Vector2(800, 190)]]
	gullies = [
		[PackedVector2Array([Vector2(330, -470), Vector2(346, -330), Vector2(330, -200), Vector2(348, -60), Vector2(338, 90), Vector2(356, 206)]), 9.0, 20.0],
		[PackedVector2Array([Vector2(60, -420), Vector2(110, -280), Vector2(96, -150), Vector2(74, -20), Vector2(60, 110), Vector2(74, 236)]), 11.0, 24.0],
		[PackedVector2Array([Vector2(200, -500), Vector2(192, -380), Vector2(212, -270), Vector2(218, -200)]), 7.0, 17.0]]
	levels = [
		[VILLAGE, 90.0, 34.0, 70.0, -0.12], [SCHOOL, 86.4, 12.0, 26.0, -0.05], [MEDRESE, 94.0, 13.0, 28.0, -0.06],
		[CUT, 72.0, 9.0, 21.0, 0.0],                # where the road goes down through the ravine
		[HIGH, 262.0, 15.0, 40.0, -0.05], [GARDENS, 55.0, 12.0, 34.0, -0.10], [Vector2(-222, 218), 44.6, 5.0, 16.0, 0.0], [Vector2(-222, 297), 44.4, 5.0, 16.0, 0.0]]
	trodden = [[CITY, 88.0, 100.0], [CITY + Vector2(-68, 0), 86.0, 98.0], [CITY + Vector2(68, 0), 86.0, 98.0], [VILLAGE, 14.0, 40.0], [SCHOOL, 9.0, 17.0], [MEDRESE, 8.0, 17.0], [HIGH, 6.0, 18.0], [Vector2(-330, 82), 5.0, 16.0], [Vector2(-330, -112), 6.0, 20.0], [GARDENS, 4.0, 14.0]]
	clear = [[VILLAGE, 56.0], [SCHOOL, 22.0], [MEDRESE, 24.0], [HIGH, 26.0], [CITY, 184.0], [Vector2(-330, 130), 84.0], [GARDENS, 70.0], [CUT, 20.0], [GAP, 14.0], [Vector2(-222, 257), 60.0]]
	ways_of = {
		"road": [[Vector2(262, -92), Vector2(226, -66), Vector2(168, -42), Vector2(112, -18), Vector2(74, -14), Vector2(30, -24), Vector2(-40, -60), Vector2(-118, -106), Vector2(-204, -126), Vector2(-292, -124), Vector2(-330, -112)], 2.3, 8.0, 3],
		"gardens": [[Vector2(-330, 80), Vector2(-322, 104), Vector2(-346, 128), Vector2(-322, 156), Vector2(-292, 178), Vector2(-256, 200), Vector2(-222, 214)], 1.8, 6.0, 2],
		"far": [[Vector2(-222, 300), Vector2(-212, 332), Vector2(-176, 384), Vector2(-120, 440), Vector2(-66, 512)], 1.8, 6.0, 3],
		"snow": [[Vector2(240, -146), Vector2(228, -176), Vector2(232, -200), Vector2(262, -228), Vector2(226, -262), Vector2(262, -304), Vector2(218, -344), Vector2(246, -384), Vector2(222, -418)], 1.4, 5.0, 2],
		"school": [[Vector2(254, -98), Vector2(266, -90), Vector2(276, -78)], 1.3, 4.0, 1],
		"medrese": [[Vector2(238, -118), Vector2(226, -124), Vector2(216, -128)], 1.3, 4.0, 1]}
	ridges = [[300.0, -1900.0, 980.0, 2700.0, 900.0], [-1700.0, -2100.0, 620.0, 2300.0, 800.0], [2300.0, -900.0, 760.0, 2300.0, 900.0], [-1200.0, 2100.0, 520.0, 2600.0, 700.0], [1900.0, 1700.0, 420.0, 2200.0, 700.0]]


## The ground the city stands on is even to its walls and falls from them.
func own(x: float, z: float, y: float) -> float:
	var south := z - CITY.y
	# the plain goes on behind the city, before the hills begin
	var out := Vector2(maxf(absf(x - CITY.x) - HALF.x, 0.0), maxf(south - HALF.y, 0.0) if south > 0.0 else maxf(-south - HALF.y, 0.0) * 0.34).length()
	return lerpf(CITY_Y, y, smoothstep(7.0, 40.0, out))


static func in_city(p: Vector2, margin := 0.0) -> bool:
	return absf(p.x - CITY.x) < HALF.x - margin and absf(p.y - CITY.y) < HALF.y - margin
