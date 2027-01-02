class_name BarzanLand
extends EraValley
## Barzan above the Great Zab, for the chapter "The Barzan Revolt"
## (docs/HISTORY.md).
##
## From what is written: Barzan stands on the left bank of the Great Zab,
## under the mountains that go up to the Turkish border; the Zibaris lived in
## the hills over the water; people crossed on rafts of inflated skins; rice
## stood in small wet terraces and mills in the rock. The side valley between
## village and orchard, the high pasture, the cave and the pass are put here
## for the story, all within minutes of one another: the border is days away
## in truth.
## x runs east, z runs south, down to the river.

const VILLAGE := Vector2(-60, 66)
const LODGE := Vector2(6, 42)
const ORCHARD := Vector2(132, 72)
const MILL := Vector2(41, 128)
const FERRY := Vector2(-150, 192)
const FAR_SIDE := Vector2(-96, 262)
const PASTURE := Vector2(-20, -112)
const CAVE := Vector2(-250, -186)
const MEADOW := Vector2(-352, 104)
const NARROWS := Vector2(330, 146)
const PASS := Vector2(20, -406)
const BORDER := Vector2(2, -470)


func lay() -> void:
	seed_of = 1931
	valley = PackedVector3Array([Vector3(-1400, 58, 330), Vector3(-900, 55, 262), Vector3(-512, 53, 240), Vector3(-300, 52, 214), Vector3(-120, 51.2, 227), Vector3(60, 50.4, 236), Vector3(220, 49.6, 214), Vector3(360, 48.8, 190), Vector3(512, 48, 204), Vector3(900, 46, 246), Vector3(1400, 44, 190)])
	river = Vector2(25, 2.6)
	# from the water: a bank, rice, the village's step, the slope, the high pasture, the cave's ledge, the pass
	sides = [
		[Vector2(0, 0), Vector2(28, 0.9), Vector2(44, 2.6), Vector2(84, 7), Vector2(132, 20), Vector2(158, 27), Vector2(192, 32), Vector2(240, 52), Vector2(296, 84), Vector2(356, 92), Vector2(404, 136), Vector2(452, 160), Vector2(530, 214), Vector2(600, 262), Vector2(634, 288), Vector2(652, 290), Vector2(690, 276), Vector2(730, 272), Vector2(900, 210)],
		[Vector2(0, 0), Vector2(28, 0.9), Vector2(46, 3), Vector2(110, 18), Vector2(200, 58), Vector2(330, 128), Vector2(480, 200), Vector2(800, 380)]]
	gullies = [
		[PackedVector2Array([Vector2(92, -330), Vector2(74, -200), Vector2(60, -90), Vector2(50, 20), Vector2(56, 110), Vector2(50, 196)]), 6.5, 15.0],
		[PackedVector2Array([Vector2(-150, -330), Vector2(-196, -190), Vector2(-186, -60), Vector2(-214, 60), Vector2(-200, 184)]), 9.0, 18.0],
		[PackedVector2Array([Vector2(400, -240), Vector2(380, -100), Vector2(396, 20), Vector2(388, 150)]), 12.0, 20.0]]
	levels = [
		[VILLAGE, 79.5, 36.0, 66.0, -0.10], [LODGE, 82.5, 20.0, 40.0, -0.06], [ORCHARD, 77.0, 40.0, 76.0, -0.13],
		[PASTURE, 142.0, 34.0, 70.0, -0.10], [CAVE, 196.0, 9.0, 22.0, -0.05], [MEADOW, 70.0, 34.0, 62.0, -0.07],
		[PASS, 341.0, 7.0, 26.0, 0.0], [BORDER, 325.0, 24.0, 50.0, 0.05]]
	trodden = [[VILLAGE, 16.0, 44.0], [LODGE, 14.0, 26.0], [FERRY, 5.0, 13.0], [FAR_SIDE, 4.0, 11.0], [PASTURE, 6.0, 22.0], [CAVE, 6.0, 14.0], [BORDER, 6.0, 16.0], [MILL, 4.0, 9.0]]
	clear = [[VILLAGE, 58.0], [LODGE, 26.0], [ORCHARD, 58.0], [PASTURE, 40.0], [CAVE, 13.0], [MEADOW, 48.0], [PASS, 9.0], [BORDER, 26.0], [FERRY, 20.0], [FAR_SIDE, 18.0], [MILL, 12.0]]
	ways_of = {
		"river": [[Vector2(512, 158), Vector2(420, 146), Vector2(330, 146), Vector2(250, 164), Vector2(186, 150), Vector2(132, 116), Vector2(78, 98), Vector2(50, 92), Vector2(22, 84), Vector2(-24, 80), Vector2(-74, 92), Vector2(-114, 128), Vector2(-150, 188)], 2.2, 7.0, 3],
		"mill": [[Vector2(16, 86), Vector2(22, 108), Vector2(36, 124)], 1.3, 4.0, 1],
		"meadow": [[Vector2(-92, 76), Vector2(-150, 96), Vector2(-214, 104), Vector2(-280, 98), Vector2(-344, 104)], 1.6, 5.0, 3],
		"pasture": [[Vector2(-50, 38), Vector2(-24, 12), Vector2(-62, -22), Vector2(-14, -46), Vector2(-54, -74), Vector2(-24, -98)], 1.4, 4.4, 2],
		"cave": [[Vector2(-40, -112), Vector2(-70, -120), Vector2(-120, -137), Vector2(-170, -153), Vector2(-215, -165), Vector2(-246, -177)], 1.3, 4.0, 3],
		"below": [[Vector2(-132, -141), Vector2(-160, -118), Vector2(-198, -98)], 1.2, 4.0, 2],
		"pass": [[Vector2(-10, -124), Vector2(40, -160), Vector2(-24, -198), Vector2(36, -240), Vector2(-20, -280), Vector2(38, -318), Vector2(-8, -356), Vector2(20, -396), Vector2(18, -420), Vector2(2, -466)], 1.5, 4.8, 3],
		"far": [[Vector2(-96, 256), Vector2(-90, 280), Vector2(-40, 318), Vector2(-88, 356), Vector2(-20, 420), Vector2(-60, 500)], 1.5, 4.6, 3]}
	ridges = [[200.0, -1900.0, 1050.0, 2700.0, 900.0], [-2100.0, -1300.0, 900.0, 2500.0, 900.0], [2300.0, -900.0, 820.0, 2300.0, 900.0], [100.0, 1800.0, 700.0, 2800.0, 800.0], [-900.0, -3600.0, 1100.0, 3200.0, 1000.0], [2700.0, 1500.0, 640.0, 2200.0, 800.0]]


## Terraces for rice between village and river: the slope goes down in steps.
func own(x: float, z: float, y: float) -> float:
	var up := along(valley, x, z).x
	if z > line_z(x):
		return y
	var here := rice(x, z)
	if here <= 0.0:
		return y
	var step := 1.5
	var k := y / step
	var flat := (floorf(k) + smoothstep(0.70, 1.0, fposmod(k, 1.0))) * step
	return lerpf(y, flat, here * smoothstep(34.0, 44.0, up))


## 0..1: whether terraces lie there.
static func rice(x: float, z: float) -> float:
	return smoothstep(-138.0, -122.0, x) * smoothstep(34.0, 22.0, x) * smoothstep(110.0, 118.0, z) * smoothstep(206.0, 198.0, z)
