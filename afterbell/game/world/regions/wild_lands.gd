class_name WildLands
extends RefCounted
## The wilderness between the realms: two tiles of it on each road out of
## the Kingdom of Ash (Continent.OFFSET). No village and no villagers;
## forest, hills and ruins, with beasts at their haunts, a bandit camp or
## two, a shrine to attune, and a waycamp at the centre where the roads
## meet, with a fire to rest by.
##
## Each tile is RegionData of its own (kit "wild"), made here from a short
## definition and its seed, so the land is the same every run. Its named
## places are laid out on the seed, off the roads that run through it from
## pass to pass. Built by RegionBuilder like any land; WildKit builds the
## waycamp, the ruins, the standing stones and the den.

## flora: which trees and ground cover grow (RegionBuilder._vegetation):
##   wood   - broadleaf forest; pine - snowy conifers; fen - dead trees, reeds;
##   heath  - open heath, few trees
## beasts: the den's wolves; myth: [species, place kind, count]
const DEFS := {
	"greywood": {"name": "The Greywood", "dim": "greece", "flora": "wood", "seed": 401, "relief": 12.0,
		"trees": 150, "night_floor": 0.22,
		"palette": {"grass": "5f7a3c", "dry": "8a8450", "sand": "9a8a6a", "rock": "62605a", "sea": "1e3a46"},
		"wolf": "ash_wolf", "myth": [["ember_drake", "ruin", 1]],
		"camps": [["grunt", "grunt", "brute"]], "gather": ["ashroot", "pepper", "coal"]},
	"whitepine": {"name": "The Whitepine Reach", "dim": "frost", "flora": "pine", "seed": 433, "relief": 14.0,
		"trees": 140, "snow": 0.8, "night_floor": 0.28,
		"palette": {"grass": "647058", "dry": "86887a", "sand": "5c5c60", "rock": "4c5058", "sea": "16303e"},
		"wolf": "frost_wolf", "myth": [["rime_hound", "glade", 2]],
		"camps": [["stalker", "stalker", "grunt"]], "gather": ["coal", "ashroot"]},
	"hushwood": {"name": "The Hushwood", "dim": "greece", "flora": "wood", "seed": 467, "relief": 10.0,
		"trees": 160, "night_floor": 0.2,
		"palette": {"grass": "4e6c3a", "dry": "7a7a4a", "sand": "8c8064", "rock": "585a58", "sea": "1c3448"},
		"wolf": "ash_wolf", "myth": [["shade_hound", "glade", 2]],
		"camps": [["grunt", "caster", "grunt"]], "gather": ["pepper", "emberleaf", "ashroot"]},
	"fading_fen": {"name": "The Fading Fen", "dim": "echo", "flora": "fen", "seed": 499, "relief": 6.0,
		"trees": 90, "night_floor": 0.3,
		"palette": {"grass": "6e7a8a", "dry": "8a8aa0", "sand": "a4a6b8", "rock": "7a7a8c", "sea": "1a2148"},
		"wolf": "", "myth": [["shade_hound", "ruin", 1]],
		"camps": [["swarm", "swarm", "swarm", "swarm"]], "gather": ["river_fish", "emberleaf"]},
	"oakhills": {"name": "The Oak Hills", "dim": "greece", "flora": "wood", "seed": 523, "relief": 15.0,
		"trees": 120, "night_floor": 0.2,
		"palette": {"grass": "6a8440", "dry": "a89a58", "sand": "c8b48a", "rock": "7a7068", "sea": "1e4a5a"},
		"wolf": "ash_wolf", "myth": [["minotaur", "ruin", 1], ["dire_wolf", "glade", 1]],
		"camps": [["grunt", "grunt", "grunt"], ["brute", "caster"]], "gather": ["grain", "pepper", "coal"]},
	"sunheath": {"name": "The Sunward Heath", "dim": "greece", "flora": "heath", "seed": 557, "relief": 9.0,
		"trees": 45, "night_floor": 0.2,
		"palette": {"grass": "8a9448", "dry": "b8a460", "sand": "d4c494", "rock": "8a8070", "sea": "1e4a5a"},
		"wolf": "", "myth": [["pegasus", "glade", 1]],
		"camps": [["stalker", "grunt", "grunt"]], "gather": ["grain", "emberleaf"]},
}

const ISLAND_RADIUS := 70.0
## Named places keep this far from the roads (metres from the centreline).
const ROAD_CLEAR := 13.0

static var _cache := {}


static func has(id: String) -> bool:
	return DEFS.has(id)


## The tile's RegionData (made once, then the same dictionary every call).
static func data(id: String) -> Dictionary:
	if not DEFS.has(id):
		return {}
	if not _cache.has(id):
		_cache[id] = _make(id)
	return _cache[id]


## A wild tile's id from its data, "" when it is not one.
static func id_of(d: Dictionary) -> String:
	for id: String in _cache:
		if _cache[id] == d:
			return id
	return ""


static func _make(id: String) -> Dictionary:
	var def: Dictionary = DEFS[id]
	var rng := RandomNumberGenerator.new()
	rng.seed = int(def.seed) * 7919 + 17
	var ir := ISLAND_RADIUS
	# the roads: from the waycamp to each pass, and on to the border
	var roads: Array = []
	for ps: Dictionary in Continent.passes_of(id, ir):
		roads.append([Vector2.ZERO, ps.from])
		roads.append([ps.from, ps.edge])
	var areas := {}
	var placed: Array = []
	var place := func(name: String, radius: float) -> bool:
		for tries in 200:
			var a := rng.randf() * TAU
			var r := rng.randf_range(24.0, ir - 16.0 - radius)
			var p := Vector2(cos(a), sin(a)) * r
			var ok := true
			for seg: Array in roads:
				if p.distance_to(Geometry2D.get_closest_point_to_segment(p, seg[0], seg[1])) < ROAD_CLEAR + radius:
					ok = false
					break
			for q: Array in placed:
				if ok and p.distance_to(q[0]) < float(q[1]) + radius + 10.0:
					ok = false
			if ok:
				areas[name] = {"center": p.round(), "radius": radius}
				placed.append([p, radius])
				return true
		return false
	place.call("ruin", 9.0)
	place.call("glade", 9.0)
	if str(def.wolf) != "":
		place.call("den", 6.0)
	var camps: Array = []
	for i in (def.camps as Array).size():
		var an := "camp" if i == 0 else "camp_%d" % (i + 1)
		if place.call(an, 8.0):
			camps.append({"area": an, "kinds": def.camps[i], "respawn_hours": 8.0, "night_only": i > 0})
	place.call("stones", 6.0)
	var shrine := id + "_shrine"
	place.call(shrine, 4.0)
	# what grows to be gathered, scattered on open ground off the roads
	var gather: Array = []
	var kinds: Array = def.gather
	for i in 8:
		for tries in 60:
			var a := rng.randf() * TAU
			var p := Vector2(cos(a), sin(a)) * rng.randf_range(14.0, ir - 14.0)
			var near_road := false
			for seg: Array in roads:
				near_road = near_road or p.distance_to(Geometry2D.get_closest_point_to_segment(p, seg[0], seg[1])) < 4.0
			if near_road:
				continue
			var item: String = kinds[i % kinds.size()]
			gather.append(["%s_%s_%d" % [id, item, i], item, p.round(), 1, 10.0])
			break
	var wl := {"eagles": 1, "piranhas": 0 if def.has("snow") else 2, "wolves": 3, "myth": []}
	if str(def.wolf) != "" and areas.has("den"):
		wl.wolf = def.wolf
		wl.den = "den"
	else:
		wl.wolves = 0
	for m: Array in def.myth:
		if areas.has(str(m[1])):
			(wl.myth as Array).append(m)
	var urns: Array = []
	if areas.has("ruin"):
		var rc: Vector2 = areas.ruin.center
		for k in 3:
			urns.append((rc + Vector2.from_angle(k * 2.1 + 0.4) * 4.0).round())
	var out := {
		"name": def.name, "dim": def.dim, "chapter": 1, "seed": def.seed, "kit": "wild", "flora": def.flora,
		"size": Continent.TILE, "island_radius": ir, "relief": def.relief, "trees": def.trees,
		"night_floor": def.night_floor, "palette": def.palette,
		"spawn": Vector2(0, 9), "spawn_facing": Vector2(0, -1),
		# the waycamp: a clearing round a fire where the roads meet
		"settlement": {"center": Vector2.ZERO, "radius": 7.0},
		"agora": Vector2(0, 0),
		"houses": [],
		"roads_to_passes": true,
		"areas": areas,
		"shrines": [shrine] if areas.has(shrine) else [],
		"camps": camps,
		"urns": urns,
		"urn_item": "",
		"gather": gather,
		"caches": [["%s_ruin_cache" % id, (areas.ruin.center as Vector2) + Vector2(0, -2.5), 0.0,
			{"salve": 1, "coal": 1}]] if areas.has("ruin") else [],
		"wildlife": wl,
		"idle_objective": "Cross " + str(def.name).trim_prefix("The "),
		"npcs": {},
	}
	if def.has("snow"):
		out.snow = def.snow
	return out
