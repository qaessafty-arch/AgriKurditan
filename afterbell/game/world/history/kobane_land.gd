class_name KobaneLand
extends EraValley
## Kobanê on its plain, for the chapter "Kobanê" (docs/HISTORY.md): a railway
## with a fence along it in the north, which is the border, the town south of
## it, and a hill at the town's southern edge.
##
## That is how the place lies. The plan of its streets is ours, and the hill
## stands nearer and steeper than the true one.
## x runs east, z runs south.

const RAIL_Z := -262.0                      ## the railway: the border
const GATE := Vector2(20, -262)
const MAIN_X := 20.0                        ## the street from the gate to the hill
const BREAD_Z := -150.0                     ## the street of the old bakery
const EAST_Z := -50.0                       ## the street that is fought over
const HILL := Vector2(44, 292)
const TOWN := Vector2(12, -96)


func lay() -> void:
	seed_of = 2014
	# a plain: the line everything rises from lies far off in the south
	valley = PackedVector3Array([Vector3(-4000, 38, 2600), Vector3(4000, 38, 2600)])
	sway = 0.0
	ribs = 0.0
	beyond = 14.0
	sides = [[Vector2(0, 0), Vector2(1200, 5), Vector2(2200, 12), Vector2(2700, 16), Vector2(3200, 24), Vector2(4200, 46), Vector2(7000, 90)], [Vector2(0, 0), Vector2(3000, 20)]]
	levels = [[TOWN, 52.0, 196.0, 262.0, -0.004], [Vector2(20, -262), 52.7, 30.0, 76.0, 0.0], [Vector2(-170, -262), 52.7, 30.0, 76.0, 0.0], [Vector2(210, -262), 52.7, 30.0, 76.0, 0.0], [HILL, 96.0, 26.0, 52.0, 0.0]]
	trodden = [[TOWN, 130.0, 190.0], [HILL, 16.0, 40.0], [GATE, 24.0, 46.0]]
	clear = [[TOWN, 205.0], [HILL, 24.0], [GATE, 60.0]]
	ways_of = {
		"main": [[Vector2(20, -256), Vector2(20, -200), Vector2(20, -100), Vector2(20, 0), Vector2(20, 84), Vector2(8, 124), Vector2(-14, 168)], 3.4, 9.0, 1],
		"east": [[Vector2(20, -50), Vector2(100, -50), Vector2(200, -52), Vector2(320, -40), Vector2(500, -60)], 3.0, 8.0, 1],
		"west": [[Vector2(20, -150), Vector2(-90, -150), Vector2(-190, -148), Vector2(-320, -160), Vector2(-500, -140)], 3.0, 8.0, 1],
		"hill": [[Vector2(-14, 168), Vector2(-34, 204), Vector2(-20, 236), Vector2(18, 250), Vector2(58, 246), Vector2(84, 266), Vector2(70, 284), Vector2(50, 290)], 2.2, 8.0, 1]}
	ridges = [[300.0, 3000.0, 150.0, 2600.0, 700.0], [-2200.0, -1700.0, 190.0, 2400.0, 800.0]]


## The hill: long from east to west, its north side toward the town.
func own(x: float, z: float, y: float) -> float:
	var q := Vector2((x - HILL.x) / 1.7, z - HILL.y)
	var f := _fine.get_noise_2d(x * 1.4, z * 1.4)
	return y + 45.0 * pow(smoothstep(142.0 + 16.0 * f, 6.0, q.length()), 0.9) + 1.6 * f * smoothstep(190.0, 120.0, q.length())


func in_town(p: Vector2, margin := 0.0) -> bool:
	return p.x > -128.0 - margin and p.x < 156.0 + margin and p.y > -236.0 - margin and p.y < 72.0 + margin
