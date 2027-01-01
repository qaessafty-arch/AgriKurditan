class_name HandrenHomes
extends Node3D
## Where people live on this side of Handren in 1966 (docs/HISTORY.md): a small
## village on the lower step, and one street of Rawanduz with its tea house,
## hours away in truth, in a far corner of the same land.
##
## Both are made up. That Rawanduz had tea houses with a wireless in which news
## was waited for is told by many; how this street looked is not taken from a
## picture.

const V := HandrenLand.VILLAGE
const T := HandrenLand.TOWN
const TIMBER := Color(0.70, 0.62, 0.52)
## Village houses round V: dx, dz, wide, deep, high, turned. They look down the hill, to the north.
const HOUSES := [[-21, 4, 6.8, 5.2, 2.8, 196], [-11, 12, 6.4, 5.0, 2.8, 184], [13, 13, 7.0, 5.2, 5.0, 176], [23, 5, 6.2, 5.0, 2.8, 158], [-26, -9, 6.2, 4.8, 2.8, 120], [25, -8, 6.6, 5.0, 2.8, 236], [2, 22, 6.6, 5.0, 2.8, 182], [-15, 23, 6.0, 4.8, 2.8, 190], [17, 25, 6.4, 5.0, 2.8, 172]]
const HOME := Vector2(1, 11)
## The street's houses: dx, dz, wide, deep, high, turned.
const STREET := [[-9.4, -30, 7.4, 6.0, 2.9, 90], [-9.6, -21, 7.8, 6.2, 5.2, 90], [-9.4, 9, 7.2, 6.0, 5.2, 90], [-9.6, 18, 7.6, 6.2, 2.9, 90], [-9.4, 27, 7.0, 6.0, 2.9, 90],
	[9.4, -31, 7.2, 6.0, 5.2, 270], [9.6, -22, 7.6, 6.2, 2.9, 270], [9.4, -13, 7.4, 6.0, 5.2, 270], [9.6, -4, 7.6, 6.0, 2.9, 270], [9.4, 5, 7.2, 6.0, 2.9, 270], [9.6, 14, 7.6, 6.2, 5.2, 270], [9.4, 23, 7.0, 6.0, 2.9, 270],
	[-18, -26, 7.4, 6.4, 2.9, 90], [-18, 14, 7.4, 6.4, 2.9, 90], [18, -18, 7.4, 6.4, 5.2, 270], [18, 0, 7.4, 6.4, 2.9, 270], [19, 18, 7.4, 6.4, 2.9, 270], [-19, -6, 7.4, 6.4, 5.2, 90], [-19, 25, 7.4, 6.4, 2.9, 90]]
const TEA := Vector2(-9.0, -6.0)            ## the tea house, beside the street

var land: HandrenLand
var spots := {}
var fronts: Array = []                      ## [middle, size, turn, door, number, "village" or "town"]


func _init(l: HandrenLand) -> void:
	land = l
	name = "Homes"


func build() -> void:
	_village()
	await LoadPacer.breathe()
	_town()
	await LoadPacer.breathe()
	_tea_house()


func at(p: Vector2, up := 0.0) -> Vector3:
	return Vector3(p.x, land.height(p.x, p.y) + up, p.y)


func thing(kind: String, p: Vector2, yaw := 0.0, size := 1.0, up := 0.0) -> MeshInstance3D:
	var t := EraThings.make(kind, 80.0)
	t.position = at(p, up)
	t.rotation.y = yaw
	t.scale = Vector3.ONE * size
	add_child(t)
	return t


func _houses(m: EraMason, list: Array, middle: Vector2, number: int, whose: String) -> void:
	for i in list.size():
		var h: Array = list[i]
		var p := middle + Vector2(h[0], h[1])
		var yaw := deg_to_rad(h[5])
		var door := EraHut.build(m, at(p), Vector3(h[2], h[4], h[3]), yaw, "stone" if (i * 7 + number) % 3 else "plaster", number + i)
		fronts.append([p, Vector2(h[2], h[3]), yaw, Vector2(door.x, door.z), number + i, whose])


# --- the village ------------------------------------------------------------------

func _village() -> void:
	var m := EraMason.new(self, "Village")
	m.seen = Settings.phone_value(300.0, 900.0)
	_houses(m, HOUSES, V, 660, "village")
	m.done()
	var home := RojanHouse.build("stone", 7.4, 6.2, 2.8, 1966, "two_room", {"stair": 0.35, "window": 0.8})
	home.name = "Home"
	home.position = at(V + HOME, 0.05)
	home.rotation.y = PI
	add_child(home)
	spots.home = home.transform * (home.get_meta("door") as Vector3) + Vector3(0, 0, -1.5)
	# terraces below: low walls that hold a strip of earth for vines and wheat
	m = EraMason.new(self, "Terraces")
	m.seen = Settings.phone_value(130.0, 420.0)
	for row in 3:
		for side: float in [-1.0, 1.0]:
			for i in 9:
				var x := side * (9.0 + i * 2.6) + 2.0 * sin(row * 2.0 + side)
				var p := V + Vector2(x, -18.0 - row * 9.0 + 1.6 * sin(i * 0.5 + row))
				m.box("stone", at(p, 0.02), Vector3(2.75, 0.95, 0.62), 0.5 * 1.6 * cos(i * 0.5 + row) / -2.6 * side, true)
	# the spring: a basin of dressed stone under the mulberry
	var f := at(V + Vector2(-7, -4))
	for e: Array in [[Vector3(0, 0.24, 0.5), Vector3(2.6, 0.5, 0.2)], [Vector3(0, 0.24, -0.5), Vector3(2.6, 0.5, 0.2)], [Vector3(-1.2, 0.24, 0), Vector3(0.2, 0.5, 1.2)], [Vector3(1.2, 0.24, 0), Vector3(0.2, 0.5, 1.2)], [Vector3(0, 0.75, 0.95), Vector3(1.7, 1.5, 0.6)]]:
		m.box("stone", f + e[0], e[1])
	m.done()
	var w := DimdimFort.water_sheet(Vector2(1.1, 0.42))
	w.position = f + Vector3(0, 0.40, 0)
	add_child(w)
	spots.spring = at(V + Vector2(-7.0, -5.6))
	spots.square = at(V + Vector2(3.0, -3.0))
	spots.mule_yard = at(V + Vector2(20.0, -2.0))
	spots.village_path = at(V + Vector2(31.0, 3.6))
	spots.tins = at(V + Vector2(-20.0, -23.0))
	spots.tin_line = at(V + Vector2(-20.0, -41.0))
	spots.oven = at(V + Vector2(8.2, 5.4))
	thing("oven", V + Vector2(9.6, 6.4), 0.6)


# --- a street of Rawanduz ------------------------------------------------------------

func _town() -> void:
	var m := EraMason.new(self, "Street")
	m.seen = Settings.phone_value(260.0, 700.0)
	_houses(m, STREET, T, 720, "town")
	m.done()
	m = EraMason.new(self, "StreetWork")
	m.seen = Settings.phone_value(120.0, 300.0)
	# shops: boards let down in front of the low rooms, a cloth over them
	for s: Array in [[6.0, -22, -1.0], [6.0, -4, -1.0], [6.1, 5, -1.0], [-6.0, -30, 1.0], [-6.0, 18, 1.0]]:
		var p := T + Vector2(s[0], s[1])
		var c := at(p)
		m.box("wood", c + Vector3(0, 0.62, 0), Vector3(1.0, 0.08, 2.6), 0.0, true, TIMBER)
		for z: float in [-1.2, 1.2]:
			m.box("wood", c + Vector3(0, 0.3, z), Vector3(0.09, 0.62, 0.09), 0.0, false, TIMBER)
			m.box("wood", c + Vector3(float(s[2]) * 0.62, 1.15, z), Vector3(0.07, 2.3, 0.07), 0.0, false, TIMBER)
		m.box("canvas", c + Vector3(float(s[2]) * -0.10, 2.40, 0), Vector3(1.9, 0.03, 2.9), 0.0, false, Color.WHITE, Vector2(0, float(s[2]) * 0.16))
		spots["shop_%d" % roundi(s[1] + 30)] = at(p + Vector2(float(s[2]) * 1.5, 0))
	# poles with the telegraph wire
	var tops := PackedVector3Array()
	for i in 6:
		var c := at(T + Vector2(4.4 + 0.2 * sin(i * 2.0), -48.0 + i * 17.0))
		m.box("wood", c + Vector3(0, 2.9, 0), Vector3(0.18, 6.6, 0.18), 0.4, true, TIMBER * 0.8)
		m.box("wood", c + Vector3(0, 5.8, 0), Vector3(0.9, 0.09, 0.09), 0.0, false, TIMBER * 0.8)
		tops.append(c + Vector3(0, 5.92, 0))
	m.done()
	_wires(tops)
	spots.town_road = at(T + Vector2(0.5, 32.0))
	spots.town_end = at(T + Vector2(-2.0, -46.0))
	spots.street = at(T + Vector2(-1.0, 3.0))


func _wires(tops: PackedVector3Array) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_LINES)
	for i in tops.size() - 1:
		for s: float in [-0.38, 0.38]:
			for k in 10:
				for e: int in [k, k + 1]:
					var t := e / 10.0
					st.add_vertex(tops[i].lerp(tops[i + 1], t) + Vector3(s, -0.42 * sin(t * PI), 0))
	var mi := MeshInstance3D.new()
	mi.name = "Wires"
	mi.mesh = st.commit()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.09, 0.09, 0.09)
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mi.material_override = mat
	mi.visibility_range_end = 70.0
	add_child(mi)


## A long low room open to the street under a roof of poles, benches along
## the wall, the wireless on its shelf, a vine over the tables outside.
func _tea_house() -> void:
	var c := at(T + TEA)
	c.y = land.height(T.x - 5.0, T.y + TEA.y) + 0.12
	var m := EraMason.new(self, "TeaHouse", c)
	m.box("plaster", Vector3(-3.4, 1.4, 0), Vector3(0.6, 4.0, 10.4))
	for s: float in [-1.0, 1.0]:
		m.box("plaster", Vector3(-0.6, 1.4, s * 5.2), Vector3(6.2, 4.0, 0.6))
	m.box("floor", Vector3(-0.3, -0.35, 0), Vector3(6.4, 0.7, 10.4))
	for i in 4:
		m.box("wood", Vector3(2.3, 1.5, -4.8 + i * 3.2), Vector3(0.24, 3.0, 0.24), 0.0, true, TIMBER)
	m.box("wood", Vector3(2.3, 2.94, 0), Vector3(0.28, 0.26, 10.8), 0.0, false, TIMBER)
	for i in 18:
		m.box("wood", Vector3(-0.5, 3.12, -4.95 + i * 0.58), Vector3(6.8, 0.16, 0.15), 0.0, false, TIMBER * 0.9)
	m.box("roof", Vector3(-0.5, 3.36, 0), Vector3(7.2, 0.32, 11.4))
	m.box("wood", Vector3(-2.7, 0.42, -1.2), Vector3(0.7, 0.10, 7.2), 0.0, true, TIMBER)
	m.box("stone", Vector3(-2.8, 0.18, -1.2), Vector3(0.45, 0.40, 7.0), 0.0, false)
	m.box("red_cloth", Vector3(-2.7, 0.485, -1.2), Vector3(0.66, 0.03, 7.0), 0.0, false)
	m.box("stone", Vector3(-1.9, 0.5, 4.2), Vector3(2.4, 1.05, 0.9))                    # the hearth where the tea is made
	m.box("wood", Vector3(-3.0, 1.75, 1.0), Vector3(0.42, 0.05, 1.1), 0.0, false, TIMBER)
	m.thing("wireless", Vector3(-2.95, 1.78, 1.0), PI * 0.5)
	m.thing("tea_things", Vector3(-1.6, 1.03, 4.2), PI)
	m.thing("copper_pot", Vector3(-2.6, 1.03, 4.2), 0.3)
	for q: Array in [[0.0, -3.4, 0.2], [0.2, -0.6, 1.2], [0.1, 2.2, 2.2]]:
		m.thing("tea_table", Vector3(q[0], 0.0, q[1]), q[2])
	# outside: poles for the vine
	for z: float in [-4.6, 0.0, 4.6]:
		m.box("wood", Vector3(5.0, 1.3, z), Vector3(0.10, 2.7, 0.10), 0.0, true, TIMBER * 0.9)
		m.box("wood", Vector3(3.6, 2.66, z), Vector3(3.0, 0.08, 0.08), 0.0, false, TIMBER * 0.9)
	for i in 6:
		m.box("wood", Vector3(2.6 + i * 0.46, 2.72, 0), Vector3(0.05, 0.05, 9.8), 0.0, false, TIMBER * 0.85)
	m.thing("tea_table", Vector3(3.7, -0.12, -2.4), 0.8)
	m.thing("tea_table", Vector3(3.8, -0.12, 2.5), 2.6)
	m.done()
	spots.tea = c + Vector3(1.4, 0.0, 0.8)
	spots.wireless = c + Vector3(-2.0, 0.0, 1.0)
	spots.bench = c + Vector3(-1.7, 0.0, -2.0)
	spots.tea_front = at(T + Vector2(-1.6, TEA.y))
