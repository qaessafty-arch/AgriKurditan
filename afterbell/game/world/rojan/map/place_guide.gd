class_name PlaceGuide
extends RefCounted
## What every place of the Rojan map has to tell whoever comes there (F119):
## what it is, what is special about it, and what can be done there. Only
## what the game really holds is said: it is put together from the same data
## the map is built from. And the way a drone flies round it to show it.
## RojanGuide offers and plays it.

const WOOD_WITHIN := 250.0
const LAKE_WITHIN := 45.0        ## metres from the water
const PEAK_WITHIN := 330.0
const EDGE := 14.0

## What can be done at a place, by its kind on the map (RojanAtlas.KIND).
const DO := {
	"hamlet": "Speak with the host, drink tea and share game: a friend may sleep here. Every door can be opened.",
	"town": "Walk in anywhere, sit down and rest. People in the lanes will talk with you.",
	"citadel": "Climb the walls and look down over the valley.",
	"lodge": "Hand in the game you hunted: the lodge pays for it.",
	"fishing": "Sit down at the end of a jetty, watch the float, and pull when it goes under.",
	"wood": "Hunting: crouch, keep the wind in your face, and hold Track to read the prints. Take the game to the lodge.",
	"lake": "Swim, row, or take the motor boat. Sit at the end of a jetty to fish.",
	"peak": "Snow slows you down, and the weather turns quickly. Take the pass, or fly over.",
	"camp": "Enemies are here. Look from far off first, crouch, and take the guards one by one.",
	"cleared": "The enemy is gone. The place is safe now.",
	"post": "Rest behind the walls and reload. The fighters here help you if you are attacked.",
}
## The same in the story, where nobody hunts, trades or fights.
const DO_STORY := "Walk where you like. Your goal is on the map and on the compass."
## Where there is more to do than its kind says.
const OWN := {
	"peshmerga_base": "The cars, the horse and the family 4x4 wait in the yard. The commander at the Valley Checkpoint has work for you.",
	"valley_checkpoint": "Speak with the commander: the missions begin here.",
	"old_village": "Speak with the elder and the nurse. The market is by the road.",
	"market_town": "Buy and sell at the four stalls of the covered market: guns, supplies, goods and animals.",
	"herders_rest": "Sit down by the fire, and watch the flock.",
	"land": "Claim it, then build a house, sow the fields and keep animals.",
}
## What is special there, over what the data tells.
const SPECIAL := {
	"peshmerga_base": "Tents and a wide yard, with cars that stand ready to drive.",
	"valley_checkpoint": "Three roads meet at this barrier, and everything that moves in the valley passes it.",
	"old_village": "Below the citadel, the houses stand one above the other: the roof of one is the yard of the next.",
	"river_crossing": "There is no bridge: the road goes through the shallow water.",
	"militia_outpost": "From here they can see every car on the pass road.",
	"sniper_ridge": "Snipers lie on the bare rock. Keep hills and stones between you and them.",
	"militia_stronghold": "Walls, towers and the most men of all. The people from the school bus are held inside.",
	"high_pass": "The road climbs into the snow here, and it is watched.",
	"hunting_lodge": "Deer, hares and wolves live round it, and the wild giant eagle stands on the open ground near here. Feed it, and it may become yours.",
	"hill_citadel": "The oldest walls in the country, over the roofs of the Old Village.",
	"lake_landing": "Jetties, nets and boats. The motor boat lies here too.",
	"market_town": "The largest market in the country, under one long roof.",
	"valley_town": "Houses on both sides of the road, and fields at its edge.",
	"hills_town": "Tall houses of stone, close together against the wind.",
	"herders_rest": "Two huts and a fold, a long way from everybody.",
	"southern_camp": "The southern road goes straight past it.",
	"gorge_camp": "The dry gorge falls away on one side of it.",
	"cliff_post": "Few men, but a long view.",
	"snow_camp": "Snow lies here all the year, so your tracks can be seen.",
	"high_shelf": "It is a long climb, and the air is white with snow.",
	"long_lake": "The deepest water in the country. The Island Tower can only be reached over it.",
	"peak_north": "White all the year.",
	"peak_east": "A wall of rock and snow in the east.",
	"land": "Level ground above Pasture Hamlet, waiting for somebody.",
}


## The place whose ground `p` is on, or "": a named place before the wood or
## the water it stands in.
static func at(p: Vector2) -> String:
	for id: String in RojanTerrain.PLACES:
		if p.distance_to(RojanTerrain.PLACES[id].at) < float(RojanTerrain.PLACES[id].radius) + EDGE:
			return id
	if p.distance_to(HomesteadRules.AT) < 40.0:
		return "land"
	if RojanLake.off(p) < LAKE_WITHIN:
		return "long_lake"
	for w: Array in RojanAtlas.WOODS:
		if p.distance_to(w[1]) < WOOD_WITHIN:
			return w[0]
	for k: Array in RojanAtlas.PEAKS:
		if p.distance_to(k[1]) < PEAK_WITHIN:
			return k[0]
	return ""


## Every place there is something to tell of.
static func all() -> Array[String]:
	var out: Array[String] = []
	out.assign(RojanTerrain.PLACES.keys())
	out.append_array(["land", "long_lake"])
	for w: Array in RojanAtlas.WOODS + RojanAtlas.PEAKS:
		out.append(w[0])
	return out


static func name_of(id: String) -> String:
	if RojanTerrain.PLACES.has(id):
		return RojanTerrain.PLACES[id].name
	for w: Array in RojanAtlas.WOODS + RojanAtlas.PEAKS:
		if w[0] == id:
			return w[2]
	return {"long_lake": "The Long Lake", "land": "Free land"}.get(id, "")


static func centre(id: String) -> Vector2:
	if RojanTerrain.PLACES.has(id):
		return RojanTerrain.PLACES[id].at
	for w: Array in RojanAtlas.WOODS + RojanAtlas.PEAKS:
		if w[0] == id:
			return w[1]
	return RojanLake.AT if id == "long_lake" else HomesteadRules.AT


## How large the drone takes it to be.
static func size(id: String) -> float:
	if RojanTerrain.PLACES.has(id):
		return float(RojanTerrain.PLACES[id].radius)
	return {"long_lake": 120.0, "land": 34.0, "peak_north": 190.0, "peak_east": 190.0}.get(id, 80.0)


static func kind(id: String) -> String:
	if RojanTerrain.PLACES.has(id):
		return RojanAtlas.KIND.get(id, "hamlet")
	return "lake" if id == "long_lake" else "land" if id == "land" else "wood" if id.begins_with("wood") else "peak"


## What it is, in a line.
static func about(id: String) -> String:
	if RojanAtlas.ABOUT.has(id):
		return RojanAtlas.ABOUT[id]
	match kind(id):
		"wood": return "Oak forest, and the deer's own country."
		"peak": return "The high mountains that close the country in."
		"lake": return "Deep enough to swim in. Boats lie at its jetties."
		"land": return "Build, sow and raise animals here."
	return "A village of %s." % MapSpace.part_of(centre(id))


## What is special about it.
static func special(id: String) -> String:
	var out: Array[String] = []
	if SPECIAL.has(id):
		out.append(SPECIAL[id])
	elif RojanRegions.PLACES.has(id):
		out.append(_houses(id))
	if RojanFlocks.KEEP.has(id):
		var k: Array = RojanFlocks.KEEP[id]
		out.append("Its people keep %s." % ("sheep and goats" if k[0] > 0 and k[1] > 0 else "sheep" if k[0] > 0 else "goats"))
	if id in RojanRides.KEPT.values():
		out.append("A horse stands at its edge, and you may ride it.")
	if kind(id) == "wood" and out.is_empty():
		out.append("Deer graze in its clearings.")
	return "\n".join(out.map(Lang.words))


## How it builds: only what RojanHouse makes of the numbers.
static func _houses(id: String) -> String:
	var s := RojanRegions.of(id)
	var stone := float(s.get("stone", 0.5))
	if float(s.get("upper", 0.0)) >= 0.8:
		return "Tall houses with a room on the roof."
	if stone >= 0.9:
		return "Its houses are built of bare stone."
	return "Its houses are built of clay." if stone <= 0.1 else "Its houses are built of stone and clay."


## What can be done there. `held`: enemies are there; `story`: What Remains.
static func to_do(id: String, held: bool, story := false) -> String:
	if story:
		return DO_STORY
	if held:
		return DO.camp
	if OWN.has(id):
		return OWN[id]
	if kind(id) in ["post", "base"] and RojanTerrain.PLACES[id].side != "peshmerga":
		return DO.cleared
	return DO.get(kind(id), DO.post)


# --- the drone ----------------------------------------------------------------------

## Three flights round it, each lower and nearer, for RojanFilm. The heights
## are over the highest ground the flight passes, so it never meets a hill.
static func shots(id: String, t: RojanTerrain, held: bool, story := false) -> Array:
	var c := centre(id)
	var r := size(id)
	var high := 30.0 if kind(id) in ["wood", "peak"] else 12.0
	var from := _clearest(t, c, r * 2.1 + 34.0)
	var look := top(t, c, r * 0.3) + minf(3.0 + r * 0.04, 8.0)
	var out := []
	for s: Array in [[r * 2.1 + 34.0, high + r * 0.55 + 10.0, 0.0, 0.85, 7.5, about(id)], [r * 1.25 + 20.0, high + r * 0.22 + 4.0, 1.3, 1.25, 8.5, special(id)], [r * 0.75 + 15.0, high, 3.1, 0.9, 8.5, to_do(id, held, story)]]:
		var a := from + float(s[2])
		out.append({"orbit": {"at": c, "r": s[0], "from": a, "turn": s[3], "y": maxf(over(t, c, s[0], a, s[3]) + float(s[1]), clear(t, c, s[0], a, s[3], look)), "look": look},
			"fov": 52.0, "time": s[4], "say": s[5], "title": name_of(id) if out.is_empty() else ""})
	return out


## The highest ground under a flight, and between it and the middle.
static func over(t: RojanTerrain, c: Vector2, r: float, from: float, turn: float) -> float:
	var most := t.height(c.x, c.y)
	for i in 13:
		var d := Vector2.from_angle(from + turn * i / 12.0)
		for k: float in [1.0, 0.8, 0.6]:
			var p := c + d * r * k
			most = maxf(most, t.height(p.x, p.y))
	return most


## The highest ground in the middle of it.
static func top(t: RojanTerrain, c: Vector2, r: float) -> float:
	var out := t.height(c.x, c.y)
	for i in 16:
		var p := c + Vector2.from_angle(TAU * i / 8.0) * r * (0.5 if i < 8 else 1.0)
		out = maxf(out, t.height(p.x, p.y))
	return out


## How high a flight must be for no hill to stand before the middle.
static func clear(t: RojanTerrain, c: Vector2, r: float, from: float, turn: float, look: float) -> float:
	var out := -INF
	for i in 25:
		var d := Vector2.from_angle(from + turn * i / 24.0)
		for j in range(1, 17):
			var k := j * 0.05
			var p := c + d * r * (1.0 - k)
			out = maxf(out, (t.height(p.x, p.y) + 2.0 - look * k) / (1.0 - k))
	return out


## The side of it with the lowest ground, where a drone sees it best.
static func _clearest(t: RojanTerrain, c: Vector2, r: float) -> float:
	var best := 0.0
	var low := INF
	for i in 12:
		var a := TAU * i / 12.0
		var h := over(t, c, r, a, 0.85)
		if h < low - 0.5:
			low = h
			best = a
	return best


## Where the drone is at `k` (0..1) of a flight.
static func fly(o: Dictionary, k: float) -> Vector3:
	var p: Vector2 = o.at + Vector2.from_angle(float(o.from) + float(o.turn) * k) * float(o.r)
	return Vector3(p.x, o.y, p.y)
