class_name RojanStones
extends RefCounted
## Small stones lying half sunk in the ground near the player, in loose
## groups: more on slopes and along the roads' edges, few in deep meadow.
## One light rock, stretched and turned for each stone, so a cell of
## RojanScatter pays one draw call for all of them.

const SEEN := 48.0            ## metres
const GROUPS := 46            ## a cell, at full density
const STONE := "res://assets/rojan/painted/pebble/pebble_game.res"

static var _mesh: Mesh


## One stone, one unit long: a painted rock at about 100 triangles.
static func mesh() -> Mesh:
	if _mesh == null:
		_mesh = load(STONE)
		RojanLite.grey_rock(_mesh)
	return _mesh


## The stones of the square of `side` metres whose low corner is `corner`,
## relative to `centre`; the same every time for the same `rng` seed.
static func lay(t: RojanTerrain, corner: Vector2, side: float, centre: Vector3, density: float, clear: Callable, rng: RandomNumberGenerator) -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	var seen := {}
	for g in roundi(GROUPS * density):
		var c := corner + Vector2(rng.randf(), rng.randf()) * side
		var roll := rng.randf()
		var n := rng.randi_range(3, 11)
		var spread := rng.randf_range(0.5, 2.6)
		var big := rng.randf_range(0.14, 0.42)
		if not t.inside(c, 40.0) or t.place_at(c) != "" or clear.call(c):
			continue
		var nrm := t.normal(c.x, c.y, 2.0)
		var road := t.road_distance(c)
		if roll > (1.0 if road < 7.0 else clampf(0.3 + (1.0 - nrm.y) * 7.0, 0.0, 1.0)):
			continue
		for i in n:
			var a := rng.randf() * TAU
			var p := c + Vector2(cos(a), sin(a)) * spread * sqrt(rng.randf())
			var s := big * lerpf(1.0, 0.25, sqrt(float(i) / n)) * rng.randf_range(0.7, 1.3)
			var size := Vector3(s * rng.randf_range(1.0, 1.6), s * rng.randf_range(0.7, 1.2), s * rng.randf_range(0.8, 1.3))
			var turn := rng.randf() * TAU
			if t.road_distance(p) < RojanTerrain.ROAD_HALF + 0.4 or RojanTrails.distance(p, 8.0) < 1.3 or t.river_distance(p) < 4.0:
				continue
			var up := Basis(Quaternion(Vector3.UP, Vector3.UP.lerp(nrm, 0.8).normalized()))
			out.append(Transform3D(up * Basis(Vector3.UP, turn) * Basis.from_scale(size), Vector3(p.x, drawn_height(t, p, seen) + size.y * 0.1, p.y) - centre))
	return out


## The ground as it is drawn and walked on at `p`: flat between the
## NEAR_STEP grid's points, up to 10 cm off RojanTerrain.height, which would
## bury a small stone or leave it in the air. `seen` keeps the grid's heights.
static func drawn_height(t: RojanTerrain, p: Vector2, seen: Dictionary) -> float:
	const STEP := RojanChunks.NEAR_STEP
	var g := Vector2i(floori(p.x / STEP), floori(p.y / STEP))
	var h := PackedFloat32Array()
	for o: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]:
		var k := g + o
		if not seen.has(k):
			seen[k] = t.height(k.x * STEP, k.y * STEP)
		h.append(seen[k])
	var f := p / STEP - Vector2(g)
	return lerpf(lerpf(h[0], h[1], f.x), lerpf(h[2], h[3], f.x), f.y)


static func batch(list: Array[Transform3D]) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh()
	mm.instance_count = list.size()
	for i in list.size():
		mm.set_instance_transform(i, list[i])
	var mi := MultiMeshInstance3D.new()
	mi.name = "Stones"
	mi.multimesh = mm
	mi.visibility_range_end = SEEN + RojanScatter.CELL * 0.71
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


## Every solid thing of a cell on one body: `solids` are [kind, size, transform].
static func body(solids: Array) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	for s: Array in solids:
		var cs := CollisionShape3D.new()
		var size: Vector3 = s[1]
		if s[0] == "rock":
			var cyl := CylinderShape3D.new()
			cyl.radius = size.x
			cyl.height = size.y
			cs.shape = cyl
		else:
			var box := BoxShape3D.new()
			box.size = size
			cs.shape = box
		cs.transform = s[2]
		body.add_child(cs)
	return body
