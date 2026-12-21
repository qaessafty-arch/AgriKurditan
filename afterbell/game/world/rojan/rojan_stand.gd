class_name RojanStand
extends RefCounted
## Plants RojanForest's closed stands into one of RojanTrees' cells. Kept
## apart from RojanTrees, which streams the cells and draws them; this
## decides where each tree and bush of a stand goes. It runs on a worker
## thread (RojanTrees._compute): it reads the terrain and the forest's
## rules and writes only into what it is given.


## The closed stands (RojanForest) in this cell: one candidate tree per
## SQUARE-metre square of the map, at a spot and with a priority from the
## square's own hash; a living candidate (the stand's weight and the
## density let it, the ground fits) is kept unless a living neighbour
## within SPACING has a higher priority. That depends on the squares only,
## not on the cell, so trunks keep SPACING apart across cell borders too,
## and a far crown stands where the full tree will. Glades open the stand
## here and there, species gather in groves, trees grow larger towards the
## heart, and bushes crowd the margin (RojanForest's composition rules).
## Far cells leave out saplings and bushes.
static func fill(t: RojanTrees, rng: RandomNumberGenerator, origin: Vector2, centre: Vector3, mode: String, per: Dictionary, spots: PackedVector3Array) -> void:
	var cand := {}
	var n := int(RojanTrees.CELL / RojanTrees.SQUARE)
	var g0 := Vector2i(floori(origin.x / RojanTrees.SQUARE), floori(origin.y / RojanTrees.SQUARE))
	var found := 0
	for gx in n:
		for gz in n:
			var g := g0 + Vector2i(gx, gz)
			var me: Array = candidate(t, cand, g)
			if me.is_empty() or found >= RojanTrees.FOREST_CAP:
				continue
			var beaten := false
			for dx in range(-2, 3):
				for dz in range(-2, 3):
					if (dx != 0 or dz != 0) and not beaten:
						var o: Array = candidate(t, cand, g + Vector2i(dx, dz))
						beaten = not o.is_empty() and float(o[1]) > float(me[1]) and (o[0] as Vector2).distance_to(me[0]) < RojanTrees.SPACING
			if beaten:
				continue
			found += 1
			var p: Vector2 = me[0]
			var h := t.terrain.height(p.x, p.y)
			var w := RojanForest.weight(p)
			var kind := RojanForest.species(w, h, t.terrain.river_distance(p), float(me[2]), RojanForest.grove(p))
			var at := Vector3(p.x, h - 0.15, p.y)
			spots.append(at)
			if mode == "far" and kind == "sapling":
				continue
			var sc := RojanForest.tree_scale(w, float(me[4]), float(me[1]))
			var xf := Transform3D(Basis(Vector3.UP, float(me[3])).scaled(Vector3.ONE * sc), at - centre)
			t._plant(per, kind, int(me[5]) % t.forest_variants, xf)
	if mode == "far":
		return
	for k in int(RojanTrees.BUSH_TRIES * t.density):
		var p := origin + Vector2(rng.randf(), rng.randf()) * RojanTrees.CELL
		var roll := rng.randf()
		var v := rng.randi() % t.variants
		var sc := rng.randf_range(0.8, 1.5)
		var yaw := rng.randf() * TAU
		if roll > RojanForest.bush_chance(RojanForest.weight(p) * RojanForest.glade_keep(p)) or not t._open(p):
			continue
		var h := t.terrain.height(p.x, p.y)
		if not RojanForest.ground_fits(1.0 - t.terrain.normal(p.x, p.y, 3.0).y, h, t.terrain.river_distance(p)):
			continue
		t._plant(per, "bush", v % t.forest_variants, Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * sc), Vector3(p.x, h - 0.1, p.y) - centre))


## Square g's living candidate as [spot, priority, species roll, yaw,
## scale, variant], or [] when it holds no tree. Cached in `cache`.
static func candidate(t: RojanTrees, cache: Dictionary, g: Vector2i) -> Array:
	if cache.has(g):
		return cache[g]
	var out: Array = []
	var hs := hash(Vector3i(g.x, g.y, t.terrain.seed + 23))
	var r := RandomNumberGenerator.new()
	r.seed = hs
	var p := (Vector2(g) + Vector2(r.randf(), r.randf())) * RojanTrees.SQUARE
	var roll := r.randf()
	var w := RojanForest.weight(p) * RojanForest.glade_keep(p)
	if roll < w * minf(1.25 * t.density, 1.0) and t._open(p):
		var h := t.terrain.height(p.x, p.y)
		if RojanForest.ground_fits(1.0 - t.terrain.normal(p.x, p.y, 3.0).y, h, t.terrain.river_distance(p)):
			out = [p, r.randf(), r.randf(), r.randf() * TAU, r.randf_range(0.95, 1.4), r.randi()]
	cache[g] = out
	return out
