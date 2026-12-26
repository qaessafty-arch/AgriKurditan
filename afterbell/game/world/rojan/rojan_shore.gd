class_name RojanShore
extends RefCounted
## What people have built round the Long Lake (F77): a landing with a hut
## and a long jetty in the east, a small jetty in the west, a landing stage
## on the island and the walls of an old lookout above it; nets drying, a
## boat turned over for tarring, a stool and a forked stick at each jetty's
## end to fish from (RojanFishing). Seeded, so it is the same for everyone.

const DECK := 0.55             ## a jetty's planks over the water
const WIDE := 1.9
const ON_LAND := 7.0           ## metres of it over the beach
const NETS := [Color("6f6a58"), Color("5a6058"), Color("7a6f56")]


## Every jetty: base on the shore line, `dir` out over the water, its length
## past the shore, the boat that lies at it.
static func jetties() -> Array:
	var out: Array = []
	var land: Vector2 = RojanTerrain.PLACES.lake_landing.at
	for j: Array in [["landing", (land - RojanLake.AT).normalized(), 21.0, "boat"], ["west", Vector2.from_angle(3.0), 15.0, "boat_west"]]:
		var side: Vector2 = j[1]
		out.append({"id": j[0], "base": RojanLake.AT + side * RojanLake.shore(RojanLake.AT + side), "dir": -side, "long": j[2], "boat": j[3]})
	var to := (land - RojanLake.ISLAND).normalized()
	out.append({"id": "island", "base": RojanLake.ISLAND + to * RojanLake.ISLAND_R, "dir": to, "long": 7.0})
	return out


## Where a jetty's boat lies, alongside its outer half.
static func mooring(j: Dictionary) -> Vector2:
	var dir: Vector2 = j.dir
	return (j.base as Vector2) + dir * (float(j.long) - 4.2) + dir.orthogonal() * (WIDE * 0.5 + 1.0)


## The seat at a jetty's end: [where the angler sits, which way they look].
static func stool(j: Dictionary) -> Vector2:
	return (j.base as Vector2) + (j.dir as Vector2) * (float(j.long) - 0.95) - (j.dir as Vector2).orthogonal() * 0.35


static func build(s: RojanSettlements) -> void:
	s._rng.seed = hash("rojan_shore")
	for j: Dictionary in jetties():
		_jetty(s, j)
	_landing(s)
	_west(s)
	_island(s)


static func _jetty(s: RojanSettlements, j: Dictionary) -> void:
	var t := s.terrain
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(["jetty", j.id])
	var b := RojanBuilder.new()
	var dir: Vector2 = j.dir
	var across := dir.orthogonal()
	var turn := atan2(dir.x, dir.y)
	var from := -ON_LAND if j.id != "island" else -3.0
	var y := t.lake2_level + DECK
	var base: Vector2 = j.base
	var at := func(along: float, side: float, up: float) -> Vector3:
		var q := base + dir * along + across * side
		return Vector3(q.x, y + up, q.y)
	# planks, no two quite alike, a gap here and there
	var a := from
	while a < float(j.long):
		var w := rng.randf_range(0.17, 0.24)
		if rng.randf() > 0.03:
			b.box("wood", at.call(a + w * 0.5, rng.randf_range(-0.03, 0.03), rng.randf_range(-0.008, 0.008)), Vector3(WIDE + rng.randf_range(-0.08, 0.1), 0.045, w - 0.015), turn + rng.randf_range(-0.012, 0.012))
		a += w
	for side: float in [-0.72, 0.72]:
		b.box("wood", at.call((from + float(j.long)) * 0.5, side, -0.11), Vector3(0.12, 0.16, float(j.long) - from), turn)
	var solids: Array = [[at.call((from + float(j.long)) * 0.5, 0.0, -0.06), Vector3(WIDE, 0.16, float(j.long) - from), turn]]
	# posts down to the bed; the outer ones stand up to tie to
	var p := from + 0.6
	var k := 0
	while p <= float(j.long):
		for side: float in [-0.86, 0.86]:
			var top := 0.55 if k % 2 == 1 and p > 2.0 else -0.02
			var foot: Vector3 = at.call(p, side, 0.0)
			var bed := t.height(foot.x, foot.z) - 0.4
			b.box("wood", Vector3(foot.x, (bed + y + top) * 0.5, foot.z), Vector3(0.15, y + top - bed, 0.15), turn + 0.1 * k)
			if top > 0.0:
				solids.append([Vector3(foot.x, y + 0.27, foot.z), Vector3(0.16, 0.55, 0.16), turn])
		p += 2.4
		k += 1
	# a ramp from the beach where the planks begin above it
	var ground: Vector3 = at.call(from - 1.2, 0.0, 0.0)
	var rise := y - t.height(ground.x, ground.z)
	if rise > 0.18:
		var foot: Vector3 = at.call(from - 0.6, 0.0, 0.0)
		b.box("wood", Vector3(foot.x, y - rise * 0.55, foot.z), Vector3(WIDE, 0.06, 1.3), turn)
		solids.append([Vector3(foot.x, y - rise * 0.5 - 0.1, foot.z), Vector3(WIDE, rise * 0.5, 1.3), turn])
	if j.has("boat"):
		# the angler's stool and the forked stick that holds the rod
		var st := stool(j)
		b.box("wood", Vector3(st.x, y + 0.21, st.y), Vector3(0.42, 0.40, 0.34), turn)
		var fork := st + dir * 0.75
		b.box("wood", Vector3(fork.x, y + 0.3, fork.y), Vector3(0.05, 0.62, 0.05), turn)
		solids.append([Vector3(st.x, y + 0.21, st.y), Vector3(0.42, 0.40, 0.34), turn])
	var mi := MeshInstance3D.new()
	mi.name = "Jetty_%s" % j.id
	mi.mesh = b.mesh()
	mi.visibility_range_end = 520.0
	s.add_child(mi)
	RojanDaily._block(s, solids)
	for i in 4:
		s.clear.append([base - dir * (i * 3.0), 2.6])


## A net hung to dry between posts, thin enough to see the lake through.
static func _net(s: RojanSettlements, at: Vector2, turn: float, long: float) -> void:
	var w := RojanWares.new(hash(["net", roundi(at.x), roundi(at.y)]))
	var dir := Vector2(sin(turn), cos(turn))
	var posts: Array[Vector3] = []
	var n := maxi(2, roundi(long / 2.6) + 1)
	for i in n:
		var q := at + dir * (float(i) / (n - 1) - 0.5) * long
		var g := s.terrain.height(q.x, q.y)
		w.wood.box("wood", Vector3(q.x, g + 0.85, q.y), Vector3(0.09, 2.0, 0.09), turn + i * 0.4)
		posts.append(Vector3(q.x, g + 1.75, q.y))
	for i in n - 1:
		var col: Color = NETS[(i + roundi(absf(at.x))) % NETS.size()]
		var a := posts[i]
		var b := posts[i + 1]
		var rows := 9
		var cols := 14
		var knot := func(x: float, v: float) -> Vector3:
			var sag := sin(x * PI) * (0.16 + 0.28 * v)
			return a.lerp(b, x) + Vector3.DOWN * (v * 1.15 + sag) + Vector3(dir.y, 0, -dir.x) * 0.07 * sin(x * 9.0 + v * 4.0)
		for c in cols + 1:
			for r in rows:
				w._bar(knot.call(float(c) / cols, float(r) / rows), knot.call(float(c) / cols, float(r + 1) / rows), 0.006, col)
		for r in rows + 1:
			for c in cols:
				w._bar(knot.call(float(c) / cols, float(r) / rows), knot.call(float(c + 1) / cols, float(r) / rows), 0.009 if r == 0 else 0.006, col)
	s.add_child(w.node("Net"))
	s.clear.append([at, long * 0.5 + 0.8])


## A boat out of the water, bottom up on two logs.
static func _upturned(s: RojanSettlements, at: Vector2, yaw: float) -> void:
	var g := s.terrain.height(at.x, at.y)
	var mi := MeshInstance3D.new()
	mi.name = "UpturnedBoat"
	mi.mesh = BoatShape.hull()
	mi.transform = Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, PI), Vector3(at.x, g + 0.74, at.y))
	mi.visibility_range_end = 260.0
	s.add_child(mi)
	var b := RojanBuilder.new()
	var along := Vector2(sin(yaw), cos(yaw))
	for k: float in [-1.1, 1.0]:
		var q := at + along * k
		b.box("wood", Vector3(q.x, g + 0.10, q.y), Vector3(1.7, 0.2, 0.2), yaw)
	var logs := MeshInstance3D.new()
	logs.mesh = b.mesh()
	logs.visibility_range_end = 120.0
	s.add_child(logs)
	RojanDaily._block(s, [[Vector3(at.x, g + 0.45, at.y), Vector3(1.35, 0.8, 4.0), yaw]])
	s.clear.append([at, 2.8])


static func _landing(s: RojanSettlements) -> void:
	var c: Vector2 = RojanTerrain.PLACES.lake_landing.at
	var j: Dictionary = jetties()[0]
	var out: Vector2 = -(j.dir as Vector2)          # from the water up the land
	var side := out.orthogonal()
	var hut := c + out * 3.0 + side * 9.5
	if s.is_free(hut, 4.0):
		var hs := s.house("stone", hut, RojanSettlements._face(hut, c - out * 12.0), 5.4, 4.4, 2.7)
		s._house_life(hs, 5.4, 4.4)
	_net(s, c - out * 8.0 - side * 8.0, atan2(side.x, side.y) + 0.2, 7.8)
	_net(s, c - out * 4.5 - side * 9.5, atan2(side.x, side.y) + 0.1, 5.2)
	_upturned(s, c - out * 11.0 + side * 7.0, 0.7)
	s.prop("stone_fire_pit", c - side * 2.5 + out * 1.0, 0.0, false, 0.0, "structures")
	s.clear.append([c - side * 2.5 + out * 1.0, 2.4])
	for p: Array in [["Barrel_02", -12.5, 2.6], ["wooden_crate_01", -13.4, 3.4], ["wooden_bucket_01", -12.0, 3.4], ["wooden_crate_01", -13.0, -2.8], ["wooden_bucket_01", -13.6, -2.2]]:
		s.prop(p[0], c + out * float(p[1]) + side * float(p[2]), float(p[1]), p[0] == "Barrel_02")
	var jobs: Array[RojanRound] = []
	var mend := c - out * 7.0 - side * 6.6
	jobs.append(RojanRound.new("nets", [RojanRound.stop(mend, RojanSettlements._face(mend, c - out * 8.0 - side * 8.0), &"Fixing_Kneeling", &"", 16.0),
		RojanRound.stop(c - out * 10.5 + side * 3.6, RojanSettlements._face(c, c - out * 9.0), &"Idle", &"", 8.0)]))
	jobs.append(RojanRound.new("shore", [RojanRound.stop(c - side * 1.0 + out * 1.4, RojanSettlements._face(c - side * 1.0 + out * 1.4, c - side * 2.5 + out), &"Idle_Talking", &"", 12.0),
		RojanRound.stop(c - out * 13.0, RojanSettlements._face(c, c - out * 9.0), &"Idle", &"", 10.0)]))
	var folk := RojanFolk.new().setup(s.terrain, c, 2, [], [])
	folk.name = "Folk_landing"
	folk.jobs = jobs
	s.add_child(folk)


static func _west(s: RojanSettlements) -> void:
	var j: Dictionary = jetties()[1]
	var out: Vector2 = -(j.dir as Vector2)
	var side := out.orthogonal()
	var base: Vector2 = j.base
	_net(s, base + out * 10.0 + side * 7.0, atan2(side.x, side.y), 5.2)
	_upturned(s, base + out * 8.0 - side * 6.5, 2.2)
	s.prop("wooden_bucket_01", base + out * 8.2 + side * 1.7, 0.4)


## What is left of a lookout on the island: a broken round of thick wall
## and the stones that fell from it. No real tower is meant.
static func _island(s: RojanSettlements) -> void:
	var c := RojanLake.ISLAND
	var t := s.terrain
	var y := t.height(c.x, c.y)
	var b := RojanBuilder.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("island_lookout")
	var solids: Array = []
	var gate := (RojanTerrain.PLACES.lake_landing.at - c as Vector2).angle()
	var n := 18
	for i in n:
		var a := gate + TAU * i / n
		if i == 0:
			continue                              # the way in
		# highest at the back, broken down towards the front
		var high := 1.2 + 4.4 * pow(sin(PI * float(i) / n), 1.6) + rng.randf_range(-0.5, 0.5)
		var q := c + Vector2.from_angle(a) * 4.1
		var turn := -a + PI * 0.5
		b.box("stone", Vector3(q.x - c.x, high * 0.5 - 0.5, q.y - c.y), Vector3(1.52, high + 1.0, 0.95), turn)
		b.box("stone", Vector3(q.x - c.x, high + 0.12, q.y - c.y), Vector3(rng.randf_range(0.5, 1.1), 0.5, 0.8), turn)
		solids.append([Vector3(q.x, y + high * 0.5 - 0.5, q.y), Vector3(1.52, high + 1.0, 0.95), turn])
	for i in 13:
		var q := c + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(5.2, 9.5)
		var size := Vector3(rng.randf_range(0.35, 0.85), rng.randf_range(0.28, 0.5), rng.randf_range(0.3, 0.6))
		b.box("stone", Vector3(q.x - c.x, t.height(q.x, q.y) - y + size.y * 0.3, q.y - c.y), size, rng.randf() * TAU)
	var mi := MeshInstance3D.new()
	mi.name = "IslandLookout"
	mi.mesh = b.mesh()
	mi.position = Vector3(c.x, y, c.y)
	mi.visibility_range_end = 1400.0
	s.add_child(mi)
	RojanDaily._block(s, solids)
	s.clear.append([c, 6.0])
	s.prop("stone_fire_pit", c + Vector2(0.4, 0.2), 0.0, false, 0.0, "structures")
	s.prop("old_military_crate", c + Vector2.from_angle(gate + PI) * 2.6, -gate + PI * 0.5, true)
