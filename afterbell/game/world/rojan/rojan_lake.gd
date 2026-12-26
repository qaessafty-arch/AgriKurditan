class_name RojanLake
extends Node3D
## The Long Lake: the wide water in the south of the map (F77). Its shape is
## a function, like the land it lies in, so every device has the same shore:
## a basin with bays and points, a shelving beach, deep water in the middle
## and one small island. RojanTerrain asks `shape` for the ground; this node
## draws the water and makes it swimmable. RojanShore builds on its banks.

const AT := Vector2(-120.0, 900.0)
const WIDE := 150.0            ## metres to the shore, before the bays
const MOST := 206.0            ## the shore is never further out than this
const BANK := 115.0            ## the land is eased into the lake over this
const DEEP := 7.5              ## metres of water in the middle
const SHELF := 62.0            ## metres from the shore to the deep water
const ISLAND := Vector2(-78.0, 872.0)
const ISLAND_R := 17.0
const ISLAND_HIGH := 3.0       ## above the water
const RIM := 1.1               ## the beach's top stands this far above it
const DRAWN := 6.0             ## the water is drawn this far under the beach

var terrain: RojanTerrain
var volumes: Array[WaterVolume] = []


## Metres from the middle to the shore in the direction of p.
static func shore(p: Vector2) -> float:
	var a := (p - AT).angle()
	return WIDE * (1.0 + 0.15 * sin(a * 2.0 + 0.7) + 0.09 * sin(a * 3.0 + 2.1) + 0.045 * sin(a * 5.0 + 0.4) + 0.02 * sin(a * 9.0))


## Metres from p to the water's edge; below 0 in the lake.
static func off(p: Vector2) -> float:
	var d := p.distance_to(AT)
	if d > MOST + BANK * 4.0:
		return d - MOST
	var out := d - shore(p)
	if out < 0.0:
		out = maxf(out, ISLAND_R - p.distance_to(ISLAND))
	return out


## The surface: a little under the lowest of the land round the shore, so
## the lake lies in the ground and never stands above it.
static func level_in(natural: Callable) -> float:
	var hs: Array[float] = []
	for i in 72:
		var dir := Vector2.from_angle(TAU * i / 72.0)
		var q := AT + dir * (shore(AT + dir) + 30.0)
		hs.append(float(natural.call(q.x, q.y)))
	hs.sort()
	return hs[14] - 0.8


## The ground at p, given the land's own height there.
static func shape(h: float, p: Vector2, level: float) -> float:
	if p.distance_squared_to(AT) > (MOST + BANK) * (MOST + BANK):
		return h
	var t := p.distance_to(AT) - shore(p)
	if t >= BANK:
		return h
	if t >= 0.0:
		# a beach, then the land as it was; low land is banked up to hold the water
		var beach := level + RIM * smoothstep(0.0, 16.0, t) + 0.035 * t
		return lerpf(beach, maxf(h, minf(beach, level + RIM)), smoothstep(8.0, BANK, t))
	var bed := level - DEEP * smoothstep(0.0, SHELF, -t) - 0.05 * minf(-t, 6.0)
	var di := p.distance_to(ISLAND)
	if di < ISLAND_R + 30.0:
		var isle := level + ISLAND_HIGH * (1.0 - smoothstep(2.0, ISLAND_R, di)) - 0.3 * maxf(0.0, di - ISLAND_R)
		bed = maxf(bed, isle)
	return bed


func build(t: RojanTerrain, water: Material) -> RojanLake:
	terrain = t
	name = "LongLake"
	_surface(water)
	_swimmable(AT, MOST + 4.0, DEEP + 1.5, t.lake2_level)
	# the river's own lake is over a head deep too
	_swimmable(t.lake_at, RojanTerrain.LAKE_RADIUS + 12.0, 3.2, t.lake_level)
	return self


## Rings from the middle to just under the beach, the shore's own shape.
func _surface(water: Material) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 96
	var rings := 22
	var y := terrain.lake2_level
	for r in rings + 1:
		# closer rings at the edge, where the colour changes
		var k := 1.0 - pow(1.0 - float(r) / rings, 1.7)
		for i in n + 1:
			var dir := Vector2.from_angle(TAU * i / n)
			var q := AT + dir * (shore(AT + dir) + DRAWN) * k
			st.set_uv(q)
			st.set_normal(Vector3.UP)
			st.set_color(Color(clampf((y - terrain.height(q.x, q.y)) / RojanRiver.DEEP, 0.0, 1.0), 0.0, 1.0))
			st.add_vertex(Vector3(q.x, y, q.y))
	for r in rings:
		for i in n:
			var a := r * (n + 1) + i
			var b := a + n + 1
			for v: int in [a, b, a + 1, a + 1, b, b + 1]:
				st.add_index(v)
	st.generate_tangents()
	var mi := MeshInstance3D.new()
	mi.name = "Water"
	mi.mesh = st.commit()
	mi.material_override = water
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 2600.0
	add_child(mi)


## The player swims where the water is chest deep. A round volume: outside
## the shore the ground stands above the surface, so it wets nobody there.
func _swimmable(at: Vector2, r: float, deep: float, level: float) -> void:
	var w := WaterVolume.make(Vector3(at.x, level - deep * 0.5, at.y), Vector3(r * 2.0, deep, r * 2.0), false)
	var round := CylinderShape3D.new()
	round.radius = r
	round.height = deep
	(w.get_child(0) as CollisionShape3D).shape = round
	add_child(w)
	volumes.append(w)
