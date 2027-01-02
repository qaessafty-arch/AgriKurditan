class_name RanyaLand
extends EraValley
## Ranya at the foot of its mountain, the plain before it, a corner of
## Sulaymaniyah and the road over the mountains to the border, for the chapter
## "The March Uprising" (docs/HISTORY.md).
##
## In truth Ranya and Sulaymaniyah lie some hours apart by road, and the way
## to the border is days on foot. Here they stand on one land. That Ranya lies
## under a steep mountain at the edge of a wide plain is so; the plan of its
## streets is ours.
## x runs east, z runs south, down to the stream.

const TOWN := Vector2(-210, 92)
const STREET_Z := 92.0
const ARMY := Vector2(24, 158)              ## the barracks between the towns
const CITY := Vector2(330, 52)              ## a street of Sulaymaniyah
const RED := Vector2(330, 4)                ## the Security Directorate beside it
const PASS := Vector2(26, -318)
const HIGH := Vector2(150, -408)            ## where those who fled stop for the nights
const DITCH := Vector2(-84, 98)             ## where the road into the town is held


func lay() -> void:
	seed_of = 1991
	valley = PackedVector3Array([Vector3(-1400, 47, 350), Vector3(-900, 45, 330), Vector3(-512, 43, 312), Vector3(-300, 42.2, 300), Vector3(-90, 41.4, 308), Vector3(120, 40.6, 292), Vector3(320, 39.8, 302), Vector3(512, 39, 290), Vector3(900, 37, 310), Vector3(1400, 35, 300)])
	stream = 3.2
	sway = 7.0
	ribs = 4.0
	# from the water: the plain, then the mountain all at once
	sides = [
		[Vector2(0, 0), Vector2(40, 1.6), Vector2(90, 3.6), Vector2(160, 6.5), Vector2(300, 11), Vector2(352, 16), Vector2(400, 30), Vector2(450, 58), Vector2(520, 108), Vector2(590, 158), Vector2(640, 184), Vector2(690, 202), Vector2(730, 226), Vector2(800, 290), Vector2(900, 360)],
		[Vector2(0, 0), Vector2(40, 1.6), Vector2(120, 6), Vector2(220, 16), Vector2(420, 60), Vector2(800, 170)]]
	gullies = [
		[PackedVector2Array([Vector2(-20, -470), Vector2(-4, -360), Vector2(-52, -240), Vector2(-24, -140), Vector2(-60, -40), Vector2(-44, 60), Vector2(-70, 200), Vector2(-62, 296)]), 9.0, 30.0],
		[PackedVector2Array([Vector2(250, -470), Vector2(236, -330), Vector2(262, -210), Vector2(240, -90), Vector2(224, 40), Vector2(236, 180), Vector2(222, 286)]), 10.0, 24.0],
		[PackedVector2Array([Vector2(-370, -460), Vector2(-356, -300), Vector2(-380, -170), Vector2(-352, -40), Vector2(-366, 120), Vector2(-350, 292)]), 9.0, 22.0]]
	levels = [
		[TOWN, 51.6, 84.0, 124.0, -0.012], [ARMY, 47.4, 40.0, 70.0, 0.0], [CITY, 52.6, 78.0, 112.0, -0.012],
		[PASS, 231.0, 15.0, 52.0, 0.0], [HIGH, 249.0, 34.0, 78.0, -0.04], [DITCH, 50.2, 20.0, 46.0, 0.0]]
	trodden = [[TOWN, 50.0, 96.0], [ARMY, 26.0, 48.0], [CITY, 62.0, 88.0], [PASS, 7.0, 22.0], [HIGH, 10.0, 34.0], [DITCH, 8.0, 22.0]]
	clear = [[TOWN, 110.0], [ARMY, 62.0], [CITY, 104.0], [PASS, 30.0], [HIGH, 56.0], [DITCH, 40.0]]
	ways_of = {
		"main": [[Vector2(-420, 108), Vector2(-352, 96), Vector2(-300, 92), Vector2(-240, 92), Vector2(-180, 92), Vector2(-128, 92), Vector2(-84, 98), Vector2(-40, 108), Vector2(24, 118), Vector2(96, 112), Vector2(170, 92), Vector2(232, 76), Vector2(280, 66), Vector2(330, 62), Vector2(392, 62), Vector2(480, 74)], 3.4, 9.0, 3],
		"pass": [[Vector2(-116, 90), Vector2(-96, 62), Vector2(-104, 24), Vector2(-84, -10), Vector2(-108, -48), Vector2(-76, -84), Vector2(-110, -120), Vector2(-66, -150), Vector2(-96, -188), Vector2(-44, -206), Vector2(-62, -246), Vector2(-10, -262), Vector2(-24, -298), Vector2(26, -318), Vector2(58, -352), Vector2(96, -378), Vector2(128, -396), Vector2(150, -404)], 2.6, 9.0, 4],
		"camp": [[Vector2(22, 118), Vector2(24, 132), Vector2(24, 146)], 2.4, 6.0, 1]}
	ridges = [[200.0, -1900.0, 940.0, 2800.0, 900.0], [-1800.0, -1900.0, 760.0, 2300.0, 800.0], [2300.0, -1000.0, 800.0, 2300.0, 900.0], [-900.0, 2200.0, 420.0, 2600.0, 700.0], [1700.0, 1900.0, 480.0, 2200.0, 700.0]]


static func in_street(p: Vector2, margin := 0.0) -> bool:
	return absf(p.y - STREET_Z) < 5.2 + margin and p.x > -296.0 - margin and p.x < -124.0 + margin
