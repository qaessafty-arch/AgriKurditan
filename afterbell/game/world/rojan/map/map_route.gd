class_name MapRoute
extends RefCounted
## The way to a place along the roads that are really there (F78): over open
## ground to a road, along it, and off it again; or straight, when the roads
## are no help. No path round cliffs is promised off the roads.

const JOIN := 60.0              ## roads whose ends are this near are joined
const STEP := 50.0
const OFF_ROAD := 1.7           ## a metre over open ground counts as this many

var _a := AStar2D.new()


func _init() -> void:
	var ids := {}
	for road: Array in RojanTerrain.ROADS:
		var last := -1
		var pts := road.map(func(q: Variant) -> Vector2: return RojanTerrain.PLACES[q].at if q is String else q)
		for i in pts.size():
			var parts := 1 if i == 0 else maxi(1, ceili((pts[i] as Vector2).distance_to(pts[i - 1]) / STEP))
			for k in range(1, parts + 1):
				var p: Vector2 = pts[i] if i == 0 else (pts[i - 1] as Vector2).lerp(pts[i], float(k) / parts)
				var key := Vector2i(p.round())
				if not ids.has(key):
					ids[key] = _a.get_point_count()
					_a.add_point(ids[key], p)
				if last >= 0 and last != ids[key]:
					_a.connect_points(last, ids[key])
				last = ids[key]
	for road: Array in RojanTerrain.ROADS:
		for e: Variant in [road[0], road[-1]]:
			var p: Vector2 = RojanTerrain.PLACES[e].at if e is String else e
			var me: int = ids[Vector2i(p.round())]
			for o in _a.get_point_ids():
				if o != me and not _a.are_points_connected(me, o) and _a.get_point_position(o).distance_to(p) < JOIN:
					_a.connect_points(me, o)


## The way from a to b, both ends included.
func find(a: Vector2, b: Vector2) -> PackedVector2Array:
	var straight := PackedVector2Array([a, b])
	var ia := _a.get_closest_point(a)
	var ib := _a.get_closest_point(b)
	if ia < 0 or ia == ib:
		return straight
	var on := _a.get_point_path(ia, ib)
	if on.is_empty():
		return straight
	var cost := length(on) + (a.distance_to(on[0]) + b.distance_to(on[-1])) * OFF_ROAD
	if cost > a.distance_to(b) * OFF_ROAD:
		return straight
	var out := PackedVector2Array([a])
	out.append_array(on)
	out.append(b)
	return out


static func length(way: PackedVector2Array) -> float:
	var l := 0.0
	for i in range(1, way.size()):
		l += way[i].distance_to(way[i - 1])
	return l
