class_name VillageHouse
extends RefCounted
## A half-timbered house assembled from the Medieval Village MegaKit on its
## 2 m grid: brick or plaster ground floor, plaster upper floor with a
## frame beam, windows with frames and open shutters, a round-arch door,
## corner posts, a round-tile gable roof with its gable fronts, a chimney
## and climbing vines. Local space: centred on the footprint, ground at
## y = 0, the door wall facing +Z.

const H := 3.0           # storey height (the kit's corner posts are 3 m)

## Footprints the kit has roofs for: [cells across, cells deep].
const SIZES := [[2, 2], [2, 3], [2, 4], [3, 3], [3, 4], [3, 5]]


## Adds a house to `mk` at `xf`. Returns {"door": Vector3 (local, outside
## the door), "size": Vector3 (W, height, D)}.
static func build(mk: ModuleKit, xf: Transform3D, w: int, d: int, floors: int,
		rng: RandomNumberGenerator, brick_base := true) -> Dictionary:
	var width := w * 2.0
	var depth := d * 2.0
	var sides := [
		[Vector3(0, 0, depth * 0.5), 0.0, w, true],
		[Vector3(0, 0, -depth * 0.5), PI, w, false],
		[Vector3(width * 0.5, 0, 0), PI * 0.5, d, false],
		[Vector3(-width * 0.5, 0, 0), -PI * 0.5, d, false],
	]
	var door_cell := w / 2
	var round_windows := rng.randf() < 0.5
	for f in floors:
		var y := f * H
		var brick := brick_base and f == 0
		for s: Array in sides:
			var basis := Basis(Vector3.UP, float(s[1]))
			var n: int = s[2]
			for i in n:
				var along := (i - (n - 1) * 0.5) * 2.0
				var t := Transform3D(basis, (s[0] as Vector3) + basis * Vector3(along, 0, 0) + Vector3(0, y, 0))
				var front: bool = s[3]
				if f == 0 and front and i == door_cell:
					_door(mk, xf * t, brick, rng)
				elif rng.randf() < (0.55 if f == 0 else 0.75):
					_window(mk, xf * t, brick, round_windows, rng)
				else:
					_plain(mk, xf * t, brick, f, rng)
				if f > 0:
					mk.add("Wall_BottomCover", xf * t)
		for cx: float in [-1.0, 1.0]:
			for cz: float in [-1.0, 1.0]:
				var c := Vector3(cx * width * 0.5, y, cz * depth * 0.5)
				mk.add("Corner_ExteriorWide_Wood" if brick else "Corner_Exterior_Wood", xf * Transform3D(Basis(), c))
	var top := floors * H
	mk.add("Roof_RoundTiles_%dx%d" % [int(width), int(depth)], xf * Transform3D(Basis(), Vector3(0, top, 0)))
	mk.add("Roof_Front_Brick%d" % int(width), xf * Transform3D(Basis(), Vector3(0, top, depth * 0.5)))
	mk.add("Roof_Front_Brick%d" % int(width), xf * Transform3D(Basis(Vector3.UP, PI), Vector3(0, top, -depth * 0.5)))
	if rng.randf() < 0.75:
		var side := -1.0 if rng.randf() < 0.5 else 1.0
		var cz := rng.randf_range(-0.25, 0.25) * depth
		mk.add("Prop_Chimney" if rng.randf() < 0.5 else "Prop_Chimney2",
				xf * Transform3D(Basis(), Vector3(side * (width * 0.5 - 0.7), top - 0.3, cz)))
	# vines climbing from the eaves on one or two walls
	for k in rng.randi_range(1, 2):
		var s: Array = sides[rng.randi_range(0, 3)]
		var basis := Basis(Vector3.UP, float(s[1]))
		var n: int = s[2]
		var along := (rng.randi_range(0, n - 1) - (n - 1) * 0.5) * 2.0 + rng.randf_range(-0.4, 0.4)
		var p := (s[0] as Vector3) + basis * Vector3(along, 0, 0.14) + Vector3(0, top - 0.25, 0)
		mk.add(["Prop_Vine1", "Prop_Vine2", "Prop_Vine5"][rng.randi_range(0, 2)], xf * Transform3D(basis, p))
	return {"door": Vector3(0, 0, depth * 0.5 + 1.1), "size": Vector3(width, top, depth)}


static func _door(mk: ModuleKit, t: Transform3D, brick: bool, rng: RandomNumberGenerator) -> void:
	mk.add("Wall_UnevenBrick_Door_Round" if brick else "Wall_Plaster_Door_Round", t)
	mk.add("DoorFrame_Round_WoodDark", t)
	# the door leaf hinges on its left edge (x = 0 in the piece)
	mk.add(["Door_1_Round", "Door_2_Round"][rng.randi_range(0, 1)],
			t * Transform3D(Basis(), Vector3(-0.51, 0, -0.08)))


static func _window(mk: ModuleKit, t: Transform3D, brick: bool, round_top: bool, rng: RandomNumberGenerator) -> void:
	var thin := rng.randf() < 0.3
	if brick:
		mk.add("Wall_UnevenBrick_Window_Thin_Round" if thin else "Wall_UnevenBrick_Window_Wide_Round", t)
		mk.add("Window_Thin_Round1" if thin else "Window_Wide_Round1", t)
		if rng.randf() < 0.6:
			mk.add("WindowShutters_Thin_Round_Open" if thin else "WindowShutters_Wide_Round_Open", t)
		return
	if thin:
		mk.add("Wall_Plaster_Window_Thin_Round", t)
		mk.add("Window_Thin_Round1", t)
		if rng.randf() < 0.6:
			mk.add("WindowShutters_Thin_Round_Open", t)
	elif round_top:
		mk.add("Wall_Plaster_Window_Wide_Round", t)
		mk.add("Window_Wide_Round1", t)
		mk.add("WindowShutters_Wide_Round_Open" if rng.randf() < 0.7 else "WindowShutters_Wide_Round_Closed", t)
	else:
		mk.add("Wall_Plaster_Window_Wide_Flat", t)
		mk.add("Window_Wide_Flat1", t)
		if rng.randf() < 0.7:
			mk.add("WindowShutters_Wide_Flat_Open", t)


static func _plain(mk: ModuleKit, t: Transform3D, brick: bool, floor_i: int, rng: RandomNumberGenerator) -> void:
	if brick:
		mk.add("Wall_UnevenBrick_Straight", t)
	elif floor_i > 0 and rng.randf() < 0.5:
		mk.add("Wall_Plaster_WoodGrid", t)
	else:
		mk.add("Wall_Plaster_Straight", t)


## A square brick bell tower `cells` x `cells` (2 m cells), `floors`
## storeys, a door on the front, slit windows on the top storey and the
## kit's round-tile tower roof. Returns {"size": Vector3}.
static func tower(mk: ModuleKit, xf: Transform3D, cells: int, floors: int, rng: RandomNumberGenerator) -> Dictionary:
	var w := cells * 2.0
	var sides := [
		[Vector3(0, 0, w * 0.5), 0.0, true], [Vector3(0, 0, -w * 0.5), PI, false],
		[Vector3(w * 0.5, 0, 0), PI * 0.5, false], [Vector3(-w * 0.5, 0, 0), -PI * 0.5, false],
	]
	for f in floors:
		var y := f * H
		for s: Array in sides:
			var basis := Basis(Vector3.UP, float(s[1]))
			for i in cells:
				var along := (i - (cells - 1) * 0.5) * 2.0
				var t := xf * Transform3D(basis, (s[0] as Vector3) + basis * Vector3(along, 0, 0) + Vector3(0, y, 0))
				if f == 0 and bool(s[2]) and i == cells / 2:
					_door(mk, t, true, rng)
				elif f == floors - 1:
					mk.add("Wall_UnevenBrick_Window_Thin_Round", t)
					mk.add("Window_Thin_Round1", t)
				else:
					mk.add("Wall_UnevenBrick_Straight", t)
				if f > 0:
					mk.add("Wall_BottomCover", t)
		for cx: float in [-1.0, 1.0]:
			for cz: float in [-1.0, 1.0]:
				mk.add("Corner_ExteriorWide_Wood", xf * Transform3D(Basis(), Vector3(cx * w * 0.5, y, cz * w * 0.5)))
	var top := floors * H
	var k := w / 4.0
	mk.add("Roof_Tower_RoundTiles", xf * Transform3D(Basis().scaled(Vector3(k, k, k)), Vector3(0, top, 0)))
	return {"size": Vector3(w, top, w)}
