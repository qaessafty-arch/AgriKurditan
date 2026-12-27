class_name RojanRooms
extends RefCounted
## The inside of Rojan's houses (RojanHouse builds the walls): what a room
## holds, and the daylight that comes in at its door.


## What a room has: a hearth (a stone ring with soot) on the side away from
## the door, a bed of stacked bedding against a back wall, and a niche in
## the back wall. Two rooms each get a bed; the hearth is in the front room.
static func fittings(b: RojanBuilder, rng: RandomNumberGenerator, w: float, d: float, h: float,
		door_x: float, door_w: float, two: bool, solids: Array, rug := "") -> void:
	var hw := w * 0.5
	var hd := d * 0.5
	var side := -1.0 if door_x + door_w * 0.5 > 0.0 else 1.0
	var hx := side * (hw - 1.1)
	var hz := hd * 0.5 if two else -hd + 1.3
	b.box("stone", Vector3(hx, 0.21, hz), Vector3(1.0, 0.42, 1.0))
	b.box("roof", Vector3(hx, 0.43, hz), Vector3(0.75, 0.02, 0.75))
	solids.append([Vector3(hx, 0.21, hz), Vector3(1.0, 0.42, 1.0)])
	# bedding: a low stack against the back wall of the back room
	var bx := -side * (hw - 1.3)
	var bz := -hd * 0.5 if two else -hd + 1.0
	b.box("wood", Vector3(bx, 0.09, bz), Vector3(1.9, 0.1, 0.8))
	solids.append([Vector3(bx, 0.15, bz), Vector3(1.9, 0.3, 0.8)])
	# quilts folded on it, cushions along the wall, pots on a shelf: plain
	# things in the rugs' own colours, no region's pattern (not reviewed)
	var home := RandomNumberGenerator.new()
	home.seed = int(rng.seed) * 7 + 5
	var dyes: Array = RojanSurfaces.DYES
	for i in 3:
		b.soft(Vector3(bx + home.randf_range(-0.04, 0.04), 0.20 + i * 0.12, bz), Vector3(1.75 - i * 0.12, 0.125, 0.72 - i * 0.03),
			dyes[home.randi() % dyes.size()], home.randf_range(-0.03, 0.03))
	b.soft(Vector3(bx - 0.45, 0.60, bz), Vector3(0.62, 0.16, 0.34), dyes[4], 0.1)
	var rug_z := hd * 0.5 - 0.1 if two else 0.2
	for i in 2:
		b.soft(Vector3(side * (hw - RojanHouse.WALL - 0.17), 0.24, rug_z + (i - 0.5) * 0.9 + (0.5 if not two else 0.0)), Vector3(0.2, 0.36, 0.72), dyes[home.randi() % dyes.size()])
	var sx := bx
	if w > 4.4 and not two:
		b.box("wood", Vector3(sx, 1.42, -hd + RojanHouse.WALL + 0.13), Vector3(1.2, 0.05, 0.26))
		for i in 4:
			b.pot(Vector3(sx - 0.42 + i * 0.28, 1.445, -hd + RojanHouse.WALL + 0.13), home.randf_range(0.14, 0.2), home.randf_range(0.14, 0.26),
				Color(0.36, 0.17, 0.09).lerp(Color(0.30, 0.24, 0.18), home.randf()))
	# a niche in the back wall, set into it
	b.box("wood", Vector3(side * (hw - 2.2), h * 0.5, -hd + RojanHouse.WALL + 0.12), Vector3(0.7, 0.6, 0.24))
	# a woven rug on the floor of the room the door opens into, clear of
	# the hearth (the bedding may sit on its edge)
	var cw := clampf(w - 3.4, 1.0, 2.4)
	var cz := hd * 0.5 - 0.1 if two else 0.2
	var cd := clampf(hd - 1.2, 0.8, 1.6) if two else clampf(d - 2.4, 1.0, 1.8)
	var key := "carpet" if rng.randf() < 0.6 else "carpet2"
	if rug != "":
		key = rug
	b.plane(key, Vector3(0, 0.072, cz), Vector2(cw, cd))
	_things(b, home, Vector2(hw, hd), h, side, door_x + door_w * 0.5, two, solids)


## Where one sits on the rug and lies on the bed (RojanIndoors), in the
## house's own space, as `fittings` lays them out: [[meta, value], ...].
static func places(w: float, d: float, door_x: float, door_w: float, two: bool) -> Array:
	var side := -1.0 if door_x + door_w * 0.5 > 0.0 else 1.0
	var bed := Vector3(-side * (w * 0.5 - 1.3), 0.5, -d * 0.25 if two else -d * 0.5 + 1.0)
	return [["rug", Vector3(side * 0.42, 0.075, d * 0.25 - 0.1 if two else 0.2)],
		["bed", bed], ["bed_side", Vector3(bed.x, 0.08, bed.z + 0.95)], ["bed_yaw", PI * 0.5]]


## What stands and hangs along the walls, so a room is lived in and not a box
## with a rug: a chest, sacks of flour, firewood and a kettle by the hearth, a
## plain woven cloth on the wall, tea on the floor. Plain household things, of no
## region's pattern (docs/CULTURE_REVIEW.md: not reviewed).
static func _things(b: RojanBuilder, home: RandomNumberGenerator, half: Vector2, h: float, side: float, door: float, two: bool, solids: Array) -> void:
	var in_x := half.x - RojanHouse.WALL
	var in_z := half.y - RojanHouse.WALL
	var dyes: Array = RojanSurfaces.DYES
	var hearth := Vector3(side * (half.x - 1.1), 0.44, half.y * 0.5 if two else -half.y + 1.3)
	# the kettle on the stones, split wood beside them
	b.pot(hearth + Vector3(0.12, 0, 0.1), 0.2, 0.2, Color(0.09, 0.085, 0.08))
	for i in 7:
		var row := 0 if i < 4 else 1
		b.box("wood", Vector3(hearth.x - side * 0.68, 0.10 + row * 0.10, hearth.z - 0.2 + (i % 4) * 0.12 + row * 0.06),
			Vector3(0.42, 0.09, 0.09), home.randf_range(-0.12, 0.12))
	# a chest under the niche, where the back wall has room for it
	if two or half.x > 2.6:
		var chest := Vector3(side * (half.x - 2.2), 0.27, -in_z + 0.25)
		b.box("wood", chest, Vector3(0.78, 0.42, 0.44))
		b.box("wood", chest + Vector3(0, 0.235, 0), Vector3(0.84, 0.05, 0.5))
		solids.append([chest, Vector3(0.84, 0.5, 0.5)])
	# flour and grain in the corner by the front wall, across from the door
	var corner := Vector3(side * (in_x - 0.24), 0.0, in_z - 0.24)
	if absf(corner.x - door) > 1.5:
		for i in 3:
			var tall := home.randf_range(0.5, 0.62) if i < 2 else 0.3
			b.soft(corner + Vector3(-side * 0.42 * (i % 2), 0.06 + tall * 0.5, -0.36 if i == 2 else 0.0), Vector3(0.36, tall, 0.3),
				Color(0.33, 0.27, 0.18).lerp(Color(0.40, 0.35, 0.26), home.randf()), home.randf_range(-0.3, 0.3))
	# a woven cloth on the wall that has no window, by the bed or the hearth
	var hung := Vector3(-in_x + 0.03, 1.45, -half.y * 0.5 if two else -in_z + 1.15)
	var field: Color = dyes[home.randi() % 4]
	var band := Color(0.44, 0.38, 0.28)
	b.soft(hung, Vector3(0.03, 1.05, 1.35), field)
	for k: float in [-0.52, 0.52]:
		b.soft(hung + Vector3(0.012, 0, k), Vector3(0.03, 1.05, 0.10), band)
	b.box("wood", hung + Vector3(0.0, 0.55, 0), Vector3(0.05, 0.05, 1.55))
	# tea on the rug: a tray, a pot and glasses
	var tea := Vector3(-side * 0.35, 0.09, (half.y * 0.5 - 0.1 if two else 0.2) + 0.2)
	b.pot(tea, 0.46, 0.03, Color(0.42, 0.40, 0.36))
	b.pot(tea + Vector3(0.05, 0.02, -0.05), 0.13, 0.15, Color(0.33, 0.32, 0.30))
	for i in 3:
		b.pot(tea + Vector3(0.12 * cos(i * 1.1 + 1.2), 0.02, 0.13 * sin(i * 1.1 + 1.2)), 0.045, 0.07, Color(0.40, 0.17, 0.07))
	if two:
		# the back room: quilts put by on a shelf along the partition
		var way := -1.0 if door > 0.0 else 1.0
		b.box("wood", Vector3(way * (in_x - 0.62), 1.25, -RojanHouse.WALL * 0.5 - 0.17), Vector3(1.2, 0.05, 0.34))
		for i in 3:
			b.soft(Vector3(way * (in_x - 0.95 + i * 0.34), 1.37, -RojanHouse.WALL * 0.5 - 0.17), Vector3(0.31, 0.2, 0.28), dyes[home.randi() % 4])


const DAY_GROUP := &"house_daylight"
const DAY_ENERGY := 8.0
static var _day := 1.0


## Daylight falling in at the open door: a cool light on the floor and the far
## wall, on the house's own render layer like its lamp, dark at night (set_day).
static func daylight(at: Vector3, depth: float) -> SpotLight3D:
	var l := SpotLight3D.new()
	l.name = "Daylight"
	l.add_to_group(DAY_GROUP)
	l.light_color = Color(0.88, 0.94, 1.0)
	l.light_energy = DAY_ENERGY * _day
	l.visible = _day > 0.02
	l.spot_range = depth + 1.5
	l.spot_angle = 62.0
	l.spot_angle_attenuation = 0.8
	l.light_specular = 0.2
	l.light_cull_mask = RojanHouse.LIGHT_LAYER
	l.distance_fade_enabled = true
	l.distance_fade_begin = 30.0
	l.distance_fade_length = 10.0
	l.position = at
	l.rotation.x = -0.62       # in and down: the door faces +z, a light looks to -z
	return l


## How much daylight there is outside, 0 .. 1.
static func set_day(tree: SceneTree, k: float) -> void:
	if absf(k - _day) < 0.01:
		return
	_day = k
	for l: SpotLight3D in tree.get_nodes_in_group(DAY_GROUP):
		l.light_energy = DAY_ENERGY * k
		l.visible = k > 0.02
