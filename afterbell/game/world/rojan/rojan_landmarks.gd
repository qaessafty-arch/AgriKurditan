class_name RojanLandmarks
extends Node3D
## What a traveller finds in the open land between the villages: wells by the
## roads, folds and shade at the shepherds' camps, and groups of big stones on
## the high ground to steer by. All from parts and scans the map already has,
## and placed last with a seed of their own, so nothing else on it moves. The
## stones are weathered rock and claim to be nothing more.

const WELLS := 6
const STONES := 7
const APART := 320.0            ## m between two of a kind
const ROCKS := ["rock_09"]      ## the others are piles once they are set on end
const ROCK := "res://assets/rojan/rocks/%s/%s_game.res"

var spots: Array = []           ## [kind, Vector2], for the map
var _s: RojanSettlements
var _rng := RandomNumberGenerator.new()


static func build(s: RojanSettlements, camps: Array) -> RojanLandmarks:
	var l := RojanLandmarks.new()
	l.name = "Landmarks"
	l._s = s
	l._rng.seed = hash("rojan_landmarks")
	s.add_child(l)
	for c: Array in camps:
		l._camp(c[0], c[1])
	l._wells()
	l._stones()
	return l


## Looks for a place `fits` likes, away from its own kind.
func _find(kind: String, tries: int, r: float, fits: Callable, reach := 1720.0, apart := 150.0) -> Vector2:
	for i in tries:
		var p := Vector2(_rng.randf_range(-reach, reach), _rng.randf_range(-reach, reach))
		if (kind == "well" and _s.terrain.road_distance(p) > 26.0) or not _s._wild_ok(p, r, reach - 20.0, apart) or RojanForest.weight(p) > 0.05:
			continue
		if spots.any(func(o: Array) -> bool: return (o[1] as Vector2).distance_to(p) < (APART if o[0] == kind else 90.0)):
			continue
		if fits.call(p):
			return p
	return Vector2.INF


func _thing(kind: String, p: Vector2, turn: float) -> void:
	add_child(HomesteadThings.make({"kind": kind, "at": p, "turn": turn, "done": 9, "seed": hash("%s %d %d" % [kind, roundi(p.x), roundi(p.y)])}, _s.terrain.height))


## A fold for the flock and a cloth on poles for its shepherd, where the ground by
## the camp's hut allows them.
func _camp(hut: Vector2, fire: Vector2) -> void:
	if not RojanTerrain.PLACES.values().any(func(pl: Dictionary) -> bool: return hut.distance_to(pl.at) < float(pl.radius)):
		spots.append(["camp", hut])      # (a named place has its own mark)
	for part: Array in [["fold", 14.0, 7.5], ["arbour", 8.5, 3.6]]:
		for i in 16:
			var p := hut + Vector2.from_angle(TAU * i / 16.0 + _rng.randf() * 0.2) * float(part[1])
			if p.distance_to(fire) < float(part[2]) + 2.0 or not _s.is_free(p, part[2]) or _s._slope(p) > 0.02:
				continue
			_thing(part[0], p, RojanSettlements._face(p, fire))
			_s.clear.append([p, float(part[2])])
			break


## By a road, some steps off it: where people and flocks pass.
func _wells() -> void:
	for i in WELLS:
		var by_road := func(q: Vector2) -> bool: return _s.terrain.road_distance(q) < 26.0 and _s._slope(q) < 0.02
		var p := _find("well", 6000, 5.0, by_road)
		if p == Vector2.INF:   # the first country's roads are settled now (F115): out on the new ones
			p = _find("well", 9000, 5.0, by_road, 2720.0, 70.0)
		if p == Vector2.INF:
			return
		_thing("well", p, _rng.randf() * TAU)
		_s.clear.append([p, 3.4])
		spots.append(["well", p])


## Three to five tall stones on a rise, leaning as the ground has let them.
func _stones() -> void:
	for i in STONES:
		var p := _find("stones", 900, 8.0, func(q: Vector2) -> bool: return _s._slope(q) < 0.06 and _rise(q) > 3.0)
		if p == Vector2.INF:
			return
		var n := _rng.randi_range(3, 5)
		var from := _rng.randf() * TAU
		for k in n:
			var at := p + (Vector2.ZERO if k == 0 else Vector2.from_angle(from + TAU * k / (n - 1.0)) * _rng.randf_range(2.6, 5.2))
			_stone(at, _rng.randf_range(2.6, 3.6) if k == 0 else _rng.randf_range(1.0, 2.3), ROCKS[(i + k) % ROCKS.size()])
		_s.clear.append([p, 7.0])
		spots.append(["stones", p])


## How far q stands above the land 90 m round it.
func _rise(q: Vector2) -> float:
	var sum := 0.0
	for k in 6:
		var o := q + Vector2.from_angle(TAU * k / 6.0) * 90.0
		sum += _s.terrain.height(o.x, o.y)
	return _s.terrain.height(q.x, q.y) - sum / 6.0


## A scanned rock set on end, `high` metres out of the ground and a fifth in it.
func _stone(p: Vector2, high: float, asset: String) -> void:
	var m: Mesh = RojanPreload.fetch(ROCK % [asset, asset])
	var a := m.get_aabb()
	var long := a.get_longest_axis_index()
	# its longest side up
	var up := Basis.IDENTITY if long == 1 else Basis(Vector3.BACK, PI * 0.5) if long == 0 else Basis(Vector3.RIGHT, PI * 0.5)
	var scl := high * 1.2 / a.size[long]
	# no two alike from the one scan: broader, thinner, and either end up
	var broad := Vector3.ONE
	for k in 3:
		if k != long:
			broad[k] = _rng.randf_range(0.7, 1.25)
	if _rng.randf() < 0.5:
		up = Basis(Vector3.RIGHT, PI) * up
	var lean := Basis(Vector3(_rng.randf() - 0.5, 0, _rng.randf() - 0.5).normalized(), _rng.randf_range(0.02, 0.17))
	var b := lean * Basis(Vector3.UP, _rng.randf() * TAU) * up
	var mi := MeshInstance3D.new()
	mi.name = "Stone"
	mi.mesh = m
	mi.transform = Transform3D(b * Basis.from_scale(broad * scl), Vector3(p.x, _s.terrain.height(p.x, p.y) + high * 0.38, p.y)) * Transform3D(Basis.IDENTITY, -a.get_center())
	mi.material_override = _weathered(m, asset)
	mi.visibility_range_end = Settings.phone_value(320.0, 700.0)
	mi.set_meta(&"high", high)
	add_child(mi)
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	cs.shape = m.create_convex_shape(true, true)
	body.add_child(cs)
	mi.add_child(body)


## The scan's own stone, photographed in a red desert, under this land's grey.
static var _greys := {}
static func _weathered(m: Mesh, asset: String) -> Material:
	if not _greys.has(asset):
		var mat := m.surface_get_material(0).duplicate() as BaseMaterial3D
		mat.albedo_color = Color(0.78, 0.86, 0.95)
		mat.roughness = 1.0
		mat.roughness_texture = null
		mat.metallic_texture = null
		mat.metallic = 0.0
		mat.metallic_specular = 0.25
		_greys[asset] = mat
	return _greys[asset]


## The meshes these need, for the loading screen (RojanPreload).
static func paths() -> Array:
	return ROCKS.map(func(r: String) -> String: return ROCK % [r, r])
