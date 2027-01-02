class_name RanyaWar
extends Node3D
## What the fighting and the flight of "The March Uprising" need
## (docs/HISTORY.md): the ditch before the town with what was heaped across the
## road, the barracks on the plain, the line of those who left, the walls of
## stone at the pass, and the shelters on the mountain.
##
## Written down are a division's barracks some three kilometres from Ranya that
## fell without its guns being fired on the town; an attack by road on the day
## after, beaten back, with three tanks left behind; helicopters over the roads
## of those who fled in April. Where each of these walls stood is ours.

const DITCH := RanyaLand.DITCH
const ARMY := RanyaLand.ARMY
const PASS := RanyaLand.PASS
const HIGH := RanyaLand.HIGH
## Field walls and heaps on both sides of the road, looking east.
const BY_ROAD := [
	[Vector2(-84, 86), Vector2(-83, 90), Vector2(-83.4, 93.4)], [Vector2(-84.4, 103), Vector2(-84, 107), Vector2(-85, 111)], [Vector2(-90, 76), Vector2(-87, 79)], [Vector2(-91, 117), Vector2(-88, 120)],
	[Vector2(-62, 88), Vector2(-61, 92.6)], [Vector2(-60, 111), Vector2(-58.6, 115.6)], [Vector2(-40, 96), Vector2(-38.6, 100)], [Vector2(-36, 119), Vector2(-33, 122)], [Vector2(-66, 76), Vector2(-62, 78)], [Vector2(-20, 102), Vector2(-18, 106)], [Vector2(-14, 124), Vector2(-12, 128)]]
## Across the road under the pass, looking down; and further down, for those who come.
const AT_PASS := [
	[Vector2(6, -309), Vector2(11, -306.4), Vector2(16, -305.4)], [Vector2(-2, -318), Vector2(1, -313)], [Vector2(24, -304.6), Vector2(29, -304)], [Vector2(12, -318), Vector2(16.6, -320)],
	[Vector2(-30, -283), Vector2(-25, -284.6)], [Vector2(-12, -276), Vector2(-7, -277)], [Vector2(-40, -266), Vector2(-36, -268.6)], [Vector2(-18, -256), Vector2(-13, -254)], [Vector2(-52, -252), Vector2(-48, -255)], [Vector2(-30, -240), Vector2(-25, -239)], [Vector2(4, -268), Vector2(8, -267)]]

var land: RanyaLand
var spots := {}
var ditch: Node3D                      ## what was heaped across the road, oil in it
var wrecks: Node3D                     ## tanks left on the road
var camp: Node3D                       ## the barracks' vehicles and tents
var line: Node3D                       ## tractors and cars on the way up
var shelters: Node3D
var gifts: Node3D                      ## boxes with parachutes
var post: Node3D                       ## the bar at the border


func _init(l: RanyaLand) -> void:
	land = l
	name = "War"


func build() -> void:
	ditch = _group("Ditch")
	wrecks = _group("Wrecks")
	camp = _group("Camp")
	line = _group("Line")
	shelters = _group("Shelters")
	gifts = _group("Gifts")
	post = _group("Post")
	_walls()
	await LoadPacer.breathe()
	_ditch()
	_barracks()
	await LoadPacer.breathe()
	_line()
	_mountain()


func _group(called: String) -> Node3D:
	var n := Node3D.new()
	n.name = called
	add_child(n)
	return n


func at(p: Vector2, up := 0.0) -> Vector3:
	return Vector3(p.x, land.height(p.x, p.y) + up, p.y)


func thing(parent: Node3D, kind: String, p: Vector2, yaw := 0.0, size := 1.0, seen := 110.0) -> MeshInstance3D:
	var t := EraThings.make(kind, seen)
	# it lies as the ground lies
	var n := land.normal_at(p.x, p.y, 1.6)
	var b := Basis(Vector3.UP, yaw)
	b = Basis(Quaternion(Vector3.UP, n)) * b
	t.transform = Transform3D(b.scaled(Vector3.ONE * size), at(p))
	parent.add_child(t)
	return t


func solid(parent: Node3D, p: Vector2, size: Vector3, yaw := 0.0) -> void:
	var b := StaticBody3D.new()
	b.set_meta(&"surface", &"stone")
	var cs := CollisionShape3D.new()
	cs.shape = RanyaTown._box(size)
	cs.position = Vector3(0, size.y * 0.5 - 0.1, 0)
	b.add_child(cs)
	b.position = at(p)
	b.rotation.y = yaw
	parent.add_child(b)


func _walls() -> void:
	var m := EraMason.new(self, "RoadWalls")
	m.seen = Settings.phone_value(130.0, 420.0)
	for w: Array in BY_ROAD:
		HandrenWar.loose_wall_of(m, land, w)
	m.done()
	m = EraMason.new(self, "PassWalls")
	m.seen = Settings.phone_value(130.0, 420.0)
	for w: Array in AT_PASS:
		HandrenWar.loose_wall_of(m, land, w)
	m.done()
	spots.road_wall = at(Vector2(-86.0, 90))
	spots.road_wall_south = at(Vector2(-87.0, 107))
	spots.road_line = at(Vector2(-86.0, 98.4))
	spots.pass_wall = at(Vector2(10.6, -309))
	spots.pass_wall_west = at(Vector2(-2.6, -317.4))
	spots.pass_wall_east = at(Vector2(27, -307))
	spots["pass"] = at(PASS)
	spots.pass_behind = at(Vector2(38, -330))


## Two heaps of tyres and oil on the road, before the walls.
func _ditch() -> void:
	for q: Array in [["tyres", Vector2(-72, 101.5), 0.2], ["tyres", Vector2(-71, 99.0), 1.5], ["oil_barrels", Vector2(-70, 104.4), 0.8], ["tyres", Vector2(-56, 104.8), 0.9], ["tyres", Vector2(-55.4, 107.4), 2.0], ["oil_barrels", Vector2(-54, 102.2), 1.9]]:
		thing(ditch, q[0], q[1], q[2])
		solid(ditch, q[1], Vector3(1.6, 0.7, 1.0), q[2])
	spots.tyres_near = at(Vector2(-73.6, 102.0))
	spots.tyres_far = at(Vector2(-57.6, 106.0))
	for q: Array in [["tank", Vector2(-30, 109.4), -1.35], ["tank_burnt", Vector2(-6, 118.0), -1.9]]:
		thing(wrecks, q[0], q[1], q[2], 1.0, 400.0)
		solid(wrecks, q[1], Vector3(3.2, 1.9, 6.2), q[2])
	spots.tank = at(Vector2(-33.4, 112.0))


func _barracks() -> void:
	var c := at(ARMY)
	var m := EraMason.new(self, "Barracks", c)
	m.seen = Settings.phone_value(300.0, 800.0)
	for q: Array in [[-22, 12, 22, 7.6, 0.0], [6, 14, 22, 7.6, 0.0], [-24, -6, 16, 7.6, PI * 0.5], [26, -2, 18, 7.6, PI * 0.5]]:
		EraBlock.build(m, Vector3(q[0], land.height(ARMY.x + q[0], ARMY.y + q[1]) - c.y, q[1]), Vector3(q[2], 3.2, q[3]), PI + float(q[4]), 400 + int(q[0]), true)
	for w: Array in [[Vector3(-36, 0, -22), Vector3(-5, 0, -22)], [Vector3(5, 0, -22), Vector3(38, 0, -22)], [Vector3(-36, 0, -22), Vector3(-36, 0, 24)], [Vector3(38, 0, -22), Vector3(38, 0, 24)]]:
		EraBlock.yard_wall(m, w[0], w[1], -1.0, 2, 1.7)
	m.done()
	for q: Array in [["army_lorry", Vector2(-12, -12), 1.5], ["army_lorry", Vector2(14, -14), 1.7], ["tank", Vector2(-4, 2), 0.1], ["army_car", Vector2(8, -2), 2.4], ["army_tent", Vector2(14, 4), 0.0]]:
		thing(camp, q[0], ARMY + q[1], q[2], 1.0, 330.0)
		solid(camp, ARMY + q[1], Vector3(2.2, 1.8, 5.6), q[2])
	spots.barracks = at(ARMY + Vector2(0, -14))
	spots.barracks_gate = at(ARMY + Vector2(0, -25))


## Those who left: one behind the other on the way up, as far as one sees.
func _line() -> void:
	var way: PackedVector3Array = land.ways["pass"]
	var kinds := ["tractor", "laden_car", "loaded_trailer", "army_lorry", "laden_car", "left_behind"]
	spots.trail_low = at(Vector2(-100, 30))
	spots.trail_mid = at(Vector2(-92, -100))
	spots.trail_top = at(Vector2(-52, -226))
	var gone := 0.0
	var n := 0
	for i in range(1, way.size()):
		gone += way[i - 1].distance_to(way[i])
		if gone < 13.0 or way[i].z > 40.0 or Vector2(way[i].x, way[i].z).distance_to(PASS) < 30.0:
			continue
		gone = 0.0
		var d := way[i] - way[i - 1]
		var side := Vector2(-d.z, d.x).normalized() * (1.5 if n % 3 else -1.3)
		var p := Vector2(way[i].x, way[i].z) + side
		if p.distance_to(Vector2(150, -404)) < 24.0 or p.y < -262.0 and p.y > -330.0:
			continue
		if [spots.trail_low, spots.trail_mid, spots.trail_top].any(func(q: Vector3) -> bool: return Vector2(q.x, q.z).distance_to(p) < 9.0):
			continue
		var kind: String = kinds[n % kinds.size()]
		var yaw := atan2(d.x, d.z)
		thing(line, kind, p, yaw + 0.06 * sin(n * 2.0), 1.0, Settings.phone_value(150.0, 400.0))
		if kind != "left_behind":
			solid(line, p, Vector3(1.9, 1.6, 4.0), yaw)
		n += 1


func _mountain() -> void:
	for q: Array in [[-16, -4, 0.3], [-9, 8, 1.2], [4, 12, 2.0], [14, 6, 0.6], [17, -7, 1.7], [-20, 10, 0.1], [-3, -16, 1.4], [9, -17, 2.4], [-14, -17, 0.9], [25, 4, 0.2], [22, 16, 1.1], [-26, -6, 1.9]]:
		thing(shelters, "plastic_shelter", HIGH + Vector2(q[0], q[1]), q[2], 1.0, Settings.phone_value(120.0, 300.0))
	for q: Array in [["left_behind", -5, 2, 0.2], ["left_behind", 9, -3, 1.4], ["left_behind", -12, 3, 2.5], ["tractor", 27, -10, 2.2], ["loaded_trailer", 31, -14, 2.2]]:
		thing(shelters, q[0], HIGH + Vector2(q[1], q[2]), q[3])
	spots.high = at(HIGH)
	spots.high_fire = at(HIGH + Vector2(0.5, 2.0))
	spots.high_fire_far = at(HIGH + Vector2(15.0, -1.0))
	spots.our_place = at(HIGH + Vector2(-6.4, -5.6))
	spots.sticks = at(HIGH + Vector2(-22.0, -22.0))
	spots.sheet = at(HIGH + Vector2(24.0, -6.0))
	spots.water_high = at(HIGH + Vector2(-26.0, 4.0))
	for q: Array in [[-36, 14, 0.4], [34, 26, 2.2], [6, 30, 1.2]]:
		thing(gifts, "dropped_box", HIGH + Vector2(q[0], q[1]), q[2], 1.0, 200.0)
		solid(gifts, HIGH + Vector2(q[0], q[1]), Vector3(1.2, 0.9, 1.1), q[2])
	spots.box_near = at(HIGH + Vector2(6.0, 28.4))
	spots.box_west = at(HIGH + Vector2(-34.6, 15.2))
	var p := HIGH + Vector2(44, -6)
	var m := EraMason.new(post, "Bar", at(p))
	m.seen = 200.0
	m.box("white_cloth", Vector3(0, 1.0, 0), Vector3(0.10, 0.10, 6.0), 0.0, true)
	for i in 5:
		m.box("red_cloth", Vector3(0, 1.0, -2.6 + i * 1.3), Vector3(0.11, 0.11, 0.6), 0.0, false)
	m.box("cement", Vector3(0, 0.5, 3.1), Vector3(0.4, 1.3, 0.4))
	m.box("coat", Vector3(3.2, 1.2, 6.0), Vector3(3.0, 3.0, 2.6))
	m.box("grey_iron", Vector3(3.2, 2.76, 6.0), Vector3(3.5, 0.12, 3.1), 0.0, false)
	m.done()
	spots.border = at(p + Vector2(-2.4, 0.5))


func put(state: Dictionary) -> void:
	DimdimCountry._show(ditch, state.get("barred", false))
	DimdimCountry._show(wrecks, state.get("wrecks", false))
	DimdimCountry._show(camp, not state.get("leaving", false))
	DimdimCountry._show(line, state.get("leaving", false))
	DimdimCountry._show(shelters, state.get("mountain", false))
	DimdimCountry._show(gifts, state.get("gifts", false))
	DimdimCountry._show(post, state.get("mountain", false))
