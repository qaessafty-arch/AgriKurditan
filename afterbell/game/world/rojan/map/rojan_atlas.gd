class_name RojanAtlas
extends Node
## The player's map as the game keeps it (F78): what stands on it
## (MapMarks), what has been seen of it (MapExplored), the way to where they
## are going (MapRoute), and going back to a place they know. The corner
## map, the compass, the marker in the world and the whole map all read the
## same one goal here. It only reads the game; of the world it changes
## nothing but, alone, where the player stands and the hour (travel).

const LOOK := 0.5
const SIGHT := 170.0            ## metres seen on foot
const HIGH_SIGHT := 380.0       ## and from the eagle, or a height
const THERE := 25.0             ## metres from the goal: there
const DANGER := 130.0           ## no leaving while soldiers who hunt you are this near
const PACE := 9.0               ## kilometres an hour, which travelling takes
const KIND := {"peshmerga_base": "base", "militia_stronghold": "base", "old_village": "town", "market_town": "town", "valley_town": "town", "hills_town": "town", "hunting_lodge": "lodge",
	"hill_citadel": "citadel", "valley_checkpoint": "post", "river_crossing": "post", "militia_outpost": "post", "sniper_ridge": "post", "high_pass": "post", "lake_landing": "fishing",
	"southern_camp": "post", "gorge_camp": "post", "cliff_post": "post", "snow_camp": "post", "high_shelf": "post", "herders_rest": "lodge"}
const ABOUT := {
	"peshmerga_base": "The Peshmerga's own ground. Missions begin here.", "valley_checkpoint": "Watches the road where three ways meet.",
	"old_village": "Terraced houses, a market by the road, and the citadel above.", "river_crossing": "Where the road meets the river. Whoever holds it holds the road.",
	"militia_outpost": "The Varn Militia's eyes on the pass road.", "sniper_ridge": "A bare ridge with a long view.",
	"militia_stronghold": "The heart of the Varn Militia's ground.", "high_pass": "The way through the snow.",
	"hunting_lodge": "Hand in what you have hunted.", "hill_citadel": "Old walls on the hill above the village.",
	"market_town": "More than eighty roofs round a covered market, where every village's goods come.",
	"valley_town": "The town of the Long Valley, built along its road, with a market on the square.", "hills_town": "Tall stone houses in the Far Hills, and the last market before the southern road.", "lake_landing": "Nets, boats, and fish at dawn and dusk.",
	"herders_rest": "Two stone huts, a fold, and the biggest flock in the valley.", "southern_camp": "Militia on the road through the broken hills.",
	"gorge_camp": "Militia on the lip of the dry gorge.", "cliff_post": "A few men with a long view over the cliff country.",
	"snow_camp": "Militia dug in behind the High Pass.", "high_shelf": "The furthest camp, among the northern peaks.",
}
const WOODS := [["wood_north", Vector2(-1100, -1450), "Northern Oakwood"], ["wood_middle", Vector2(-300, -650), "Middle Forest"], ["wood_west", Vector2(-1700, 350), "Western Oakwood"],
	["wood_east", Vector2(1330, 720), "Lodge Forest"], ["wood_south", Vector2(-1000, 1750), "Southern Oakwood"], ["wood_gorge", Vector2(2067, 67), "Gorge Oakwood"], ["wood_far", Vector2(-643, 2601), "Far Oakwood"]]
const PEAKS := [["peak_north", Vector2(500, -1900), "The White Peaks"], ["peak_east", Vector2(1900, 300), "The Snow Wall"]]

var rojan: Rojan
var marks := MapMarks.new()
var seen := MapExplored.new()
var way := PackedVector2Array()     ## to the goal; empty when there is none
var _route: MapRoute
var _t := 0.0
var _way_from := Vector2.INF
var _way_to := Vector2.INF
var _busy := false


func setup(p_rojan: Rojan) -> RojanAtlas:
	rojan = p_rojan
	name = "Atlas"
	return self


func _ready() -> void:
	_standing()
	seen.found.connect(func(id: String) -> void:
		var m: Dictionary = marks.all.get(id, {})
		if not m.is_empty() and MapMarks.rank(m) > 0:
			rojan.hud.toast("Discovered: %s" % m.name, 3.0)
			Sfx.play_ui(&"unlock" if MapMarks.rare(m) else &"pickup", -10.0))
	begin()


## A new player knows their own side's ground: home, and the road before it.
func begin() -> void:
	var home := rojan.home()
	for id: String in RojanTerrain.PLACES:
		var pl: Dictionary = RojanTerrain.PLACES[id]
		if id == home or (pl.side == RojanTerrain.PLACES[home].side and KIND.get(id) in ["post", "base"]):
			seen.places[id] = true
			seen.reveal(pl.at, float(pl.radius) + 130.0)
	for p: Array in PEAKS:           # seen from everywhere
		seen.places[p[0]] = true


## The save's field. One from before there was any knows the communities the
## player has met there.
func take_up(d: Dictionary, friends: Dictionary) -> void:
	if not d.is_empty():
		seen.from_dict(d)
		return
	for id: String in friends:
		if RojanTerrain.PLACES.has(id):
			seen.places[id] = true
			seen.reveal(RojanTerrain.PLACES[id].at, 200.0)


## What never moves.
func _standing() -> void:
	for id: String in RojanTerrain.PLACES:
		var pl: Dictionary = RojanTerrain.PLACES[id]
		var about: String = ABOUT.get(id, "")
		if about == "" and RojanRegions.PLACES.has(id):
			about = "A village of %s." % MapSpace.part_of(pl.at)
		marks.put(id, KIND.get(id, "hamlet"), pl.at, pl.name, {"side": pl.side, "about": about, "radius": float(pl.radius)})
	marks.put("long_lake", "lake", RojanLake.AT, "The Long Lake", {"about": "Deep enough to swim in. Boats lie at its jetties.", "radius": 150.0})
	marks.put("island_ruin", "ruin", RojanLake.ISLAND, "The Island Tower", {"about": "An old lookout. It can only be reached over the water."})
	for w: Array in WOODS:
		marks.put(w[0], "wood", w[1], w[2], {"radius": 250.0})
	for p: Array in PEAKS:
		marks.put(p[0], "peak", p[1], p[2], {"radius": 400.0})
	var n := {}
	for s: Array in rojan.settlements.landmarks.spots:
		n[s[0]] = int(n.get(s[0], 0)) + 1
		marks.put("%s_%d" % [s[0], n[s[0]]], str(s[0]), s[1])
	marks.put("market_hall", "market", (RojanTerrain.PLACES.market_town.at as Vector2) + Vector2(0, 34), "Covered market", {"rank": 0})


## What moves or comes and goes: asked for by the whole map while it is open.
func refresh() -> void:
	var flat := func(n: Node3D) -> Vector2: return Vector2(n.global_position.x, n.global_position.z)
	var mover: Node3D = rojan.player.vehicle if rojan.player.vehicle else rojan.player
	var open := {"secret": false}
	var rides := []
	for r: Array in [["ride_car", "car", rojan.car, "Car"], ["ride_horse", "horse", rojan.rides.horse, "Horse"], ["ride_eagle", "eagle", rojan.rides.eagle, "Eagle"]]:
		if r[1] == "eagle" and rojan.rides.eagle.wild:
			if seen.is_seen(flat.call(r[2])):
				marks.put(r[0], r[1], flat.call(r[2]), "Wild giant eagle", {"secret": false, "about": rojan.rides.wild.about()})
				rides.append(r[0])
			continue
		if is_instance_valid(r[2]) and r[2] != mover and r[2] != rojan.player.saddle.mount:
			marks.put(r[0], r[1], flat.call(r[2]), r[3], open)
			rides.append(r[0])
	for c in rojan.rides.cars:
		if c != mover:
			marks.put("ride_" + c.kind, "car", flat.call(c), str(Car.KINDS[c.kind].name), open)
			rides.append("ride_" + c.kind)
	for i in rojan.rides.boats.size():
		var b := rojan.rides.boats[i]
		if seen.is_seen(flat.call(b)):
			marks.put("ride_boat_%d" % i, "boat", flat.call(b), "Boat", open)
			rides.append("ride_boat_%d" % i)
	marks.only(["car", "horse", "eagle", "boat"], rides)
	if rojan.wildlife:
		_wild_places()
	if rojan.land:
		marks.put("land", "land", HomesteadRules.AT, "Your land" if rojan.land.claimed else "Free land", {"secret": false, "about": "Build, sow and raise animals here."})
	if rojan.race:
		marks.put("race", "race", rojan.race.gates[0].at, "Horse race", {"secret": false, "about": "Five riders, one road. Ride through the first gate."})
	if rojan.minimap.marker == Vector2.INF or not marks.put("mission", "mission", rojan.minimap.marker, "Mission", {"secret": false, "about": rojan.mission.objective() if rojan.mission else ""}):
		marks.take("mission")
	var told := []
	for p in rojan.minimap.told:
		told.append("told_%d" % told.size())
		marks.put(told[-1], "told", p, "Reported post", open)
	marks.only(["told"], told)
	var people := []
	if rojan.net:
		for id: int in rojan.net.remotes:
			var r: RemotePlayer = rojan.net.remotes[id]
			if r.team == rojan.net.my_team():      # those of the other side are never told
				people.append("friend_%d" % id)
				marks.put(people[-1], "friend", flat.call(r), r.display_name, {"secret": false, "owner": str(id)})
	for m: Array in rojan.minimap.theirs:
		people.append("mark_%s" % m[0])
		marks.put(people[-1], "their_mark", m[1], str(m[0]), open)
	marks.only(["friend", "their_mark"], people)
	for id: String in RojanTerrain.PLACES:
		marks.all[id].side = side_now(id)
		marks.all[id].name = str(RojanMinimap.ours.get(id, RojanTerrain.PLACES[id].name))


## Who holds a place now: a militia post without a man left is nobody's.
func side_now(id: String) -> String:
	if RojanMinimap.ours.has(id):
		return "peshmerga"
	var side: String = RojanTerrain.PLACES[id].side
	return "contested" if side == "militia" and rojan.forces.alive("militia", id) == 0 else side


## Where the player is going: their own mark before the mission's.
func goal() -> Vector2:
	var m := rojan.minimap
	return m.own if m.own != Vector2.INF else m.marker


func _physics_process(delta: float) -> void:
	_t -= delta
	if _t > 0.0 or rojan.player == null or rojan.is_down():
		return
	_t = LOOK
	var g := rojan.player.global_position
	var p := Vector2(g.x, g.z)
	var high := g.y - rojan.terrain.height(p.x, p.y) > 25.0
	seen.reveal(p, HIGH_SIGHT if high else SIGHT)
	for id: String in marks.all:
		var m: Dictionary = marks.all[id]
		if m.secret and not seen.has_been(id) and p.distance_to(m.at) < float(m.get("radius", 0.0)) + MapExplored.FOUND_AT:
			seen.find(id)
	_find_way(p)
	rojan.minimap.way = way


func _find_way(p: Vector2) -> void:
	var to := goal()
	if to == Vector2.INF or to.distance_to(p) < THERE:
		way = PackedVector2Array()
		_way_to = Vector2.INF
	elif to.distance_to(_way_to) > 5.0 or p.distance_to(_way_from) > 30.0:
		if _route == null:
			_route = MapRoute.new()
		_way_from = p
		_way_to = to
		way = _route.find(p, to)


# --- going back to a place -------------------------------------------------------

## Why the player cannot travel to `id` now, or "".
func refusal(id: String) -> String:
	var m: Dictionary = marks.all.get(id, {})
	if m.is_empty() or not RojanTerrain.PLACES.has(id):
		return "There is no road there"
	if not Demo.has_place(id):
		return Demo.FULL
	if not seen.has_been(id):      # to have heard of it is not enough
		return "You have not been there yet"
	if Net.active():
		return "Not with others: they would be left behind"
	if rojan.is_down() or _busy or (rojan.mission and rojan.mission.talking):
		return "Not now"
	if side_now(id) == "militia":
		return "The Varn Militia hold it"
	var g := rojan.player.global_position
	if Vector2(g.x, g.z).distance_to(m.at) < float(m.get("radius", 40.0)) + 60.0:
		return "You are there"
	if rojan.player.vehicle or rojan.player.saddle.on or rojan.player.seat.on or not (rojan.player.is_on_floor() or rojan.player.traversal.swimming):
		return "Stand on your own feet first"
	for s in rojan.forces.soldiers:
		if s.side == "militia" and s.state in [RojanSoldier.State.ALERT, RojanSoldier.State.FIGHT, RojanSoldier.State.SEARCH] and s.global_position.distance_to(g) < DANGER:
			return "Not while you are being hunted"
	return ""


## The hours the way takes, along the roads.
func hours_to(id: String) -> float:
	if _route == null:
		_route = MapRoute.new()
	var g := rojan.player.global_position
	return MapRoute.length(_route.find(Vector2(g.x, g.z), RojanTerrain.PLACES[id].at)) / 1000.0 / PACE


## Walks the player there while the screen is dark; the hours pass, and the
## horse comes along. True when they went.
func travel(id: String) -> bool:
	if refusal(id) != "":
		return false
	_busy = true
	var hours := hours_to(id)
	var pl: Dictionary = RojanTerrain.PLACES[id]
	var at := rojan.terrain.ground(_arrive(id))
	var veil := _veil()
	await get_tree().create_timer(0.45, true, false, true).timeout
	if not is_inside_tree():
		return false
	at.y += 0.3
	for part: Node in [rojan.chunks, rojan.scatter, rojan.grass, rojan.trees]:
		part.build_all_now(at)
	rojan.player.teleport_to(at)
	rojan.player.velocity = Vector3.ZERO
	rojan.player.last_safe_position = at
	var to := (pl.at as Vector2) - Vector2(at.x, at.z)
	rojan.rig.yaw = atan2(-to.x, -to.y)
	rojan.player.facing = Vector3(to.x, 0, to.y).normalized()
	rojan.rig.snap()
	var w := Campaign.world
	w.day = int(w.day) + int((float(w.hour) + hours) / 24.0)
	w.hour = fposmod(float(w.hour) + hours, 24.0)
	if is_instance_valid(rojan.rides.horse):
		rojan.rides._stand(rojan.rides.horse, at + Vector3(4.0, 0, 3.0), rojan.rig.yaw)
	rojan.hud.toast(str(marks.all[id].name), 2.5)
	if rojan.saver:
		rojan.saver.save()
	await get_tree().create_timer(0.35, true, false, true).timeout
	if is_instance_valid(veil):
		var tw := veil.create_tween()
		tw.tween_property(veil.get_child(0), "modulate:a", 0.0, 0.6)
		tw.tween_callback(veil.queue_free)
	_busy = false
	return true


## Beside the road at the place's edge, else on the side toward the middle
## of the map: never inside a house.
func _arrive(id: String) -> Vector2:
	var pl: Dictionary = RojanTerrain.PLACES[id]
	var r := float(pl.radius) + 5.0
	var best: Vector2 = pl.at + (Vector2.ZERO - (pl.at as Vector2)).normalized() * r
	var near := INF
	for k in 36:
		var p: Vector2 = pl.at + Vector2.from_angle(TAU * k / 36.0) * r
		var d := rojan.terrain.road_distance(p)
		if d < near and d < 40.0 and rojan.terrain.river_distance(p) > 12.0:
			near = d
			best = p
	return best


func _veil() -> CanvasLayer:
	var l := CanvasLayer.new()
	l.layer = 60
	l.process_mode = Node.PROCESS_MODE_ALWAYS
	var r := UITheme.dim(1.0)
	r.modulate.a = 0.0
	l.add_child(r)
	rojan.add_child(l)
	l.create_tween().tween_property(r, "modulate:a", 1.0, 0.35)
	return l


## The places wild animals use that the hunter found (HuntJournal).
func _wild_places() -> void:
	var n := 0
	for w: Dictionary in rojan.wildlife.journal.places:
		marks.put("wild_%d" % n, {"water": "drinking"}.get(w.kind, str(w.kind)), Vector2(w.x, w.y), "", {"secret": false, "about": str(WildKinds.of(str(w.species)).name)})
		n += 1
