class_name HomesteadThings
extends RefCounted
## What stands on the player's own land (F71), made from the villages' own
## parts: RojanHouse for houses in the way of Pasture Hamlet, RojanBuilder and
## RojanWares for timber, stone and small things, and photo-scanned tools and
## baskets. Every thing has a look for each turn of work: pegs and string,
## rising walls with scaffolding, then the whole.
##
## `make` returns a node standing in the world. Its meta: "door", "gate" as
## RojanHouse gives them, and "use", where the player works on it (local).

const REGION := "pasture_hamlet"
const SCAN := "res://assets/rojan/props/%s/%s_game.res"
const ROPE := Color("8c7a58")
const HAY := [Color("8f7442"), Color("a3874f"), Color("745c34")]
const WITHY := [Color("5d4a35"), Color("6b563e"), Color("4d3e2e")]
const KIND := {"house": ["stone", "hall", 2.75], "clay_house": ["plaster", "hall", 2.75], "family_house": ["stone", "two_room", 2.95], "yard_house": ["stone", "yard", 2.95]}

static var _table: BaseMaterial3D


## The thing `t` ({kind, at, turn, done, seed}); `height` gives the ground.
static func make(t: Dictionary, height: Callable) -> Node3D:
	var size: Vector2 = HomesteadRules.BUILDS[t.kind].size
	var at: Vector2 = t.at
	var base: float = height.call(at.x, at.y)
	var level: bool = t.kind in HomesteadRules.HOUSES or t.kind == "stable"
	if level:   # its sill is at the highest ground under it, as in the villages
		for c in HomesteadRules.corners("stable" if t.kind == "stable" else "house" if t.kind == "yard_house" else t.kind, at, t.turn):
			base = maxf(base, height.call(c.x, c.y))
	var xf := Transform3D(Basis(Vector3.UP, t.turn), Vector3(at.x, base, at.y))
	# the ground under a point of the thing's own space
	var g := func(x: float, z: float) -> float:
		var w := xf * Vector3(x, 0.0, z)
		return float(height.call(w.x, w.z)) - base
	var rng := RandomNumberGenerator.new()
	rng.seed = int(t.seed)
	var whole: bool = int(t.done) >= int(HomesteadRules.BUILDS[t.kind].work)
	var node: Node3D
	if not whole:
		node = _site(t.kind, size, float(t.done) / float(HomesteadRules.BUILDS[t.kind].work), g, rng)
	else:
		match t.kind:
			"stable": node = _stable(size, g, rng)
			"fold": node = _fold(size, g, rng)
			"well": node = _well(g, rng)
			"field": node = HomesteadField.new().lay(size, g, rng)
			"arbour": node = _arbour(size, g, rng)
			"wall": node = _wall(size, g, rng)
			"gate", "fence", "path", "lamp", "fire", "bench", "table", "woodpile": node = HomesteadYard.make(t.kind, size, g, rng)
			_: node = _house(t.kind, size, g, rng, int(t.seed))
	node.name = str(t.kind).to_pascal_case()
	node.transform = xf
	return node


## A scanned thing on the ground of a thing's own space.
static func scan(root: Node3D, asset: String, at: Vector3, yaw := 0.0, tilt := Vector2.ZERO, seen := 55.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = asset
	var m: Mesh = RojanPreload.fetch(SCAN % [asset, asset])
	mi.mesh = RojanLite.quarter(m) if seen < 30.0 or Settings.phone_value(true, false) else m   # a hand's size: a quarter of its detail is all there is to see
	mi.basis = Basis.from_euler(Vector3(tilt.x, yaw, tilt.y))
	mi.position = at - mi.basis * Vector3(0, m.get_aabb().position.y, 0)
	mi.visibility_range_end = float(Settings.phone_value(seen * 0.5, seen))
	if Settings.phone_value(true, false):
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)
	return mi


static func _show(root: Node3D, mesh: Mesh, seen := 500.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = "Built"
	mi.mesh = mesh
	mi.visibility_range_end = seen
	root.add_child(mi)
	return mi


## One body for all of a thing's solids: [centre, size, turn].
static func _solid(root: Node3D, boxes: Array) -> void:
	var body := StaticBody3D.new()
	body.name = "Body"
	for s: Array in boxes:
		var cs := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = s[1]
		cs.shape = shape
		cs.position = s[0]
		cs.rotation.y = s[2] if s.size() > 2 else 0.0
		body.add_child(cs)
	root.add_child(body)


# --- being built --------------------------------------------------------------------

static func _site(kind: String, size: Vector2, part: float, g: Callable, rng: RandomNumberGenerator) -> Node3D:
	var root := Node3D.new()
	var w := RojanWares.new(rng.randi())
	var b := w.wood
	var h := size * 0.5
	var posts: Array[Vector3] = []
	for c: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		posts.append(Vector3(c.x * h.x, g.call(c.x * h.x, c.y * h.y), c.y * h.y))
	# pegs and string round where it will stand
	for i in 4:
		b.box("wood", posts[i] + Vector3.UP * 0.2, Vector3(0.05, 0.62, 0.05), rng.randf())
		w._bar(posts[i] + Vector3.UP * 0.4, posts[(i + 1) % 4] + Vector3.UP * 0.4, 0.006, ROPE)
	var solids := []
	if kind in HomesteadRules.HOUSES or kind == "stable":
		_heaps(w, h, g, rng)
		if part > 0.0:
			_rising(b, w, size, part, kind == "stable", g, rng, solids)
		# the work table, clear of the door
		var tx := h.x + 1.25
		var tz := h.y * 0.35
		var ty: float = g.call(tx, tz)
		var table := scan(root, "wooden_table_02", Vector3(tx, ty, tz), PI * 0.5)
		if _table == null:   # photographed fresh and orange; this one has stood outside
			_table = table.mesh.surface_get_material(0).duplicate()
			_table.albedo_color = Color(0.62, 0.72, 0.85)
		table.material_override = _table
		scan(root, "handsaw_wood", Vector3(tx - 0.05, ty + 0.8, tz + 0.12), 0.5, Vector2(0.0, PI * 0.5))
		scan(root, "wooden_hammer_01", Vector3(tx + 0.12, ty + 0.8, tz - 0.25), 1.2, Vector2(PI * 0.5, 0.0))
		scan(root, "rusted_spade_01", Vector3(tx + 0.42, ty, tz + 0.45), 0.3, Vector2(0.0, 0.42))
		scan(root, "wicker_basket_02", Vector3(tx, ty, tz - 1.0), 0.8)
		solids.append([Vector3(tx, ty + 0.4, tz), Vector3(0.72, 0.8, 1.14)])
	elif part > 0.0:
		_heaps(w, h, g, rng)
	root.add_child(w.node("Site"))
	if not solids.is_empty():
		_solid(root, solids)
	root.set_meta("use", Vector3(0.0, g.call(0.0, h.y + 0.6), h.y + 0.6))
	return root


## A heap of stones and squared beams on trestles beside the site.
static func _heaps(w: RojanWares, h: Vector2, g: Callable, rng: RandomNumberGenerator) -> void:
	var x := -h.x - 1.5
	for i in 34:
		var r := sqrt(rng.randf()) * 0.95
		var a := rng.randf() * TAU
		var p := Vector2(x + cos(a) * r, sin(a) * r * 1.2 - h.y * 0.35)
		var s := rng.randf_range(0.2, 0.36)
		w.wood.box("stone", Vector3(p.x, float(g.call(p.x, p.y)) + (1.0 - r) * 0.42 + s * 0.2, p.y), Vector3(s, s * 0.62, s * rng.randf_range(0.7, 1.2)), rng.randf() * TAU)
	for k in 3:
		for i in 4 - k:
			var z := h.y * 0.25 + (i + k * 0.5) * 0.21
			w.wood.box("wood", Vector3(x, float(g.call(x, z)) + 0.17 + k * 0.17, z), Vector3(rng.randf_range(2.4, 2.9), 0.15, 0.17), rng.randf_range(-0.03, 0.03))
	for s: float in [-0.8, 0.8]:
		w.wood.box("wood", Vector3(x + s, float(g.call(x + s, h.y * 0.25 + 0.3)) + 0.03, h.y * 0.25 + 0.3), Vector3(0.12, 0.12, 0.95))


## Walls up to `part` of their height, their tops still stepped, the doorway
## open in front, and a scaffold along two sides.
static func _rising(b: RojanBuilder, w: RojanWares, size: Vector2, part: float, open: bool, g: Callable, rng: RandomNumberGenerator, solids: Array) -> void:
	const THICK := RojanHouse.WALL
	var top := 2.75 * part
	var h := size * 0.5
	var runs := [[Vector2(-h.x, -h.y + THICK * 0.5), Vector2(h.x, -h.y + THICK * 0.5)], [Vector2(-h.x + THICK * 0.5, -h.y + THICK), Vector2(-h.x + THICK * 0.5, h.y)],
		[Vector2(h.x - THICK * 0.5, -h.y + THICK), Vector2(h.x - THICK * 0.5, h.y)]]
	if not open:
		runs.append([Vector2(-h.x + THICK, h.y - THICK * 0.5), Vector2(-0.6, h.y - THICK * 0.5)])
		runs.append([Vector2(0.6, h.y - THICK * 0.5), Vector2(h.x - THICK, h.y - THICK * 0.5)])
	for r: Array in runs:
		var a: Vector2 = r[0]
		var to: Vector2 = r[1]
		var n := maxi(1, roundi(a.distance_to(to) / 0.62))
		var along := absf(to.x - a.x) > absf(to.y - a.y)
		var each := a.distance_to(to) / n
		for i in n:
			var p := a.lerp(to, (i + 0.5) / n)
			var up := top + (rng.randi_range(-1, 1) * 0.2 if part < 0.99 else 0.0)
			b.box("stone", Vector3(p.x, (up - RojanHouse.PLINTH) * 0.5, p.y), Vector3(each if along else THICK, up + RojanHouse.PLINTH, THICK if along else each))
		var mid := (a + to) * 0.5
		var long := a.distance_to(to)
		solids.append([Vector3(mid.x, (top - 1.0) * 0.5, mid.y), Vector3(long if along else THICK, top + 1.0, THICK if along else long)])
	# the scaffold: poles, ledgers and planks, tied with rope
	for side: int in [-1, 1]:
		var x := side * (h.x + 0.75)
		for k in 3:
			var z := lerpf(-h.y, h.y * 0.1, k / 2.0)
			var y: float = g.call(x, z)
			b.box("wood", Vector3(x, y + 1.5, z), Vector3(0.09, 3.2, 0.09), rng.randf() * 0.3)
			b.box("wood", Vector3(x - side * 0.4, 1.15, z), Vector3(0.95, 0.07, 0.07))
			w.turned(Vector3(x, 1.1, z), [[0.062, 0.0], [0.066, 0.05], [0.062, 0.1]], ROPE, 6)
		for k in 2:
			b.box("wood", Vector3(x - side * (0.22 + k * 0.26), 1.21, -h.y * 0.45), Vector3(0.24, 0.045, h.y * 1.35), rng.randf_range(-0.015, 0.015))


# --- the houses ------------------------------------------------------------------------

static func _house(kind: String, size: Vector2, g: Callable, rng: RandomNumberGenerator, seed_value: int) -> Node3D:
	var spec: Array = KIND[kind]
	var style := RojanRegions.style(REGION).duplicate()
	style["rug_key"] = RojanSurfaces.rug(REGION, RojanRegions.of(REGION).rug)
	var hs := RojanHouse.build(spec[0], size.x, size.y, spec[2], seed_value, spec[1], style)
	var door: Vector3 = hs.get_meta("door")
	var side := -1.0 if door.x > 0.0 else 1.0
	# beside the door: a stool, a basket of pomegranates, a jug and the broom
	var z := size.y * 0.5 + 0.55
	var x := door.x + side * 1.35
	var y := func(px: float, pz: float) -> float: return g.call(px, pz)
	scan(hs, "wooden_stool_01", Vector3(x, y.call(x, z), z), rng.randf() * TAU)
	var bx := x + side * 0.75
	scan(hs, "wicker_basket_01", Vector3(bx, y.call(bx, z), z), rng.randf() * TAU)
	for i in 5:
		var q := Vector2.from_angle(TAU * i / 5.0) * 0.085
		scan(hs, "food_pomegranate_01", Vector3(bx + q.x, float(y.call(bx, z)) + 0.05, z + q.y), rng.randf() * TAU, Vector2.ZERO, 26.0)
	scan(hs, "jug_01", Vector3(x - side * 0.1, float(y.call(x, z)) + 0.437, z), rng.randf() * TAU, Vector2.ZERO, 26.0)
	scan(hs, "wooden_broom", Vector3(door.x - side * 0.95, y.call(door.x - side * 0.95, z), z - 0.16), 0.0, Vector2(-0.2, 0.0))
	hs.set_meta("use", door + Vector3(0.0, 0.0, -1.6))
	if hs.has_meta("gate"):
		var gate: Vector3 = hs.get_meta("gate")
		_steps(hs, Vector2(gate.x, gate.z + 0.3), 1.5, g, rng)
	else:
		_steps(hs, Vector2(door.x, size.y * 0.5 + 0.6), 1.3, g, rng)
	return hs


## Where the ground falls away before a door: broad stone steps down to it.
static func _steps(root: Node3D, at: Vector2, wide: float, g: Callable, rng: RandomNumberGenerator) -> void:
	const RISE := 0.2
	const TREAD := 0.36
	if float(g.call(at.x, at.y)) > -RISE * 1.2:
		return
	var b := RojanBuilder.new()
	b.tints = {"stone": RojanRegions.of(REGION).wall}
	var solids := []
	for i in 14:
		var top := -RISE * (i + 0.6)
		var z := at.y + TREAD * (i + 0.5)
		var ground: float = g.call(at.x, z)
		if ground > top:
			break
		var size := Vector3(wide + 0.1 * i + rng.randf_range(-0.05, 0.05), top - ground + 0.5, TREAD + 0.06)
		b.box("stone", Vector3(at.x, top - size.y * 0.5, z), size, rng.randf_range(-0.02, 0.02))
		solids.append([Vector3(at.x, top - size.y * 0.5, z), size])
	if solids.is_empty():
		return
	_show(root, b.mesh(), 200.0)
	_solid(root, solids)


# --- the farm --------------------------------------------------------------------------------

## Three stone walls, a front open between posts with braced heads, an earth
## roof on round beams, a manger full of hay along the back.
static func _stable(size: Vector2, g: Callable, rng: RandomNumberGenerator) -> Node3D:
	const THICK := RojanHouse.WALL
	const H := 2.65
	var root := Node3D.new()
	var w := RojanWares.new(rng.randi())
	var b := w.wood
	b.eaves = H
	b.tints = {"stone": RojanRegions.of(REGION).wall}
	var h := size * 0.5
	var solids := []
	for r: Array in [[Vector3(0, 0, -h.y + THICK * 0.5), Vector2(size.x, THICK)], [Vector3(-h.x + THICK * 0.5, 0, THICK * 0.5), Vector2(THICK, size.y - THICK)], [Vector3(h.x - THICK * 0.5, 0, THICK * 0.5), Vector2(THICK, size.y - THICK)]]:
		var c: Vector3 = r[0]
		var s: Vector2 = r[1]
		b.box("stone", c + Vector3.UP * (H - RojanHouse.PLINTH) * 0.5, Vector3(s.x, H + RojanHouse.PLINTH, s.y))
		solids.append([c + Vector3.UP * (H - 1.0) * 0.5, Vector3(s.x, H + 1.0, s.y)])
	# the front: posts on stones, a beam, braces
	var n := 4
	var fz := h.y - 0.2
	for i in n:
		var x := lerpf(-h.x + THICK + 0.15, h.x - THICK - 0.15, i / float(n - 1))
		b.box("stone", Vector3(x, 0.02, fz), Vector3(0.4, 0.3, 0.4), rng.randf_range(-0.2, 0.2))
		b.box("wood", Vector3(x, H * 0.5, fz), Vector3(0.17, H - 0.2, 0.17), rng.randf_range(-0.08, 0.08))
		solids.append([Vector3(x, H * 0.5, fz), Vector3(0.22, H, 0.22)])
		for s: float in [-1.0, 1.0]:
			if (i == 0 and s < 0.0) or (i == n - 1 and s > 0.0):
				continue
			w._bar(Vector3(x, H - 0.75, fz), Vector3(x + s * 0.5, H - 0.16, fz), 0.05, WITHY[0])
	b.box("wood", Vector3(0, H - 0.08, fz), Vector3(size.x - 0.2, 0.2, 0.2))
	b.box("floor", Vector3(0, 0.02, 0.1), Vector3(size.x - THICK * 2.0, 0.08, size.y - THICK))
	solids.append([Vector3(0, 0.02, 0.1), Vector3(size.x - THICK * 2.0, 0.08, size.y - THICK)])
	# round beams front to back, a layer of brush, then the rolled earth
	for i in int(size.x / 0.62):
		var x := -h.x + 0.35 + i * 0.62
		w._bar(Vector3(x, H + 0.08, -h.y), Vector3(x + rng.randf_range(-0.05, 0.05), H + 0.08, h.y + 0.42), rng.randf_range(0.065, 0.09), WITHY[i % 3])
	b.box("wood", Vector3(0, H + 0.19, 0.1), Vector3(size.x + 0.3, 0.05, size.y + 0.5))
	b.box("roof", Vector3(0, H + 0.36, 0.1), Vector3(size.x + 0.35, 0.3, size.y + 0.55))
	solids.append([Vector3(0, H + 0.3, 0.1), Vector3(size.x + 0.35, 0.44, size.y + 0.55)])
	# the manger along the back wall, with a rail to tie to
	var mz := -h.y + THICK + 0.38
	b.box("wood", Vector3(0, 0.72, mz + 0.3), Vector3(size.x - 1.6, 0.34, 0.05))
	b.box("wood", Vector3(0, 0.56, mz), Vector3(size.x - 1.6, 0.05, 0.6))
	for i in 5:
		b.box("wood", Vector3(lerpf(-h.x + 0.9, h.x - 0.9, i / 4.0), 0.3, mz + 0.28), Vector3(0.1, 0.62, 0.1))
	solids.append([Vector3(0, 0.45, mz), Vector3(size.x - 1.6, 0.9, 0.7)])
	w._bar(Vector3(-h.x + 0.8, 1.25, mz + 0.42), Vector3(h.x - 0.8, 1.25, mz + 0.42), 0.035, WITHY[1])
	for i in 3:
		HomesteadField.hay(w, Vector3(lerpf(-h.x + 1.6, h.x - 1.6, i / 2.0), 0.6, mz), Vector3(0.95, 0.3, 0.3), rng)
	HomesteadField.hay(w, Vector3(h.x - 1.35, 0.06, h.y - 1.4), Vector3(0.8, 0.85, 0.75), rng)
	for i in 70:   # straw on the floor
		var p := Vector3(rng.randf_range(-h.x + 0.8, h.x - 0.8), 0.075, rng.randf_range(-h.y + 1.2, h.y - 0.4))
		var a := rng.randf() * TAU
		w._bar(p, p + Vector3(cos(a), 0.05, sin(a)) * rng.randf_range(0.12, 0.3), 0.006, HAY[i % 3])
	root.add_child(w.node("Stable"))
	(root.get_child(0) as GeometryInstance3D).visibility_range_end = 500.0
	(root.get_child(0) as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	_solid(root, solids)
	scan(root, "wooden_bucket_02", Vector3(-h.x + 1.1, 0.06, h.y - 1.0), 0.6)
	scan(root, "wooden_broom", Vector3(-h.x + THICK + 0.1, 0.06, 0.2), PI * 0.5, Vector2(-0.16, 0.0))
	scan(root, "spinning_wheel_01", Vector3(-h.x + 1.25, 0.06, -0.55), 2.2)
	scan(root, "wicker_basket_02", Vector3(-h.x + 1.2, 0.06, 0.35), 0.4)
	var ox := -h.x - 0.5
	scan(root, "hatchet", Vector3(ox, float(g.call(ox, 0.6)) + 0.05, 0.6), 0.5, Vector2(PI * 0.5, 0.0))
	root.set_meta("use", Vector3(0.0, 0.0, h.y - 1.2))
	for i in 3:     # between the posts
		_steps(root, Vector2(lerpf(-h.x + THICK + 0.15, h.x - THICK - 0.15, (i + 0.5) / 3.0), h.y + 0.02), 2.0, g, rng)
	return root


## Hurdles of woven withies between driven posts, a gap for a gate in front.
static func _fold(size: Vector2, g: Callable, rng: RandomNumberGenerator) -> Node3D:
	const GATE := 1.5
	var root := Node3D.new()
	var w := RojanWares.new(rng.randi())
	var h := size * 0.5
	var solids := []
	var runs := [[Vector2(-h.x, -h.y), Vector2(h.x, -h.y)], [Vector2(h.x, -h.y), Vector2(h.x, h.y)], [Vector2(-h.x, h.y), Vector2(-h.x, -h.y)],
		[Vector2(h.x, h.y), Vector2(GATE * 0.5, h.y)], [Vector2(-GATE * 0.5, h.y), Vector2(-h.x, h.y)]]
	for r: Array in runs:
		_hurdle(w, r[0], r[1], g, rng, solids)
	# the gate, standing open: a light frame of poles on rope hinges
	var gy: float = g.call(GATE * 0.5, h.y)
	var out := Vector3(0.35, 0.0, 1.0).normalized() * (GATE - 0.1)
	var foot := Vector3(GATE * 0.5, gy, h.y)
	for y: float in [0.22, 0.55, 0.9]:
		w._bar(foot + Vector3.UP * y, foot + out + Vector3.UP * (y + 0.03), 0.024, WITHY[1])
	w._bar(foot + Vector3.UP * 0.2, foot + out + Vector3.UP * 0.92, 0.02, WITHY[2])
	w._bar(foot + out + Vector3.UP * 0.12, foot + out + Vector3.UP * 1.02, 0.026, WITHY[0])
	# a stone trough and a rack of hay
	var tx := -h.x + 1.6
	var ty: float = g.call(tx, -h.y + 1.0)
	for e: Array in [[Vector3(0, 0.08, 0), Vector3(1.3, 0.24, 0.54)], [Vector3(0, 0.3, 0.22), Vector3(1.3, 0.24, 0.1)], [Vector3(0, 0.3, -0.22), Vector3(1.3, 0.24, 0.1)], [Vector3(0.6, 0.3, 0), Vector3(0.1, 0.24, 0.36)], [Vector3(-0.6, 0.3, 0), Vector3(0.1, 0.24, 0.36)]]:
		w.wood.box("stone", Vector3(tx, ty, -h.y + 1.0) + (e[0] as Vector3), e[1])
	w.slab(Vector3(tx, ty + 0.33, -h.y + 1.0), Vector3(1.1, 0.02, 0.34), 0.0, RojanYards.WATER)
	solids.append([Vector3(tx, ty + 0.2, -h.y + 1.0), Vector3(1.3, 0.5, 0.54)])
	var hx := h.x - 1.5
	HomesteadField.hay(w, Vector3(hx, g.call(hx, -h.y + 1.2), -h.y + 1.2), Vector3(0.75, 0.6, 0.6), rng)
	root.add_child(w.node("Fold"))
	(root.get_child(0) as GeometryInstance3D).visibility_range_end = 300.0
	_solid(root, solids)
	scan(root, "wooden_bucket_02", Vector3(tx + 1.15, g.call(tx + 1.15, -h.y + 1.0), -h.y + 1.0), 0.3)
	root.set_meta("use", Vector3(0.0, g.call(0.0, h.y + 0.5), h.y + 0.5))
	return root


static func _hurdle(w: RojanWares, a: Vector2, to: Vector2, g: Callable, rng: RandomNumberGenerator, solids: Array) -> void:
	const HIGH := 1.05
	var n := maxi(1, roundi(a.distance_to(to) / 0.8))
	var side := (to - a).normalized().orthogonal()
	var feet: Array[Vector3] = []
	for i in n + 1:
		var p := a.lerp(to, float(i) / n)
		var y: float = g.call(p.x, p.y)
		feet.append(Vector3(p.x, y, p.y))
		var lean := Vector3(rng.randf_range(-0.04, 0.04), 0.0, rng.randf_range(-0.04, 0.04))
		w._bar(feet[i] + Vector3.DOWN * 0.2, feet[i] + lean + Vector3.UP * (HIGH + rng.randf_range(0.04, 0.2)), rng.randf_range(0.03, 0.042), WITHY[rng.randi() % 3])
	var rows := int(Settings.phone_value(6, 9))
	for k in rows:
		var y := lerpf(0.1, HIGH - 0.05, float(k) / (rows - 1))
		for i in n:
			# in front of one post and behind the next
			var s0 := (1.0 if (i + k) % 2 == 0 else -1.0) * 0.045
			var p0 := feet[i] + Vector3(side.x, 0, side.y) * s0 + Vector3.UP * (y + rng.randf_range(-0.02, 0.02))
			var p1 := feet[i + 1] - Vector3(side.x, 0, side.y) * s0 + Vector3.UP * (y + rng.randf_range(-0.02, 0.02))
			w._bar(p0, p1, rng.randf_range(0.013, 0.021), WITHY[rng.randi() % 3] * rng.randf_range(0.85, 1.2))
	var mid := (feet[0] + feet[n]) * 0.5
	solids.append([mid + Vector3.UP * 0.55, Vector3(a.distance_to(to), 1.5, 0.14), -(to - a).angle()])


## A kerb of laid stones, two forked posts, a roller with its rope and crank.
static func _well(g: Callable, rng: RandomNumberGenerator) -> Node3D:
	const R := 0.82
	var root := Node3D.new()
	var w := RojanWares.new(rng.randi())
	var b := w.wood
	b.tints = {"stone": RojanRegions.of(REGION).wall}
	for ring in 5:
		for i in 13:
			var a := TAU * (i + 0.5 * (ring % 2)) / 13.0 + rng.randf_range(-0.02, 0.02)
			var long := TAU * R / 13.0 * rng.randf_range(0.92, 1.04)
			b.box("stone", Vector3(sin(a) * R, -0.42 + ring * 0.27, cos(a) * R), Vector3(long, 0.265 * rng.randf_range(0.94, 1.0), rng.randf_range(0.3, 0.38)), a)
	for i in 11:   # broad flat stones on top
		var a := TAU * i / 11.0
		b.box("stone", Vector3(sin(a) * R, 0.83, cos(a) * R), Vector3(TAU * (R + 0.16) / 11.0, 0.09, 0.5), a)
	w.turned(Vector3(0, 0.18, 0), [[R - 0.12, 0.0], [0.0, 0.0]], Color(0.05, 0.065, 0.07), 18)
	for s: float in [-1.0, 1.0]:
		b.box("wood", Vector3(s * 1.08, 0.8, 0.0), Vector3(0.14, 2.3, 0.16), s * 0.05)
		w._bar(Vector3(s * 1.08, 1.9, 0.0), Vector3(s * 1.08, 2.12, 0.14), 0.045, WITHY[0])
		w._bar(Vector3(s * 1.08, 1.9, 0.0), Vector3(s * 1.08, 2.12, -0.14), 0.045, WITHY[0])
	# the roller, with the rope wound on it
	w._bar(Vector3(-1.25, 1.97, 0), Vector3(1.25, 1.97, 0), 0.06, WITHY[1])
	for k in 9:
		var x := -0.18 + k * 0.04
		for i in 8:
			var a0 := TAU * i / 8.0
			var a1 := TAU * (i + 1) / 8.0
			w._bar(Vector3(x, 1.97 + sin(a0) * 0.075, cos(a0) * 0.075), Vector3(x + 0.005, 1.97 + sin(a1) * 0.075, cos(a1) * 0.075), 0.014, ROPE)
	w._bar(Vector3(0.02, 1.95, 0.075), Vector3(0.02, 0.92, 0.075), 0.013, ROPE)
	w._bar(Vector3(1.25, 1.97, 0), Vector3(1.25, 1.66, 0.1), 0.025, RojanYards.IRON)
	w._bar(Vector3(1.25, 1.66, 0.1), Vector3(1.48, 1.66, 0.1), 0.025, WITHY[2])
	root.add_child(w.node("Well"))
	(root.get_child(0) as GeometryInstance3D).visibility_range_end = 300.0
	scan(root, "wooden_bucket_01", Vector3(0.62, 0.88, 0.5), 0.4)
	scan(root, "watering_can_metal_01", Vector3(1.35, g.call(1.35, 0.7), 0.7), 0.9)
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = R + 0.2
	cyl.height = 2.0
	cs.shape = cyl
	cs.position.y = -0.1
	body.add_child(cs)
	root.add_child(body)
	root.set_meta("use", Vector3(0.0, g.call(0.0, 1.5), 1.5))
	return root


static func _arbour(size: Vector2, g: Callable, rng: RandomNumberGenerator) -> Node3D:
	var root := Node3D.new()
	var w := RojanWares.new(rng.randi())
	var cols: Array = RojanRegions.of(REGION).rug
	var h := size * 0.5 - Vector2.ONE * 0.15
	var tops: Array[Vector3] = []
	var solids := []
	for c: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		var y: float = g.call(c.x * h.x, c.y * h.y)
		var up := 2.45 if c.y > 0.0 else 2.75
		w.wood.box("wood", Vector3(c.x * h.x, y + up * 0.5 - 0.1, c.y * h.y), Vector3(0.1, up + 0.3, 0.1), rng.randf() * 0.4)
		tops.append(Vector3(c.x * h.x, y + up, c.y * h.y))
		w._bar(tops[-1] + Vector3.DOWN * 0.05, Vector3(c.x * (h.x + 0.9), g.call(c.x * (h.x + 0.9), c.y * (h.y + 0.6)), c.y * (h.y + 0.6)), 0.008, ROPE)
		solids.append([Vector3(c.x * h.x, y + 1.3, c.y * h.y), Vector3(0.14, 2.6, 0.14)])
	w.awning(tops[0], tops[1], tops[2], tops[3], (cols[2] as Color).darkened(0.12))
	root.add_child(w.node("Shade"))
	var inside := MeshInstance3D.new()
	inside.name = "Rug"
	inside.mesh = RojanBase.furnishing(size, REGION)
	inside.position.y = maxf(maxf(g.call(-1.5, -1.0), g.call(1.5, -1.0)), maxf(g.call(-1.5, 1.0), g.call(1.5, 1.0))) - 0.02
	inside.visibility_range_end = 120.0
	root.add_child(inside)
	_solid(root, solids)
	scan(root, "vintage_oil_lamp", Vector3(h.x - 0.35, inside.position.y + 0.05, h.y - 0.35), 0.4)
	scan(root, "brass_pan_01", Vector3(-0.35, inside.position.y + 0.06, 0.25), 0.9)
	root.set_meta("use", Vector3(0.0, inside.position.y, h.y * 0.55))
	return root


## Four metres of laid stone, no mortar: courses that break joint, flat
## stones across the top, its foot following the ground.
static func _wall(size: Vector2, g: Callable, rng: RandomNumberGenerator) -> Node3D:
	var root := Node3D.new()
	var b := RojanBuilder.new()
	b.tints = {"stone": RojanRegions.of(REGION).wall}
	var parts := 5
	var each := size.x / parts
	var solids := []
	for i in parts:
		var x := -size.x * 0.5 + (i + 0.5) * each
		var y: float = g.call(x, 0.0)
		var top := y + 0.92 + rng.randf_range(-0.05, 0.05)
		b.box("stone", Vector3(x, (top + y - 0.5) * 0.5, 0), Vector3(each + 0.06, top - y + 0.5, 0.52))
		for k in 2:
			var s := rng.randf_range(0.36, 0.46)
			b.box("stone", Vector3(x + (k - 0.5) * each * 0.5, top + 0.05, rng.randf_range(-0.03, 0.03)), Vector3(s, rng.randf_range(0.1, 0.16), 0.62), rng.randf_range(-0.09, 0.09))
		solids.append([Vector3(x, (top + y - 0.5) * 0.5, 0), Vector3(each, top - y + 0.6, 0.56)])
	_show(root, b.mesh(), 300.0)
	_solid(root, solids)
	root.set_meta("use", Vector3(0.0, g.call(0.0, 1.0), 1.0))
	return root
